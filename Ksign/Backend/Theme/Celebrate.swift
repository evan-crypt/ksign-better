//
//  Celebrate.swift
//  Ksign
//

import UIKit

enum Celebrate {
	static let confettiKey = "Ksign.confetti"
	static let hapticsKey = "Ksign.haptics"

	static var confettiOn: Bool {
		UserDefaults.standard.object(forKey: confettiKey) as? Bool ?? true
	}

	static var hapticsOn: Bool {
		UserDefaults.standard.object(forKey: hapticsKey) as? Bool ?? true
	}

	private static var _last = Date.distantPast

	static func fire() {
		DispatchQueue.main.async {
			// skip bulk spam
			guard Date().timeIntervalSince(_last) > 2 else { return }
			_last = Date()
			if hapticsOn { boop() }
			if confettiOn { confetti() }
		}
	}

	static func boop() {
		let soft = UIImpactFeedbackGenerator(style: .soft)
		let light = UIImpactFeedbackGenerator(style: .light)
		soft.prepare()
		light.prepare()
		soft.impactOccurred(intensity: 0.7)
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
			light.impactOccurred(intensity: 1)
		}
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
			UINotificationFeedbackGenerator().notificationOccurred(.success)
		}
	}

	static func confetti() {
		guard let window = _keyWindow() else { return }

		var colors = ThemeManager.shared.theme.stripes.compactMap { UIColor(themeHex: $0) }
		if colors.isEmpty {
			colors = [AccentColorManager.shared.currentUIColor, .systemPink, .systemYellow, .systemTeal, .systemPurple]
		}

		let emitter = CAEmitterLayer()
		emitter.emitterPosition = CGPoint(x: window.bounds.midX, y: -12)
		emitter.emitterShape = .line
		emitter.emitterSize = CGSize(width: window.bounds.width, height: 1)
		emitter.beginTime = CACurrentMediaTime()

		var cells: [CAEmitterCell] = []
		for color in colors {
			for image in [_piece(color, round: false), _piece(color, round: true), _sparkle(color)] {
				guard let image else { continue }
				let cell = CAEmitterCell()
				cell.contents = image.cgImage
				cell.birthRate = 7
				cell.lifetime = 5
				cell.velocity = 210
				cell.velocityRange = 90
				cell.emissionLongitude = .pi
				cell.emissionRange = .pi / 5
				cell.yAcceleration = 160
				cell.spin = 3
				cell.spinRange = 6
				cell.scale = 0.6
				cell.scaleRange = 0.3
				cell.alphaSpeed = -0.18
				cells.append(cell)
			}
		}
		emitter.emitterCells = cells

		window.layer.addSublayer(emitter)

		DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
			emitter.birthRate = 0
		}
		DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
			emitter.removeFromSuperlayer()
		}
	}

	private static func _keyWindow() -> UIWindow? {
		let windows = UIApplication.shared.connectedScenes
			.compactMap { $0 as? UIWindowScene }
			.flatMap(\.windows)
		return windows.first(where: \.isKeyWindow) ?? windows.first
	}

	private static func _piece(_ color: UIColor, round: Bool) -> UIImage? {
		let size = round ? CGSize(width: 9, height: 9) : CGSize(width: 7, height: 13)
		return UIGraphicsImageRenderer(size: size).image { _ in
			color.setFill()
			let rect = CGRect(origin: .zero, size: size)
			(round ? UIBezierPath(ovalIn: rect) : UIBezierPath(roundedRect: rect, cornerRadius: 2)).fill()
		}
	}

	private static func _sparkle(_ color: UIColor) -> UIImage? {
		let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
		guard let symbol = UIImage(systemName: "sparkle", withConfiguration: config)?
			.withTintColor(color, renderingMode: .alwaysOriginal)
		else { return nil }
		// bitmap for emitter
		return UIGraphicsImageRenderer(size: symbol.size).image { _ in
			symbol.draw(at: .zero)
		}
	}
}
