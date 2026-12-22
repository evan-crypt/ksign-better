//
//  AppDataView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct AppDataView: View {
	@StateObject private var _store = AppDataStore()
	@State private var _search = ""
	
	private var _allowed: [InstalledApp] {
		_store.apps.filter { $0.isAllowed && _matches($0) }
	}
	
	private var _blocked: [InstalledApp] {
		_store.apps.filter { !$0.isAllowed && _matches($0) }
	}
	
	private func _matches(_ app: InstalledApp) -> Bool {
		_search.isEmpty || app.name.localizedCaseInsensitiveContains(_search) || app.id.localizedCaseInsensitiveContains(_search)
	}
	
	var body: some View {
		NBList(.localized("App Data")) {
			if let problem = _store.problem {
				Section {
					Label(problem, systemImage: "exclamationmark.triangle.fill")
						.foregroundStyle(.orange)
					Button(.localized("Try Again"), systemImage: "arrow.clockwise") {
						Task { await _store.load() }
					}
					NavigationLink(destination: NBList(.localized("Connection")) { TunnelView() }) {
						Label(.localized("Connection Setup"), systemImage: "network")
					}
				}
			}
			
			if !_store.backups.isEmpty {
				NBSection(.localized("Backups"), secondary: _store.backups.count.description) {
					ForEach(_store.backups) { _backupRow($0) }
				} footer: {
					Text(.localized("Restoring replaces the app's current data. A safety backup of it is saved first."))
				}
			}
			
			if _store.isLoading && _store.apps.isEmpty {
				Section {
					HStack(spacing: 12) {
						ProgressView()
						Text(.localized("Reading installed apps…")).foregroundStyle(.secondary)
					}
				}
			}
			
			if !_allowed.isEmpty {
				NBSection(.localized("Can Be Backed Up"), secondary: _allowed.count.description) {
					ForEach(_allowed) { _appRow($0) }
				} footer: {
					Text(.localized("Close the app before you back it up or restore it. Saved passwords and logins in the keychain can't be included, so you may need to sign in again."))
				}
			}
			
			if !_blocked.isEmpty {
				NBSection(.localized("Not Available"), secondary: _blocked.count.description) {
					ForEach(_blocked) { app in
						_title(app.name, app.id).foregroundStyle(.secondary)
					}
				} footer: {
					Text(.localized("iOS keeps these apps' data locked. Sign an app with a development certificate to back up everything, or turn on iTunes File Sharing in its signing options to back up its documents."))
				}
			}
		}
		.searchable(text: $_search, placement: .platform())
		.refreshable { await _store.load() }
		.disabled(_store.job != nil)
		.navigationBarBackButtonHidden(_store.job != nil)
		.overlay {
			if let job = _store.job { _progress(job) }
		}
		.animation(NBMotion.isOn ? .smooth : nil, value: _store.job)
		.task { await _store.load() }
	}
	
	@ViewBuilder
	private func _title(_ title: String, _ subtitle: String) -> some View {
		VStack(alignment: .leading, spacing: 2) {
			Text(title).lineLimit(1)
			Text(subtitle)
				.font(.caption)
				.foregroundStyle(.secondary)
				.lineLimit(2)
		}
	}
	
	@ViewBuilder
	private func _appRow(_ app: InstalledApp) -> some View {
		HStack {
			_title(app.name, app.isFull ? .localized("All data") : .localized("Documents only"))
			Spacer()
			Button {
				_backUp(app)
			} label: {
				Text(.localized("Back Up")).bg()
			}
			.buttonStyle(.borderless)
		}
	}
	
	@ViewBuilder
	private func _backupRow(_ backup: AppDataBackup) -> some View {
		HStack {
			_title(backup.info.name, _detail(backup))
			Spacer()
			Menu {
				if let app = _store.apps.first(where: { $0.id == backup.info.id && $0.isAllowed }) {
					Button(.localized("Restore"), systemImage: "arrow.counterclockwise") { _ask(backup, app) }
				}
				Menu {
					ForEach(_store.apps.filter { $0.isAllowed && $0.id != backup.info.id }) { app in
						Button(app.name) { _ask(backup, app) }
					}
				} label: {
					Label(.localized("Restore to Another App"), systemImage: "arrow.triangle.branch")
				}
				Button(.localized("Share"), systemImage: "square.and.arrow.up") {
					UIActivityViewController.show(activityItems: [backup.url])
				}
				Button(.localized("Delete"), systemImage: "trash", role: .destructive) {
					_store.delete(backup)
				}
			} label: {
				Image(systemName: "ellipsis.circle")
					.font(.title3)
					.frame(width: 44, height: 44)
			}
			.accessibilityLabel(Text(.localized("More")))
		}
	}
	
	private func _detail(_ backup: AppDataBackup) -> String {
		let kind: String = backup.info.isFull ? .localized("All data") : .localized("Documents only")
		let date = backup.info.date.formatted(date: .abbreviated, time: .shortened)
		return "\(date) • \(backup.size.formattedByteCount) • \(kind)"
	}
	
	@ViewBuilder
	private func _progress(_ title: String) -> some View {
		VStack(spacing: 12) {
			ProgressView().controlSize(.large)
			Text(title).font(.headline).multilineTextAlignment(.center)
			Text(_store.detail)
				.font(.footnote.monospacedDigit())
				.foregroundStyle(.secondary)
			Text(.localized("Keep Ksign open"))
				.font(.caption)
				.foregroundStyle(.secondary)
		}
		.padding(24)
		.frame(maxWidth: 280)
		.background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
		.transition(.opacity)
	}
	
	// MARK: Actions
	
	private func _backUp(_ app: InstalledApp) {
		Task {
			do {
				let skipped = try await _store.backUp(app)
				UIAlertController.showAlertWithOk(
					title: .localized("Backed Up"),
					message: skipped == 0
						? String.localized("%@ was saved.", arguments: app.name)
						: String.localized("%@ was saved, but %lld items couldn't be read.", arguments: app.name, Int64(skipped))
				)
			} catch {
				_fail(error)
			}
		}
	}
	
	private func _ask(_ backup: AppDataBackup, _ app: InstalledApp) {
		let cancel = UIAlertAction(title: .localized("Cancel"), style: .cancel)
		let restore = UIAlertAction(title: .localized("Replace Data"), style: .destructive) { _ in
			Task {
				do {
					try await _store.restore(backup, to: app)
					UIAlertController.showAlertWithOk(
						title: .localized("Restored"),
						message: .localized("Open %@ to check. If its settings look old, restart your device once.", arguments: app.name)
					)
				} catch {
					_fail(error)
				}
			}
		}
		UIAlertController.showAlert(
			title: .localized("Replace %@'s data?", arguments: app.name),
			message: .localized("Close the app first. Its current data is saved as a backup, then replaced."),
			actions: [cancel, restore]
		)
	}
	
	private func _fail(_ error: Error) {
		UIAlertController.showAlertWithOk(title: .localized("Error"), message: error.localizedDescription)
	}
}
