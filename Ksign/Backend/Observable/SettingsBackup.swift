//
//  SettingsBackup.swift
//  Ksign
//

import Foundation
import NimbleViews
import NimbleJSON
import AltSourceKit

enum SettingsBackup {
	private static let _prefixes = ["Feather.", "feather.", "Ksign."]
	private static let _skip: Set<String> = [
		"feather.selectedCert",
		"feather.didImportDefaultCertificates",
		NBTheme.stripesKey,
		NBTheme.textKey,
	]

	enum BackupError: LocalizedError {
		case invalid

		var errorDescription: String? {
			.localized("This file isn't a Ksign settings backup.")
		}
	}

	/// Writes backup to temp
	static func export() throws -> URL {
		var settings: [String: Any] = [:]
		for (key, value) in UserDefaults.standard.dictionaryRepresentation()
		where _prefixes.contains(where: { key.hasPrefix($0) }) && !_skip.contains(key) {
			if JSONSerialization.isValidJSONObject(["v": value]) {
				settings[key] = value
			}
		}

		let sources = Storage.shared.getSources()
			.filter { !$0.isBuiltIn }
			.compactMap { $0.sourceURL?.absoluteString }

		let root: [String: Any] = [
			"format": "ksign-settings",
			"version": 1,
			"settings": settings,
			"sources": sources,
			"history": (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(SigningHistory.shared.records))) ?? []
		]

		let data = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
		let name = "Ksign-Settings-\(Date().formatted(.iso8601.year().month().day())).json"
		let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
		try data.write(to: url, options: .atomic)
		return url
	}

	/// Returns new source URLs
	static func restore(from url: URL) throws -> [URL] {
		let scoped = url.startAccessingSecurityScopedResource()
		defer { if scoped { url.stopAccessingSecurityScopedResource() } }

		let data = try Data(contentsOf: url)
		guard
			let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
			root["format"] as? String == "ksign-settings"
		else {
			throw BackupError.invalid
		}

		if let settings = root["settings"] as? [String: Any] {
			for (key, value) in settings
			where _prefixes.contains(where: { key.hasPrefix($0) }) && !_skip.contains(key) {
				UserDefaults.standard.set(value, forKey: key)
			}
		}

		if
			let history = root["history"],
			let historyData = try? JSONSerialization.data(withJSONObject: history),
			let records = try? JSONDecoder().decode([SignRecord].self, from: historyData)
		{
			SigningHistory.shared.merge(records)
		}

		let existing = Set(Storage.shared.getSources().compactMap { $0.sourceURL?.absoluteString })
		let sources = (root["sources"] as? [String] ?? [])
			.filter { !existing.contains($0) }
			.compactMap { URL(string: $0) }

		ThemeManager.shared.reload()
		return sources
	}
	
	/// Adds sources quietly
	static func addSources(_ urls: [URL], completion: @escaping (Int) -> Void) {
		guard !urls.isEmpty else { return completion(0) }
		
		let group = DispatchGroup()
		var added = 0
		
		for url in urls {
			group.enter()
			NBFetchService().fetch(from: url) { (result: Result<ASRepository, Error>) in
				DispatchQueue.main.async {
					if case .success(let repo) = result {
						let id = repo.id ?? url.absoluteString
						if !Storage.shared.sourceExists(id) {
							Storage.shared.addSource(url, repository: repo, id: id) { error in
								if error == nil { added += 1 }
							}
						}
					}
					group.leave()
				}
			}
		}
		
		group.notify(queue: .main) {
			completion(added)
		}
	}
}
