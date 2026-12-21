//
//  Text+bg.swift
//  Ksign
//
//  Created by Nagata Asami on 14/8/25.
//

import SwiftUI
import NimbleViews

extension Text {
    func bg() -> some View {
        self.padding(.horizontal, 12)
            .frame(height: 29)
            .modifier(style())
            .clipShape(Capsule())
    }
}

struct style: ViewModifier {
    @AppStorage(NBTheme.textKey) private var _themeText: String = ""
    
    func body(content: Content) -> some View {
        let colors = NBTheme.colors(_themeText)
        if colors.count > 1 {
            content
                .foregroundStyle(.primary)
                .background(LinearGradient(colors: colors.map { $0.opacity(0.35) }, startPoint: .leading, endPoint: .trailing))
        } else if #available(iOS 26.0, *) {
            content.glassEffect()
        } else {
            content.background(Color(uiColor: .quaternarySystemFill))
        }
    }
}
