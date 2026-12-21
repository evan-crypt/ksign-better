//
//  PixelCat.swift
//  Ksign
//

import UIKit

final class PixelCat: NSObject {
	static let shared = PixelCat()
	static let enabledKey = "Ksign.pixelCat"
	static let coatKey = "Ksign.pixelCatCoat"
	static let followKey = "Ksign.pixelCatFollow"

	private enum Mood {
		case sit, walk, run, groom, sleep, held
	}

	private let _size: CGFloat = 48
	private var _window: CatWindow?
	private var _cat: UIImageView?
	private var _link: CADisplayLink?
	private var _tap: UITapGestureRecognizer?
	private var _images: [String: UIImage] = [:]

	private var _mood: Mood = .sit
	private var _moodEnds: CFTimeInterval = 0
	private var _target: CGPoint = .zero
	private var _lastTick: CFTimeInterval = 0
	private var _frameClock: CFTimeInterval = 0
	private var _frameFlip = false
	private var _idleSince: CFTimeInterval = 0
	private var _lastZ: CFTimeInterval = 0

	private var _isEnabled: Bool { UserDefaults.standard.bool(forKey: Self.enabledKey) }
	private var _follows: Bool { UserDefaults.standard.object(forKey: Self.followKey) as? Bool ?? true }
	private var _coat: CatCoat { CatCoat(rawValue: UserDefaults.standard.integer(forKey: Self.coatKey)) ?? .orange }

	// MARK: Lifecycle

	func update() {
		DispatchQueue.main.async {
			if self._isEnabled {
				self._start()
				self.refreshCoat()
			} else {
				self._stop()
			}
		}
	}

	func refreshCoat() {
		let coat = _coat
		_images = Dictionary(uniqueKeysWithValues: CatSprites.frames.keys.compactMap { name in
			CatSprites.image(name, coat: coat).map { (name, $0) }
		})
		_render()
	}

	private func _start() {
		guard _window == nil else { return }
		guard let scene = UIApplication.shared.connectedScenes
			.compactMap({ $0 as? UIWindowScene })
			.first(where: { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive })
		else {
			DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.update() }
			return
		}

		let window = CatWindow(windowScene: scene)
		window.windowLevel = .alert + 1
		window.backgroundColor = .clear
		window.rootViewController = CatRootController()
		window.isHidden = false

		let cat = UIImageView(frame: CGRect(x: 0, y: 0, width: _size, height: _size))
		cat.layer.magnificationFilter = .nearest
		cat.isUserInteractionEnabled = true
		cat.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(_pet)))
		cat.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(_drag(_:))))
		window.rootViewController?.view.addSubview(cat)
		window.cat = cat

		let bounds = _bounds(in: window)
		cat.center = CGPoint(x: bounds.midX, y: bounds.maxY)

		_window = window
		_cat = cat
		_attachTap(scene)
		_setMood(.sit, for: 2)

		let link = CADisplayLink(target: self, selector: #selector(_tick(_:)))
		link.preferredFramesPerSecond = 30
		link.add(to: .main, forMode: .common)
		_link = link
		_lastTick = CACurrentMediaTime()
	}

	private func _stop() {
		_link?.invalidate()
		_link = nil
		if let tap = _tap { tap.view?.removeGestureRecognizer(tap) }
		_tap = nil
		_window?.isHidden = true
		_window = nil
		_cat = nil
	}

	/// Watch app taps
	private func _attachTap(_ scene: UIWindowScene) {
		guard let main = scene.windows.first(where: { !($0 is CatWindow) && $0.isKeyWindow }) ?? scene.windows.first(where: { !($0 is CatWindow) }) else { return }
		let tap = UITapGestureRecognizer(target: self, action: #selector(_screenTap(_:)))
		tap.cancelsTouchesInView = false
		tap.delaysTouchesBegan = false
		tap.delaysTouchesEnded = false
		tap.delegate = self
		main.addGestureRecognizer(tap)
		_tap = tap
	}

	// MARK: Behaviour

	private func _bounds(in window: UIWindow) -> CGRect {
		let inset = window.safeAreaInsets
		let half = _size / 2
		return window.bounds
			.inset(by: inset)
			.insetBy(dx: half, dy: half)
	}

	private func _setMood(_ mood: Mood, for seconds: Double) {
		_mood = mood
		_moodEnds = CACurrentMediaTime() + seconds
		_frameClock = 0
		if mood == .sit { _idleSince = CACurrentMediaTime() }
		_render()
	}

	private func _walk(to point: CGPoint, running: Bool) {
		guard let window = _window else { return }
		let bounds = _bounds(in: window)
		guard !bounds.isNull, bounds.width > 0, bounds.height > 0 else { return }
		_target = CGPoint(
			x: min(max(point.x, bounds.minX), bounds.maxX),
			y: min(max(point.y, bounds.minY), bounds.maxY)
		)
		_setMood(running ? .run : .walk, for: 30)
	}

	private func _pickNext() {
		guard let window = _window else { return }
		let bounds = _bounds(in: window)
		guard !bounds.isNull, bounds.width > 0, bounds.height > 0 else {
			_moodEnds = CACurrentMediaTime() + 1
			return
		}
		let idle = CACurrentMediaTime() - _idleSince
		let roll = Double.random(in: 0..<1)

		if idle > 8 && roll < 0.45 {
			_setMood(.sleep, for: .random(in: 8...20))
		} else if roll < 0.6 {
			_walk(to: CGPoint(x: .random(in: bounds.minX...bounds.maxX), y: .random(in: bounds.minY...bounds.maxY)), running: false)
		} else if roll < 0.78 {
			_setMood(.groom, for: .random(in: 1.5...3))
		} else {
			_mood = .sit
			_moodEnds = CACurrentMediaTime() + .random(in: 2...5)
			_render()
		}
	}

	@objc private func _tick(_ link: CADisplayLink) {
		guard let cat = _cat else { return }
		let now = link.timestamp
		let dt = min(now - _lastTick, 0.1)
		_lastTick = now
		_frameClock += dt

		switch _mood {
		case .walk, .run:
			let speed: CGFloat = _mood == .run ? 190 : 55
			let dx = _target.x - cat.center.x
			let dy = _target.y - cat.center.y
			let distance = hypot(dx, dy)
			let step = speed * CGFloat(dt)

			if distance <= step {
				cat.center = _target
				_setMood(.sit, for: .random(in: 1.5...4))
			} else {
				cat.center = CGPoint(x: cat.center.x + dx / distance * step, y: cat.center.y + dy / distance * step)
				if abs(dx) > 2 { cat.transform = CGAffineTransform(scaleX: dx < 0 ? -1 : 1, y: 1) }
				if _frameClock > (_mood == .run ? 0.08 : 0.16) { _nextFrame() }
			}
		case .sleep:
			if _frameClock > 0.7 { _nextFrame() }
			if now - _lastZ > 1.6 {
				_lastZ = now
				_float("z", from: CGPoint(x: cat.frame.maxX - 6, y: cat.frame.minY + 14), color: .secondaryLabel)
			}
			if now > _moodEnds { _setMood(.sit, for: .random(in: 1...3)) }
		case .groom:
			if _frameClock > 0.25 { _nextFrame() }
			if now > _moodEnds { _setMood(.sit, for: .random(in: 1...3)) }
		case .sit:
			if now > _moodEnds { _pickNext() }
		case .held:
			break
		}
	}

	private func _nextFrame() {
		_frameClock = 0
		_frameFlip.toggle()
		_render()
	}

	private func _render() {
		guard let cat = _cat else { return }
		let name: String
		switch _mood {
		case .walk, .run: name = _frameFlip ? "walk2" : "walk1"
		case .sleep: name = _frameFlip ? "sleep2" : "sleep1"
		case .groom: name = _frameFlip ? "groom" : "sit"
		case .sit, .held: name = "sit"
		}
		cat.image = _images[name]
		if _mood != .walk && _mood != .run { cat.transform = .identity }
	}

	private func _float(_ text: String, from point: CGPoint, color: UIColor) {
		guard let view = _window?.rootViewController?.view else { return }
		let label = UILabel()
		label.text = text
		label.font = .systemFont(ofSize: 15, weight: .heavy)
		label.textColor = color
		label.sizeToFit()
		label.center = point
		label.isUserInteractionEnabled = false
		view.addSubview(label)

		UIView.animate(withDuration: 1.4, delay: 0, options: .curveEaseOut) {
			label.center.y -= 34
			label.center.x += .random(in: -8...8)
			label.alpha = 0
		} completion: { _ in
			label.removeFromSuperview()
		}
	}

	// MARK: Gestures

	@objc private func _pet() {
		guard let cat = _cat else { return }
		UIImpactFeedbackGenerator(style: .soft).impactOccurred()
		for i in 0..<3 {
			DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.15) {
				self._float("♥", from: CGPoint(x: cat.center.x + .random(in: -12...12), y: cat.frame.minY + 6), color: .systemPink)
			}
		}
		_setMood(.sit, for: .random(in: 2...4))
	}

	@objc private func _drag(_ pan: UIPanGestureRecognizer) {
		guard let cat = _cat, let window = _window else { return }
		switch pan.state {
		case .began:
			_mood = .held
			_render()
			UIImpactFeedbackGenerator(style: .light).impactOccurred()
		case .changed:
			cat.center = pan.location(in: window)
		default:
			let bounds = _bounds(in: window)
			let landing = CGPoint(
				x: min(max(cat.center.x, bounds.minX), bounds.maxX),
				y: min(max(cat.center.y, bounds.minY), bounds.maxY)
			)
			UIView.animate(withDuration: 0.25) { cat.center = landing }
			_setMood(.sit, for: .random(in: 2...4))
		}
	}

	@objc private func _screenTap(_ tap: UITapGestureRecognizer) {
		guard _follows, let window = _window, tap.state == .ended else { return }
		_walk(to: tap.location(in: window), running: true)
	}
}

extension PixelCat: UIGestureRecognizerDelegate {
	func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
		true
	}
}

/// Cat-only touches
final class CatWindow: UIWindow {
	weak var cat: UIView?

	override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
		guard let cat, !cat.isHidden else { return nil }
		let local = convert(point, to: cat)
		return cat.point(inside: local, with: event) ? cat : nil
	}
}

final class CatRootController: UIViewController {
	override func loadView() {
		view = UIView()
		view.backgroundColor = .clear
	}

	private var _main: UIViewController? {
		view.window?.windowScene?.windows
			.first(where: { !($0 is CatWindow) })?
			.rootViewController
	}

	override var childForStatusBarStyle: UIViewController? { _main }
	override var childForStatusBarHidden: UIViewController? { _main }
}
