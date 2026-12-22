//
//  WiFiView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct WiFiView: View {
	@StateObject private var _server = WiFiServer()
	
	var body: some View {
		NBNavigationView(.localized("Wi-Fi Transfer"), displayMode: .inline) {
			List {
				if let address = _server.address {
					Section {
						VStack(spacing: 14) {
							Image(systemName: "laptopcomputer.and.iphone")
								.font(.system(size: 44))
								.foregroundStyle(.tint)
							Text(.localized("Open this on your computer"))
								.font(.subheadline)
								.foregroundStyle(.secondary)
							Text(verbatim: address)
								.font(.title3.monospaced().weight(.semibold))
								.minimumScaleFactor(0.6)
								.lineLimit(1)
								.textSelection(.enabled)
							Text(.localized("Then enter this code"))
								.font(.subheadline)
								.foregroundStyle(.secondary)
							Text(verbatim: _server.code)
								.font(.system(size: 38, weight: .bold, design: .monospaced))
								.kerning(6)
								.nbThemedText()
								.accessibilityLabel(Text(verbatim: _server.code.map(String.init).joined(separator: " ")))
						}
						.frame(maxWidth: .infinity)
						.padding(.vertical, 16)
					} footer: {
						Text(.localized("Both devices need the same Wi-Fi. Keep this screen open while sending. IPAs go to your Library, tweaks to the Tweaks Library and everything else to Files."))
					}
				} else if let problem = _server.problem {
					Section {
						VStack(spacing: 12) {
							Image(systemName: "wifi.exclamationmark")
								.font(.system(size: 40))
								.foregroundStyle(.secondary)
							Text(problem).multilineTextAlignment(.center)
							Button {
								_server.start()
							} label: {
								Text(.localized("Try Again")).bg()
							}
						}
						.frame(maxWidth: .infinity)
						.padding(.vertical, 24)
					}
				}
				
				if !_server.items.isEmpty {
					NBSection(.localized("Received")) {
						ForEach(_server.items) { item in
							_row(item)
						}
					}
				}
			}
			.nbThemedBackground()
			.animation(NBMotion.isOn ? .snappy : nil, value: _server.items.count)
			.toolbar {
				NBToolbarButton(role: .close)
			}
		}
		.interactiveDismissDisabled()
		.onAppear { _server.start() }
		.onDisappear { _server.stop() }
	}
	
	@ViewBuilder
	private func _row(_ item: WiFiServer.Item) -> some View {
		HStack(spacing: 12) {
			switch item.stage {
			case .receiving, .adding:
				ProgressView().frame(width: 24)
			case .done:
				Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).frame(width: 24)
			case .failed:
				Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).frame(width: 24)
			}
			VStack(alignment: .leading, spacing: 2) {
				Text(item.name).lineLimit(1)
				Text(_detail(item.stage))
					.font(.caption)
					.foregroundStyle(.secondary)
			}
		}
	}
	
	private func _detail(_ stage: WiFiServer.Stage) -> String {
		switch stage {
		case .receiving: return .localized("Receiving…")
		case .adding: return .localized("Adding…")
		case .done(let text), .failed(let text): return text
		}
	}
}
