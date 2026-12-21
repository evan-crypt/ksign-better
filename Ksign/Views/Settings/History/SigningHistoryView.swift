//
//  SigningHistoryView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct SigningHistoryView: View {
	@ObservedObject private var _history = SigningHistory.shared
	@State private var _search = ""
	@State private var _isClearing = false

	private var _filtered: [SignRecord] {
		guard !_search.isEmpty else { return _history.records }
		return _history.records.filter {
			$0.name.localizedCaseInsensitiveContains(_search)
			|| $0.identifier.localizedCaseInsensitiveContains(_search)
			|| ($0.certificate?.localizedCaseInsensitiveContains(_search) ?? false)
		}
	}

	private struct DayGroup: Identifiable {
		var day: Date
		var records: [SignRecord]
		var id: Date { day }
	}
	
	private var _days: [DayGroup] {
		let groups = Dictionary(grouping: _filtered) { Calendar.current.startOfDay(for: $0.date) }
		return groups.keys.sorted(by: >).map { DayGroup(day: $0, records: groups[$0] ?? []) }
	}

	var body: some View {
		NBList(.localized("Signing History"), type: .list) {
			ForEach(_days) { group in
				Section(group.day.formatted(date: .complete, time: .omitted)) {
					ForEach(group.records) { record in
						_row(record)
					}
					.onDelete { offsets in
						_history.remove(Set(offsets.map { group.records[$0].id }))
					}
				}
			}
		}
		.searchable(text: $_search)
		.overlay {
			if _filtered.isEmpty {
				if #available(iOS 17, *) {
					ContentUnavailableView {
						Label(.localized("No History"), systemImage: "clock.arrow.circlepath")
					} description: {
						Text(.localized("Apps you sign will show up here."))
					}
				}
			}
		}
		.toolbar {
			if !_history.records.isEmpty {
				ToolbarItem(placement: .topBarTrailing) {
					Button(.localized("Clear"), role: .destructive) {
						_isClearing = true
					}
				}
			}
		}
		.confirmationDialog(.localized("Clear all signing history?"), isPresented: $_isClearing, titleVisibility: .visible) {
			Button(.localized("Clear History"), role: .destructive) {
				_history.clear()
			}
		}
	}

	@ViewBuilder
	private func _row(_ record: SignRecord) -> some View {
		VStack(alignment: .leading, spacing: 4) {
			HStack {
				Text(record.name)
					.font(.headline)
					.lineLimit(1)
				Spacer()
				Text(record.date.formatted(date: .omitted, time: .shortened))
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			Text([record.version, record.identifier].filter { !$0.isEmpty }.joined(separator: " • "))
				.font(.subheadline)
				.foregroundStyle(.secondary)
				.lineLimit(1)
			Label(record.certificate ?? .localized("No certificate (modify only)"), systemImage: "signature")
				.font(.caption)
				.foregroundStyle(.tint)
		}
		.padding(.vertical, 2)
	}
}
