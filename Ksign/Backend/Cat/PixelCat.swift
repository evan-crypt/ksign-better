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
	static let speciesKey = "Ksign.pixelPetSpecies"
	static let countKey = "Ksign.pixelPetCount"

	/// Species picker value
	static let mixValue = -1

	private var _window: CatWindow?
	private var _pets: [PetActor] = []
	private var _link: CADisplayLink?
	private var _tap: UITapGestureRecognizer?
	private var _lastTick: CFTimeInterval = 0

	private var _defaults: UserDefaults { .standard }
	private var _isEnabled: Bool { _defaults.bool(forKey: Self.enabledKey) }
	private var _follows: Bool { _defaults.object(forKey: Self.followKey) as? Bool ?? true }
	private var _coat: CatCoat { CatCoat(rawValue: _defaults.integer(forKey: Self.coatKey)) ?? .orange }
	private var _count: Int { min(max(_defaults.integer(forKey: Self.countKey), 1), 3) }

	private var _speciesList: [PetSpecies] {
		let raw = _defaults.object(forKey: Self.speciesKey) as? Int ?? 0
		if raw == Self.mixValue {
			return (0..<_count).map { PetSpecies.allCases[$0 % PetSpecies.allCases.count] }
		}
		let species = PetSpecies(rawValue: raw) ?? .cat
		return Array(repeating: species, count: _count)
	}

	// MARK: Lifecycle

	func update() {
		DispatchQueue.main.async {
			if self._isEnabled {
				self._start()
				self._syncPets()
			} else {
				self._stop()
			}
		}
	}

	func refreshCoat() {
		update()
		DispatchQueue.main.async {
			let coat = self._coat
			self._pets.forEach { $0.load(coat: coat) }
		}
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
		_window = window

		_attachTap(scene)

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
		_pets.forEach { $0.view.removeFromSuperview() }
		_pets.removeAll()
		_window?.isHidden = true
		_window = nil
	}

	/// Match pets to settings
	private func _syncPets() {
		guard let window = _window, let host = window.rootViewController?.view else { return }
		let wanted = _speciesList
		let coat = _coat

		if _pets.map(\.species) == wanted {
			_pets.forEach { $0.load(coat: coat) }
			return
		}

		_pets.forEach { $0.view.removeFromSuperview() }
		_pets = wanted.enumerated().map { index, species in
			let pet = PetActor(species: species, window: window)
			pet.load(coat: coat)
			host.addSubview(pet.view)
			pet.place(at: index, of: wanted.count)
			return pet
		}
		window.pets = _pets.map(\.view)
	}

	/// Watch app taps
	private func _attachTap(_ scene: UIWindowScene) {
		guard let main = scene.windows.first(where: { !($0 is CatWindow) && $0.isKeyWindow })
			?? scene.windows.first(where: { !($0 is CatWindow) })
		else { return }
		let tap = UITapGestureRecognizer(target: self, action: #selector(_screenTap(_:)))
		tap.cancelsTouchesInView = false
		tap.delaysTouchesBegan = false
		tap.delaysTouchesEnded = false
		tap.delegate = self
		main.addGestureRecognizer(tap)
		_tap = tap
	}

	@objc private func _tick(_ link: CADisplayLink) {
		let now = link.timestamp
		let dt = min(now - _lastTick, 0.1)
		_lastTick = now
		_pets.forEach { $0.tick(now: now, dt: dt) }
	}

	@objc private func _screenTap(_ tap: UITapGestureRecognizer) {
		guard _follows, let window = _window, tap.state == .ended else { return }
		let point = tap.location(in: window)
		for (index, pet) in _pets.enumerated() {
			let offset = CGFloat(index) * 30 - CGFloat(_pets.count - 1) * 15
			pet.walk(to: CGPoint(x: point.x + offset, y: point.y), running: true)
		}
	}
}

extension PixelCat: UIGestureRecognizerDelegate {
	func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
		true
	}
}

// MARK: - Pet

final class PetActor: NSObject {
	private enum Mood {
		case sit, walk, run, groom, sleep, held
	}

	let species: PetSpecies
	let view: UIImageView
	private weak var _window: UIWindow?
	private let _size: CGFloat = 48
	private var _images: [String: UIImage] = [:]

	private var _mood: Mood = .sit
	private var _moodEnds: CFTimeInterval = 0
	private var _target: CGPoint = .zero
	private var _frameClock: CFTimeInterval = 0
	private var _frameFlip = false
	private var _idleSince: CFTimeInterval = 0
	private var _lastZ: CFTimeInterval = 0

	init(species: PetSpecies, window: UIWindow) {
		self.species = species
		self._window = window
		self.view = UIImageView(frame: CGRect(x: 0, y: 0, width: 48, height: 48))
		super.init()
		view.layer.magnificationFilter = .nearest
		view.isUserInteractionEnabled = true
		view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(_pet)))
		view.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(_drag(_:))))
		_setMood(.sit, for: .random(in: 1...3))
	}

	func load(coat: CatCoat) {
		var images: [String: UIImage] = [:]
		for name in PetSprites.frames[species]?.keys.map({ $0 }) ?? [] {
			images[name] = PetSprites.image(name, species: species, coat: coat)
		}
		_images = images
		_render()
	}

	func place(at index: Int, of count: Int) {
		guard let window = _window else { return }
		let bounds = _bounds(in: window)
		guard _valid(bounds) else { return }
		let step = bounds.width / CGFloat(count + 1)
		view.center = CGPoint(x: bounds.minX + step * CGFloat(index + 1), y: bounds.maxY)
	}

	private func _bounds(in window: UIWindow) -> CGRect {
		let half = _size / 2
		return window.bounds
			.inset(by: window.safeAreaInsets)
			.insetBy(dx: half, dy: half)
	}

	private func _valid(_ rect: CGRect) -> Bool {
		!rect.isNull && rect.width > 0 && rect.height > 0
	}

	private func _setMood(_ mood: Mood, for seconds: Double) {
		_mood = mood
		_moodEnds = CACurrentMediaTime() + seconds
		_frameClock = 0
		if mood == .sit { _idleSince = CACurrentMediaTime() }
		_render()
	}

	func walk(to point: CGPoint, running: Bool) {
		guard let window = _window else { return }
		let bounds = _bounds(in: window)
		guard _valid(bounds) else { return }
		_target = CGPoint(
			x: min(max(point.x, bounds.minX), bounds.maxX),
			y: min(max(point.y, bounds.minY), bounds.maxY)
		)
		_setMood(running ? .run : .walk, for: 30)
	}

	private func _pickNext() {
		guard let window = _window else { return }
		let bounds = _bounds(in: window)
		guard _valid(bounds) else {
			_moodEnds = CACurrentMediaTime() + 1
			return
		}
		let idle = CACurrentMediaTime() - _idleSince
		let roll = Double.random(in: 0..<1)

		if idle > 8 && roll < 0.45 {
			_setMood(.sleep, for: .random(in: 8...20))
		} else if roll < 0.6 {
			walk(to: CGPoint(x: .random(in: bounds.minX...bounds.maxX), y: .random(in: bounds.minY...bounds.maxY)), running: false)
		} else if roll < 0.78 {
			_setMood(.groom, for: .random(in: 1.5...3))
		} else {
			_mood = .sit
			_moodEnds = CACurrentMediaTime() + .random(in: 2...5)
			_render()
		}
	}

	func tick(now: CFTimeInterval, dt: CFTimeInterval) {
		_frameClock += dt

		switch _mood {
		case .walk, .run:
			let speed: CGFloat = (_mood == .run ? 190 : 55) * species.speed
			let dx = _target.x - view.center.x
			let dy = _target.y - view.center.y
			let distance = hypot(dx, dy)
			let step = speed * CGFloat(dt)

			if distance <= step {
				view.center = _target
				_setMood(.sit, for: .random(in: 1.5...4))
			} else {
				view.center = CGPoint(x: view.center.x + dx / distance * step, y: view.center.y + dy / distance * step)
				if abs(dx) > 2 { view.transform = CGAffineTransform(scaleX: dx < 0 ? -1 : 1, y: 1) }
				if _frameClock > (_mood == .run ? 0.08 : 0.16) { _nextFrame() }
			}
		case .sleep:
			if _frameClock > 0.7 { _nextFrame() }
			if now - _lastZ > 1.6 {
				_lastZ = now
				_float("z", from: CGPoint(x: view.frame.maxX - 6, y: view.frame.minY + 14), color: .secondaryLabel)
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
		let name: String
		switch _mood {
		case .walk, .run: name = _frameFlip ? "walk2" : "walk1"
		case .sleep: name = _frameFlip ? "sleep2" : "sleep1"
		case .groom: name = _frameFlip ? "groom" : "sit"
		case .sit, .held: name = "sit"
		}
		view.image = _images[name]
		if _mood != .walk && _mood != .run { view.transform = .identity }
	}

	private func _float(_ text: String, from point: CGPoint, color: UIColor) {
		guard let host = view.superview else { return }
		let label = UILabel()
		label.text = text
		label.font = .systemFont(ofSize: 15, weight: .heavy)
		label.textColor = color
		label.sizeToFit()
		label.center = point
		label.isUserInteractionEnabled = false
		host.addSubview(label)

		UIView.animate(withDuration: 1.4, delay: 0, options: .curveEaseOut) {
			label.center.y -= 34
			label.center.x += .random(in: -8...8)
			label.alpha = 0
		} completion: { _ in
			label.removeFromSuperview()
		}
	}

	@objc private func _pet() {
		UIImpactFeedbackGenerator(style: .soft).impactOccurred()
		for i in 0..<3 {
			DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.15) {
				self._float("♥", from: CGPoint(x: self.view.center.x + .random(in: -12...12), y: self.view.frame.minY + 6), color: .systemPink)
			}
		}
		_setMood(.sit, for: .random(in: 2...4))
	}

	@objc private func _drag(_ pan: UIPanGestureRecognizer) {
		guard let window = _window else { return }
		switch pan.state {
		case .began:
			_mood = .held
			_render()
			UIImpactFeedbackGenerator(style: .light).impactOccurred()
		case .changed:
			view.center = pan.location(in: window)
		default:
			let bounds = _bounds(in: window)
			if _valid(bounds) {
				let landing = CGPoint(
					x: min(max(view.center.x, bounds.minX), bounds.maxX),
					y: min(max(view.center.y, bounds.minY), bounds.maxY)
				)
				UIView.animate(withDuration: 0.25) { self.view.center = landing }
			}
			_setMood(.sit, for: .random(in: 2...4))
		}
	}
}

/// Pet-only touches
final class CatWindow: UIWindow {
	var pets: [UIView] = []

	override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
		for pet in pets.reversed() where !pet.isHidden {
			if pet.point(inside: convert(point, to: pet), with: event) { return pet }
		}
		return nil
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
