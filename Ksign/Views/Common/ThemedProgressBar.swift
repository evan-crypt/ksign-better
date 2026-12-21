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
		let colors = NBTheme.colors(_themeText)
		if colors.count > 1 {
			GeometryReader { geo in
				ZStack(alignment: .leading) {
					Capsule().fill(Color(uiColor: .tertiarySystemFill))
					Capsule()
						.fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
						.frame(width: max(4, geo.size.width * min(max(value, 0), 1)))
						.animation(.smooth, value: value)
				}
			}
			.frame(height: 5)
		} else {
			ProgressView(value: value)
				.progressViewStyle(.linear)
		}
	}
}
