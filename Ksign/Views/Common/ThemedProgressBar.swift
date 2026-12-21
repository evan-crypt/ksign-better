//
//  ThemedProgressBar.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct ThemedProgressBar: View {
	var value: Double
	@AppStorage(NBTheme.textKey) private var _themeText: String = ""
	
	var body: some View {
		let themed = NBTheme.colors(_themeText)
		let tint = AccentColorManager.shared.currentAccentColor
		let colors = themed.count > 1 ? themed : [tint.opacity(0.7), tint]
		let filled = min(max(value, 0), 1)
		
		GeometryReader { geo in
			ZStack(alignment: .leading) {
				Capsule().fill(Color(uiColor: .tertiarySystemFill))
				Capsule()
					.fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
					.overlay {
						if NBMotion.isOn, filled < 1 { Shine() }
					}
					.clipShape(Capsule())
					.frame(width: max(5, geo.size.width * filled))
					.animation(.smooth, value: value)
			}
		}
		.frame(height: 5)
		.accessibilityElement()
		.accessibilityValue(Text(filled, format: .percent.precision(.fractionLength(0))))
	}
}
