//
//  ThemeManager.swift
//  Ksign
//

import SwiftUI
import UIKit
import NimbleViews

final class ThemeManager: ObservableObject {
	static let shared = ThemeManager()
	static let themeKey = "Ksign.theme"

	@Published var theme: AppTheme {
		didSet {
			UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey)
			apply()
		}
	}

	private init() {
		let raw = UserDefaults.standard.string(forKey: Self.themeKey) ?? ""
		theme = AppTheme(rawValue: raw) ?? .none
	}

	func reload() {
		let raw = UserDefaults.standard.string(forKey: Self.themeKey) ?? ""
		let saved = AppTheme(rawValue: raw) ?? .none
		if saved != theme {
			theme = saved
		} else {
			apply()
		}
	}
	
	var tintUIColor: UIColor? {
		theme.tint.flatMap { UIColor(themeHex: $0) }
	}

	func apply() {
		let defaults = UserDefaults.standard
		defaults.set(theme.stripes.joined(separator: ","), forKey: NBTheme.stripesKey)
		defaults.set(theme.text.joined(separator: ","), forKey: NBTheme.textKey)
		AccentColorManager.shared.objectWillChange.send()
		AccentColorManager.shared.updateGlobalTintColor()
		_applyTitles()
	}

	private func _applyTitles() {
		let colors = theme.text.compactMap { UIColor(themeHex: $0) }
		var attrs: [NSAttributedString.Key: Any]? = nil

		if colors.count > 1, let image = Self.stripeImage(colors + colors.reversed(), size: CGSize(width: 420, height: 60), vertical: false) {
			attrs = [.foregroundColor: UIColor(patternImage: image)]
		}

		UINavigationBar.appearance().largeTitleTextAttributes = attrs

		DispatchQueue.main.async {
			for window in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows) {
				Self._navBars(in: window).forEach { $0.largeTitleTextAttributes = attrs }
			}
		}
	}

	private static func _navBars(in view: UIView) -> [UINavigationBar] {
		var bars: [UINavigationBar] = []
		if let bar = view as? UINavigationBar { bars.append(bar) }
		for sub in view.subviews { bars += _navBars(in: sub) }
		return bars
	}

	/// Smooth gradient image
	static func stripeImage(_ colors: [UIColor], size: CGSize, vertical: Bool) -> UIImage? {
		guard colors.count > 1 else { return nil }
		let renderer = UIGraphicsImageRenderer(size: size)
		return renderer.image { ctx in
			let cgColors = colors.map(\.cgColor) as CFArray
			guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cgColors, locations: nil) else { return }
			let end = vertical ? CGPoint(x: 0, y: size.height) : CGPoint(x: size.width, y: 0)
			ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: end, options: [])
		}
	}
}

extension UIColor {
	convenience init?(themeHex hex: String) {
		let clean = hex.replacingOccurrences(of: "#", with: "")
		guard clean.count == 6, let value = UInt32(clean, radix: 16) else { return nil }
		self.init(
			red: CGFloat((value >> 16) & 0xFF) / 255,
			green: CGFloat((value >> 8) & 0xFF) / 255,
			blue: CGFloat(value & 0xFF) / 255,
			alpha: 1
		)
	}
}
