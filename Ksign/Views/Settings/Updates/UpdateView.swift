//
//  UpdateView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct UpdateView: View {
	@ObservedObject private var _updater = Updater.shared
	@AppStorage(Updater.autoKey) private var _isAuto = true
	
	var body: some View {
		NBList(.localized("Updates")) {
			Section {
				LabeledContent(String.localized("Installed")) {
					Text(verbatim: "\(Bundle.main.version) (\(Updater.build))")
				}
				_status()
			}
			
			if let release = _updater.release {
				if !release.changes.isEmpty {
					NBSection(.localized("What's New")) {
						ForEach(Array(release.changes.enumerated()), id: \.offset) { _, line in
							Text(verbatim: line)
						}
					}
				}
				
				Section {
					Button(.localized("Download & Sign"), systemImage: "arrow.down.circle") {
						_install(release)
					}
					Button(.localized("View on GitHub"), systemImage: "safari") {
						UIApplication.shared.open(release.page)
					}
				} footer: {
					Text(.localized("Ksign downloads the new version and opens the signing screen. Use the same certificate and bundle ID as now, so it installs over this copy and keeps your data."))
				}
			}
			
			Section {
				Button(.localized("Check for Updates"), systemImage: "arrow.clockwise") {
					Task { await _updater.check() }
				}
				.disabled(_updater.state == .checking)
				Toggle(.localized("Check Automatically"), isOn: $_isAuto)
			}
		}
		.task {
			if _updater.state == .idle { await _updater.check() }
		}
	}
	
	@ViewBuilder
	private func _status() -> some View {
		switch _updater.state {
		case .idle, .checking:
			HStack(spacing: 10) {
				ProgressView()
				Text(.localized("Checking…")).foregroundStyle(.secondary)
			}
		case .current:
			Label(.localized("You're up to date"), systemImage: "checkmark.circle.fill")
				.foregroundStyle(.green)
		case .found(let release):
			LabeledContent(String.localized("Available")) {
				Text(verbatim: "\(release.version) (\(release.build))")
					.fontWeight(.semibold)
					.foregroundStyle(.tint)
			}
		case .failed(let text):
			Label(text, systemImage: "exclamationmark.triangle.fill")
				.foregroundStyle(.orange)
		}
	}
	
	private func _install(_ release: AppRelease) {
		let isStarted = _updater.install(release)
		UIAlertController.showAlertWithOk(
			title: isStarted ? String.localized("Downloading") : String.localized("Error"),
			message: isStarted
				? String.localized("The signing screen opens when the download is done.")
				: String.localized("This release has no IPA file.")
		)
	}
}
