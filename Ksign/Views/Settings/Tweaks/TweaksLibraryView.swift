//
//  TweaksLibraryView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct TweaksLibraryView: View {
	@State private var _tweaks: [URL] = []
	@State private var _defaults: Set<String> = []
	@State private var _search = ""
	@State private var _isImporting = false
	@State private var _isShown = false
	@State private var _renaming: URL?
	@State private var _newName = ""
	
	private var _shown: [URL] {
		guard !_search.isEmpty else { return _tweaks }
		return _tweaks.filter { $0.lastPathComponent.localizedCaseInsensitiveContains(_search) }
	}
	
	var body: some View {
		NBList(.localized("Tweaks Library")) {
			if !_tweaks.isEmpty {
				Section {
					ForEach(Array(_shown.enumerated()), id: \.element.absoluteString) { index, url in
						_row(url)
							.nbCascade(index, shown: _isShown)
					}
				} header: {
					Text(.localized("Tweaks")).nbThemedText()
				} footer: {
					Text(.localized("Turn on Auto-Add for tweaks you want in every app you sign. You can still turn them off for one app in its Tweaks screen."))
				}
			}
		}
		.searchable(text: $_search, prompt: Text(.localized("Search Tweaks")))
		.overlay {
			if _tweaks.isEmpty {
				VStack(spacing: 12) {
					Image(systemName: "puzzlepiece.extension")
						.font(.system(size: 40))
						.foregroundStyle(.secondary)
					Text(.localized("No Tweaks"))
						.font(.headline)
					Text(.localized("Import .dylib, .deb, .framework or .bundle files to keep them here for signing."))
						.font(.footnote)
						.foregroundStyle(.secondary)
						.multilineTextAlignment(.center)
						.padding(.horizontal, 32)
					Button {
						_isImporting = true
					} label: {
						Text(.localized("Import")).bg()
					}
				}
			}
		}
		.toolbar {
			NBToolbarButton(systemImage: "plus", style: .icon, placement: .topBarTrailing) {
				_isImporting = true
			}
		}
		.sheet(isPresented: $_isImporting) {
			FileImporterRepresentableView(
				allowedContentTypes: [.item],
				allowsMultipleSelection: true,
				onDocumentsPicked: { urls in
					TweaksLibrary.add(urls)
					_load()
				}
			)
		}
		.alert(String.localized("Rename Tweak"), isPresented: Binding(
			get: { _renaming != nil },
			set: { if !$0 { _renaming = nil } }
		)) {
			TextField(String.localized("Name"), text: $_newName)
			Button(String.localized("Cancel"), role: .cancel) { _renaming = nil }
			Button(String.localized("Save")) {
				if let url = _renaming {
					_ = TweaksLibrary.rename(url, to: _newName)
				}
				_renaming = nil
				_load()
			}
		}
		.onAppear {
			_load()
			DispatchQueue.main.async { _isShown = true }
		}
	}
	
	@ViewBuilder
	private func _row(_ url: URL) -> some View {
		let isDefault = _defaults.contains(url.lastPathComponent)
		HStack(spacing: 12) {
			Image(systemName: TweaksLibrary.icon(url))
				.font(.title3)
				.foregroundStyle(.tint)
				.frame(width: 32)
			
			VStack(alignment: .leading, spacing: 2) {
				Text(url.lastPathComponent)
					.lineLimit(2)
				Text(_detail(url))
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			
			if isDefault {
				Image(systemName: "bolt.fill")
					.font(.caption)
					.foregroundStyle(.tint)
			}
		}
		.contextMenu {
			Button {
				TweaksLibrary.setDefault(url, !isDefault)
				_load()
			} label: {
				Label(isDefault ? String.localized("Stop Auto-Adding") : String.localized("Auto-Add When Signing"), systemImage: "bolt")
			}
			Button {
				_newName = url.deletingPathExtension().lastPathComponent
				_renaming = url
			} label: {
				Label(.localized("Rename"), systemImage: "pencil")
			}
			ShareLink(item: url) {
				Label(.localized("Share"), systemImage: "square.and.arrow.up")
			}
			Button(role: .destructive) {
				TweaksLibrary.remove(url)
				_load()
			} label: {
				Label(.localized("Delete"), systemImage: "trash")
			}
		}
		.swipeActions(edge: .trailing, allowsFullSwipe: true) {
			Button(role: .destructive) {
				TweaksLibrary.remove(url)
				_load()
			} label: {
				Label(.localized("Delete"), systemImage: "trash")
			}
		}
		.swipeActions(edge: .leading) {
			Button {
				TweaksLibrary.setDefault(url, !isDefault)
				_load()
			} label: {
				Label(.localized("Auto-Add"), systemImage: isDefault ? "bolt.slash" : "bolt")
			}
			.tint(.accentColor)
		}
	}
	
	private func _detail(_ url: URL) -> String {
		var parts = [TweaksLibrary.kind(url)]
		parts.append(ByteCountFormatter.string(fromByteCount: TweaksLibrary.size(url), countStyle: .file))
		if let date = TweaksLibrary.date(url) {
			parts.append(date.formatted(date: .abbreviated, time: .omitted))
		}
		return parts.joined(separator: " · ")
	}
	
	private func _load() {
		_tweaks = TweaksLibrary.list()
		_defaults = TweaksLibrary.defaults
	}
}
