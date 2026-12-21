//
//  NBTheme.swift
//  NimbleKit
//

import SwiftUI

public enum NBTheme {
	public static let stripesKey = "Ksign.themeStripes"
	public static let textKey = "Ksign.themeText"
	public static let backgroundKey = "Ksign.themeBackground"

	public static func colors(_ raw: String) -> [Color] {
		raw.split(separator: ",").compactMap { color(hex: String($0)) }
	}

	public static func color(hex: String) -> Color? {
		let clean = hex.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "#", with: "")
		guard clean.count == 6, let value = UInt32(clean, radix: 16) else { return nil }
		return Color(
			red: Double((value >> 16) & 0xFF) / 255,
			green: Double((value >> 8) & 0xFF) / 255,
			blue: Double(value & 0xFF) / 255
		)
	}
	
	public static var stripes: [Color] {
		colors(UserDefaults.standard.string(forKey: stripesKey) ?? "")
	}

	public static var text: [Color] {
		colors(UserDefaults.standard.string(forKey: textKey) ?? "")
	}
}

struct NBThemedBackground: ViewModifier {
	@AppStorage(NBTheme.stripesKey) private var _stripes: String = ""
	@AppStorage(NBTheme.backgroundKey) private var _isOn: Bool = true
	@Environment(\.colorScheme) private var _scheme

	func body(content: Content) -> some View {
		let colors = NBTheme.colors(_stripes)
		if _isOn && !colors.isEmpty {
			content
				.scrollContentBackground(.hidden)
				.background {
					LinearGradient(
						colors: colors.map { $0.opacity(_scheme == .dark ? 0.24 : 0.2) },
						startPoint: .topLeading,
						endPoint: .bottomTrailing
					)
					.background(Color(uiColor: .systemGroupedBackground))
					.ignoresSafeArea()
				}
		} else {
			content
		}
	}
}

struct NBThemedText: ViewModifier {
	@AppStorage(NBTheme.textKey) private var _text: String = ""

	func body(content: Content) -> some View {
		let colors = NBTheme.colors(_text)
		if colors.count > 1 {
			content.foregroundStyle(
				LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
			)
		} else {
			content.foregroundStyle(.primary)
		}
	}
}

extension View {
	/// Flag wash behind lists
	public func nbThemedBackground() -> some View {
		modifier(NBThemedBackground())
	}

	/// Flag gradient text
	public func nbThemedText() -> some View {
		modifier(NBThemedText())
	}
}
