//
//  BackupView.swift
//  Ksign
//

import SwiftUI
import NimbleViews
import UniformTypeIdentifiers

struct BackupView: View {
	@State private var _exportURL: URL?
	@State private var _isImporting = false
	@State private var _isWorking = false
	
	var body: some View {
		NBList(.localized("Backup & Restore")) {
			NBSection(.localized("Export")) {
				Button(.localized("Export Settings"), systemImage: "square.and.arrow.up") {
					_export()
				}
			} footer: {
				Text(.localized("Saves your appearance, theme, signing options, added sources and signing history to a file. Certificates aren't included."))
			}
			
			NBSection(.localized("Import")) {
				Button(.localized("Import Settings"), systemImage: "square.and.arrow.down") {
					_isImporting = true
				}
				.disabled(_isWorking)
			} footer: {
				Text(.localized("Restores a backup file. Sources from the backup are added to your current ones."))
			}
		}
		.sheet(item: $_exportURL) { url in
			FileExporterRepresentableView(urlsToExport: [url], asCopy: true) { _ in
				_exportURL = nil
			}
		}
		.sheet(isPresented: $_isImporting) {
			FileImporterRepresentableView(allowedContentTypes: [.json]) { urls in
				guard let url = urls.first else { return }
				// wait for picker to close
				DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
					_import(url)
				}
			}
		}
	}
	
	private func _export() {
		do {
			_exportURL = try SettingsBackup.export()
		} catch {
			UIAlertController.showAlertWithOk(title: .localized("Error"), message: error.localizedDescription)
		}
	}
	
	private func _import(_ url: URL) {
		do {
			let sources = try SettingsBackup.restore(from: url)
			_isWorking = true
			SettingsBackup.addSources(sources) { added in
				_isWorking = false
				AccentColorManager.shared.updateGlobalTintColor()
				CertExpiry.schedule()
				UIAlertController.showAlertWithOk(
					title: .localized("Success"),
					message: .localized("Settings restored. %lld sources added. Some changes apply after restarting Ksign.", arguments: Int64(added))
				)
			}
		} catch {
			UIAlertController.showAlertWithOk(title: .localized("Error"), message: error.localizedDescription)
		}
	}
}
