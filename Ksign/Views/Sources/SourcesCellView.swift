//
//  SourcesCellView.swift
//  Feather
//
//  Created by samara on 1.05.2025.
//

import SwiftUI
import NimbleViews
import NukeUI

// MARK: - View
struct SourcesCellView: View {
	@ObservedObject private var _pins = PinnedSources.shared
	var source: AltSource
	
	// MARK: Body
	var body: some View {
		FRIconCellView(
			title: source.name ?? .localized("Unknown"),
			subtitle: source.sourceURL?.absoluteString ?? "",
			iconUrl: source.iconURL,
			trailing: _pins.has(source) ? AnyView(
				Image(systemName: "pin.fill")
					.font(.footnote)
					.foregroundStyle(.tint)
			) : nil
		)
		.swipeActions(edge: .leading) {
			_pinAction(for: source)
		}
		.swipeActions {
			_actions(for: source)
			_contextActions(for: source)
		}
		.contextMenu {
			_pinAction(for: source)
			_contextActions(for: source)
			Divider()
			_actions(for: source)
		}
	}
}

// MARK: - Extension: View
extension SourcesCellView {
	@ViewBuilder
	private func _actions(for source: AltSource) -> some View {
		Button(.localized("Delete"), systemImage: "trash", role: .destructive) {
			_pins.remove(source)
			Storage.shared.deleteSource(for: source)
		}
	}
	
	@ViewBuilder
	private func _pinAction(for source: AltSource) -> some View {
		let isPinned = _pins.has(source)
		Button(
			isPinned ? String.localized("Unpin") : String.localized("Pin"),
			systemImage: isPinned ? "pin.slash" : "pin"
		) {
			_pins.toggle(source)
		}
		.tint(.orange)
	}
	
	@ViewBuilder
	private func _contextActions(for source: AltSource) -> some View {
		Button(.localized("Copy"), systemImage: "doc.on.clipboard") {
			UIPasteboard.general.string = source.sourceURL?.absoluteString
		}
	}
}
