//
//  BrowserView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct BrowserView: View {
	@Environment(\.dismiss) private var dismiss
	@ObservedObject var downloads: IPADownloadManager
	@StateObject private var _model = BrowserModel()
	@ObservedObject private var _bookmarks = Bookmarks.shared
	@State private var _address = ""
	@FocusState private var _isTyping: Bool
	
	var start: URL?
	
	var body: some View {
		VStack(spacing: 0) {
			_topBar()
			ZStack {
				if _model.url == nil {
					_home()
				} else {
					BrowserPage(model: _model)
				}
				if let problem = _model.problem { _failed(problem) }
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity)
			.overlay(alignment: .bottom) { _status() }
			_bottomBar()
		}
		.background(Color(uiColor: .systemBackground).ignoresSafeArea())
		.onAppear {
			_model.downloads = downloads
			if let start, _model.url == nil { _model.open(start) }
		}
		.onChange(of: _model.url) { url in
			if !_isTyping { _address = url?.absoluteString ?? "" }
		}
		.onChange(of: _isTyping) { typing in
			if !typing { _address = _model.url?.absoluteString ?? "" }
		}
	}
	
	@ViewBuilder
	private func _topBar() -> some View {
		VStack(spacing: 8) {
			HStack(spacing: 10) {
				HStack(spacing: 6) {
					Image(systemName: _model.url?.scheme == "https" ? "lock.fill" : "magnifyingglass")
						.font(.caption)
						.foregroundStyle(.secondary)
					TextField(String.localized("Search or enter website"), text: $_address)
						.keyboardType(.webSearch)
						.textInputAutocapitalization(.never)
						.autocorrectionDisabled()
						.submitLabel(.go)
						.focused($_isTyping)
						.onSubmit {
							_model.go(_address)
							_isTyping = false
						}
					if _isTyping, !_address.isEmpty {
						_icon("xmark.circle.fill", label: "Clear") { _address = "" }
							.foregroundStyle(.secondary)
					} else if _model.url != nil {
						_icon(
							_model.isLoading ? "xmark" : "arrow.clockwise",
							label: _model.isLoading ? "Stop" : "Reload"
						) {
							if _model.isLoading { _model.web.stopLoading() } else { _model.reload() }
						}
					}
				}
				.padding(.horizontal, 12)
				.frame(height: 40)
				.background(Color(uiColor: .secondarySystemBackground), in: Capsule())
				
				Button(String.localized("Done")) { dismiss() }
					.fontWeight(.semibold)
			}
			.padding(.horizontal)
			
			ThemedProgressBar(value: _model.progress)
				.opacity(_model.isLoading ? 1 : 0)
				.animation(NBMotion.isOn ? .smooth : nil, value: _model.isLoading)
		}
		.padding(.top, 8)
	}
	
	@ViewBuilder
	private func _bottomBar() -> some View {
		HStack {
			_icon("chevron.left", label: "Back") { _model.web.goBack() }
				.disabled(!_model.canGoBack)
			Spacer()
			_icon("chevron.right", label: "Forward") { _model.web.goForward() }
				.disabled(!_model.canGoForward)
			Spacer()
			_icon(_bookmarks.has(_model.url) ? "bookmark.fill" : "bookmark", label: "Bookmark") {
				if let url = _model.url { _bookmarks.toggle(url, title: _model.title) }
			}
			.disabled(_model.url == nil)
			Spacer()
			_icon("square.and.arrow.up", label: "Share") {
				if let url = _model.url { UIActivityViewController.show(activityItems: [url]) }
			}
			.disabled(_model.url == nil)
			Spacer()
			Menu {
				Button(.localized("Start Page"), systemImage: "house") {
					_model.web.stopLoading()
					_model.problem = nil
					_model.url = nil
				}
				Button(.localized("Open in Safari"), systemImage: "safari") {
					if let url = _model.url { UIApplication.shared.open(url) }
				}
				.disabled(_model.url == nil)
				Button(.localized("Clear Logins & Website Data"), systemImage: "trash", role: .destructive) {
					_model.clearData { _model.show(.localized("Website data cleared")) }
				}
			} label: {
				Image(systemName: "ellipsis.circle")
					.font(.title3)
					.frame(width: 44, height: 44)
			}
			.accessibilityLabel(Text(.localized("More")))
		}
		.padding(.horizontal, 20)
		.padding(.vertical, 2)
		.background(.bar)
	}
	
	@ViewBuilder
	private func _home() -> some View {
		List {
			if _bookmarks.list.isEmpty {
				Section {
					VStack(spacing: 10) {
						Image(systemName: "safari")
							.font(.system(size: 44))
							.foregroundStyle(.tint)
						Text(.localized("Browse and download IPAs"))
							.font(.headline)
						Text(.localized("Logins are kept, so sites that need an account work. IPA downloads are saved to your Downloads tab. Bookmark a page to see it here."))
							.font(.footnote)
							.foregroundStyle(.secondary)
							.multilineTextAlignment(.center)
					}
					.frame(maxWidth: .infinity)
					.padding(.vertical, 24)
				}
			} else {
				NBSection(.localized("Bookmarks")) {
					ForEach(_bookmarks.list) { item in
						Button {
							_model.open(item.url)
						} label: {
							VStack(alignment: .leading, spacing: 2) {
								Text(item.title).foregroundStyle(.primary).lineLimit(1)
								Text(item.url.absoluteString)
									.font(.caption)
									.foregroundStyle(.secondary)
									.lineLimit(1)
							}
						}
					}
					.onDelete { _bookmarks.remove($0) }
					.onMove { _bookmarks.move($0, $1) }
				}
			}
		}
		.nbThemedBackground()
	}
	
	@ViewBuilder
	private func _failed(_ text: String) -> some View {
		VStack(spacing: 12) {
			Image(systemName: "wifi.exclamationmark")
				.font(.system(size: 40))
				.foregroundStyle(.secondary)
			Text(.localized("Couldn't Open Page")).font(.headline)
			Text(text)
				.font(.footnote)
				.foregroundStyle(.secondary)
				.multilineTextAlignment(.center)
			Button {
				_model.problem = nil
				_model.reload()
			} label: {
				Text(.localized("Try Again")).bg()
			}
		}
		.padding(32)
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.background(Color(uiColor: .systemBackground))
	}
	
	@ViewBuilder
	private func _status() -> some View {
		VStack(spacing: 8) {
			if let notice = _model.notice {
				Text(notice)
					.font(.footnote.weight(.semibold))
					.lineLimit(2)
					.padding(.horizontal, 16)
					.padding(.vertical, 10)
					.background(.regularMaterial, in: Capsule())
					.transition(.move(edge: .bottom).combined(with: .opacity))
			}
			if let item = downloads.activeItems.first {
				VStack(alignment: .leading, spacing: 6) {
					HStack {
						Text(item.title).lineLimit(1)
						Spacer()
						Text(item.progressText).foregroundStyle(.secondary)
					}
					.font(.caption)
					ThemedProgressBar(value: item.progress)
				}
				.padding(12)
				.background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
			}
		}
		.padding(12)
	}
	
	@ViewBuilder
	private func _icon(_ name: String, label: String, action: @escaping () -> Void) -> some View {
		Button(action: action) {
			Image(systemName: name)
				.font(.title3)
				.frame(width: 44, height: 44)
				.contentShape(Rectangle())
		}
		.accessibilityLabel(Text(verbatim: .localized(label)))
	}
}
