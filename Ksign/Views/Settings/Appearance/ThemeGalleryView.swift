//
//  ThemeGalleryView.swift
//  Ksign
//

import SwiftUI

struct ThemeGalleryView: View {
	@Binding var selection: AppTheme
	
	private let _columns = [GridItem(.adaptive(minimum: 92), spacing: 12)]
	
	var body: some View {
		LazyVGrid(columns: _columns, spacing: 14) {
			ForEach(AppTheme.allCases) { theme in
				Button {
					withAnimation(.snappy) { selection = theme }
					UIImpactFeedbackGenerator(style: .soft).impactOccurred()
				} label: {
					_cell(theme)
				}
				.buttonStyle(.plain)
			}
		}
		.padding(.vertical, 6)
	}
	
	@ViewBuilder
	private func _cell(_ theme: AppTheme) -> some View {
		let isSelected = selection == theme
		
		VStack(spacing: 6) {
			FlagSwatch(theme: theme)
				.frame(height: 56)
				.clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
				.overlay {
					RoundedRectangle(cornerRadius: 12, style: .continuous)
						.strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
				}
				.overlay {
					if isSelected {
						RoundedRectangle(cornerRadius: 14, style: .continuous)
							.strokeBorder(Color.accentColor, lineWidth: 3)
							.padding(-4)
					}
				}
				.overlay(alignment: .bottomTrailing) {
					if isSelected {
						Image(systemName: "checkmark.circle.fill")
							.symbolRenderingMode(.palette)
							.foregroundStyle(.white, Color.accentColor)
							.font(.title3)
							.padding(4)
					}
				}
			
			Text(theme.name)
				.font(.caption)
				.fontWeight(isSelected ? .semibold : .regular)
				.lineLimit(1)
				.minimumScaleFactor(0.8)
		}
		.contentShape(Rectangle())
	}
}

struct FlagSwatch: View {
	var theme: AppTheme
	
	var body: some View {
		if theme == .none {
			ZStack {
				Color(uiColor: .secondarySystemFill)
				Image(systemName: "circle.slash")
					.font(.title2)
					.foregroundStyle(.secondary)
			}
		} else {
			VStack(spacing: 0) {
				ForEach(Array(theme.stripeColors.enumerated()), id: \.offset) { _, color in
					color
				}
			}
		}
	}
}
