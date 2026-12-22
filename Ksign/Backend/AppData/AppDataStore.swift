//
//  AppDataStore.swift
//  Ksign
//

import Foundation
import UIKit
import ZIPFoundation

struct AppDataBackup: Identifiable {
	struct Info: Codable {
		let format: String
		let id: String
		let name: String
		let version: String
		let isFull: Bool
		let date: Date
		let skipped: Int
	}
	
	var id: URL { url }
	let url: URL
	let info: Info
	let size: Int64
}

@MainActor
final class AppDataStore: ObservableObject {
	@Published private(set) var apps: [InstalledApp] = []
	@Published private(set) var backups: [AppDataBackup] = []
	@Published private(set) var isLoading = false
	@Published private(set) var problem: String?
	@Published private(set) var job: String?
	@Published private(set) var detail = ""
	
	nonisolated static let folder = URL.documentsDirectory.appendingPathComponent("App/AppData", isDirectory: true)
	private nonisolated static let _format = "ksign-appdata"
	
	func load() async {
		guard !isLoading else { return }
		isLoading = true
		defer { isLoading = false }
		
		backups = await Task.detached { Self._scan() }.value
		do {
			apps = try await Task.detached(priority: .userInitiated) {
				let own = Bundle.main.bundleIdentifier
				return try AppDataLink().apps().filter { $0.id != own }
			}.value
			problem = nil
		} catch {
			problem = error.localizedDescription
		}
	}
	
	func backUp(_ app: InstalledApp) async throws -> Int {
		try await _run(.localized("Backing up %@", arguments: app.name)) { step in
			try Self._save(app, step: step)
		}
	}
	
	func restore(_ backup: AppDataBackup, to app: InstalledApp) async throws {
		let isFull = backup.info.isFull && app.isFull
		_ = try await _run(.localized("Saving a safety backup of %@", arguments: app.name)) { step in
			try Self._save(app, step: step)
		}
		_ = try await _run(.localized("Restoring %@", arguments: app.name)) { step in
			let temp = try Self._temp()
			defer { try? FileManager.default.removeItem(at: temp) }
			try FileManager.default.unzipItem(at: backup.url, to: temp)
			let data = temp.appendingPathComponent("Data", isDirectory: true)
			guard FileManager.default.fileExists(atPath: data.path) else { throw AppDataError.badBackup }
			try AppDataLink().push(data, to: app.id, full: isFull, step: step)
			return 0
		}
	}
	
	func delete(_ backup: AppDataBackup) {
		try? FileManager.default.removeItem(at: backup.url)
		backups.removeAll { $0.id == backup.id }
	}
	
	// MARK: Work
	
	private func _run(_ title: String, _ work: @escaping (@escaping AppDataLink.Step) throws -> Int) async throws -> Int {
		job = title
		detail = ""
		UIApplication.shared.isIdleTimerDisabled = true
		defer {
			job = nil
			UIApplication.shared.isIdleTimerDisabled = false
		}
		
		let result = try await Task.detached(priority: .userInitiated) { [weak self] in
			var last = Date.distantPast
			return try work { files, bytes in
				guard Date().timeIntervalSince(last) > 0.2 else { return }
				last = Date()
				let text = String.localized("%lld files", arguments: Int64(files)) + " • " + bytes.formattedByteCount
				DispatchQueue.main.async { self?.detail = text }
			}
		}.value
		
		backups = await Task.detached { Self._scan() }.value
		return result
	}
	
	private nonisolated static func _temp() throws -> URL {
		let url = FileManager.default.temporaryDirectory.appendingPathComponent("AppData_\(UUID().uuidString)", isDirectory: true)
		try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
		return url
	}
	
	private nonisolated static func _save(_ app: InstalledApp, step: @escaping AppDataLink.Step) throws -> Int {
		guard app.isAllowed else { throw AppDataError.notAllowed }
		let temp = try _temp()
		defer { try? FileManager.default.removeItem(at: temp) }
		
		let data = temp.appendingPathComponent("Data", isDirectory: true)
		try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
		let skipped = try AppDataLink().pull(app.id, full: app.isFull, to: data, step: step)
		
		let date = Date()
		let info = AppDataBackup.Info(
			format: _format,
			id: app.id,
			name: app.name,
			version: app.version,
			isFull: app.isFull,
			date: date,
			skipped: skipped
		)
		try JSONEncoder().encode(info).write(to: temp.appendingPathComponent("backup.json"))
		
		try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
		let stamp = DateFormatter()
		stamp.locale = Locale(identifier: "en_US_POSIX")
		stamp.dateFormat = "yyyy-MM-dd HH.mm.ss"
		let name = app.name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
		let dest = IncomingFile.freeName("\(name) \(stamp.string(from: date)).zip", in: folder)
		do {
			try FileManager.default.zipItem(at: temp, to: dest, shouldKeepParent: false, compressionMethod: .deflate)
		} catch {
			try? FileManager.default.removeItem(at: dest)
			throw error
		}
		return skipped
	}
	
	private nonisolated static func _scan() -> [AppDataBackup] {
		let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.fileSizeKey])) ?? []
		return files.compactMap { url in
			guard
				url.pathExtension.lowercased() == "zip",
				let archive = try? Archive(url: url, accessMode: .read),
				let entry = archive["backup.json"]
			else { return nil }
			var data = Data()
			_ = try? archive.extract(entry) { data.append($0) }
			guard
				let info = try? JSONDecoder().decode(AppDataBackup.Info.self, from: data),
				info.format == _format
			else { return nil }
			let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
			return AppDataBackup(url: url, info: info, size: Int64(size))
		}
		.sorted { $0.info.date > $1.info.date }
	}
}
