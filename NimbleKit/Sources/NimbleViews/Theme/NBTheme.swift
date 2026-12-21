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

private struct NBBackdropKey: EnvironmentKey {
	static let defaultValue = false
}

private struct NBPlainRowsKey: EnvironmentKey {
	static let defaultValue = false
}

extension EnvironmentValues {
	/// Wash already drawn
	var nbBackdrop: Bool {
		get { self[NBBackdropKey.self] }
		set { self[NBBackdropKey.self] = newValue }
	}
	
	/// Clear row cells
	var nbPlainRows: Bool {
		get { self[NBPlainRowsKey.self] }
		set { self[NBPlainRowsKey.self] = newValue }
	}
}

struct NBThemedBackground: ViewModifier {
	var plain: Bool
	
	@AppStorage(NBTheme.textKey) private var _text: String = ""
	@AppStorage(NBTheme.backgroundKey) private var _isOn: Bool = true
	@Environment(\.colorScheme) private var _scheme
	@Environment(\.nbBackdrop) private var _hasBackdrop
	
	func body(content: Content) -> some View {
		let colors = NBTheme.colors(_text)
		if _isOn && !colors.isEmpty {
			if _hasBackdrop {
				content
					.scrollContentBackground(.hidden)
					.environment(\.nbPlainRows, plain)
			} else {
				content
					.scrollContentBackground(.hidden)
					.environment(\.nbPlainRows, plain)
					.environment(\.nbBackdrop, true)
					.background {
						NBThemeWash(colors: colors, dark: _scheme == .dark)
							.ignoresSafeArea()
					}
			}
		} else {
			content
		}
	}
}

struct NBThemeWash: View {
	var colors: [Color]
	var dark: Bool
	
	@AppStorage(NBMotion.animationsKey) private var _animations: Bool = true
	@AppStorage(NBMotion.livingKey) private var _living: Bool = true
	@Environment(\.accessibilityReduceMotion) private var _reduceMotion
	
	private var _isLiving: Bool {
		_animations && _living && !_reduceMotion && !ProcessInfo.processInfo.isLowPowerModeEnabled
	}
	
	var body: some View {
		let fade = _isLiving ? 0.5 : 1.0
		ZStack {
			Color(uiColor: dark ? .black : .systemGroupedBackground)
			LinearGradient(
				colors: colors.map { $0.opacity((dark ? 0.32 : 0.22) * fade) },
				startPoint: .topLeading,
				endPoint: .bottomTrailing
			)
			if _isLiving {
				NBAurora(colors: colors, strength: dark ? 0.34 : 0.28)
			}
			LinearGradient(
				colors: [.clear, Color(uiColor: dark ? .black : .systemGroupedBackground).opacity(0.55)],
				startPoint: .top,
				endPoint: .bottom
			)
		}
	}
}

struct NBThemedRow: ViewModifier {
	@AppStorage(NBTheme.textKey) private var _text: String = ""
	@AppStorage(NBTheme.backgroundKey) private var _isOn: Bool = true
	@Environment(\.nbPlainRows) private var _plain
	
	func body(content: Content) -> some View {
		if _plain && _isOn && !_text.isEmpty {
			content.listRowBackground(Color.clear)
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
	/// Flag list wash
	public func nbThemedBackground(plain: Bool = false) -> some View {
		modifier(NBThemedBackground(plain: plain))
	}
	
	/// Clear plain row
	public func nbThemedRow() -> some View {
		modifier(NBThemedRow())
	}

	/// Flag gradient text
	public func nbThemedText() -> some View {
		modifier(NBThemedText())
	}
}
