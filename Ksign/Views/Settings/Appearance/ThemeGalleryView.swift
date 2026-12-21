//
//  ThemeGalleryView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct ThemeGalleryView: View {
	@Binding var selection: AppTheme
	@Namespace private var _ring
	
	private let _columns = [GridItem(.adaptive(minimum: 92), spacing: 12)]
	
	var body: some View {
		LazyVGrid(columns: _columns, spacing: 14) {
			ForEach(AppTheme.allCases) { theme in
				_cell(theme)
					.accessibilityHidden(true)
					.overlay { _button(theme) }
			}
		}
		.padding(.vertical, 6)
	}
	
	@ViewBuilder
	private func _button(_ theme: AppTheme) -> some View {
		GeometryReader { geo in
			Button {
				_pick(theme, at: geo.frame(in: .global))
			} label: {
				Color.clear.contentShape(Rectangle())
			}
			.buttonStyle(.plain)
			.accessibilityLabel(theme.name)
			.accessibilityAddTraits(selection == theme ? .isSelected : [])
		}
	}
	
	private func _pick(_ theme: AppTheme, at frame: CGRect) {
		guard selection != theme else { return }
		UIImpactFeedbackGenerator(style: .soft).impactOccurred()
		ThemeReveal.run(from: CGPoint(x: frame.midX, y: frame.midY)) {
			NBMotion.run(NBMotion.spring) { selection = theme }
		}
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
							.matchedGeometryEffect(id: "ring", in: _ring)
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
							.transition(.scale.combined(with: .opacity))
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
