//
//  SigningHistory.swift
//  Ksign
//

import Foundation

struct SignRecord: Codable, Identifiable, Hashable {
	var id = UUID()
	var name: String
	var identifier: String
	var version: String
	var certificate: String?
	var date: Date
}

final class SigningHistory: ObservableObject {
	static let shared = SigningHistory()
	private static let limit = 1000

	@Published private(set) var records: [SignRecord] = []

	private let _url: URL = {
		let dir = URL.documentsDirectory.appendingPathComponent("App")
		try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
		return dir.appendingPathComponent("history.json")
	}()

	private init() {
		_load()
	}

	static func record(for app: AppInfoPresentable, certificate: CertificatePair?) -> SignRecord {
		var certName: String?
		if let certificate {
			certName = certificate.nickname ?? Storage.shared.getProvisionFileDecoded(for: certificate)?.Name
		}
		return SignRecord(
			name: app.name ?? .localized("Unknown"),
			identifier: app.identifier ?? "",
			version: app.version ?? "",
			certificate: certName,
			date: Date()
		)
	}

	func add(_ record: SignRecord) {
		records.insert(record, at: 0)
		if records.count > Self.limit {
			records.removeLast(records.count - Self.limit)
		}
		_save()
	}

	func merge(_ incoming: [SignRecord]) {
		let known = Set(records.map(\.id))
		records = (records + incoming.filter { !known.contains($0.id) })
			.sorted { $0.date > $1.date }
		if records.count > Self.limit {
			records.removeLast(records.count - Self.limit)
		}
		_save()
	}
	
	func remove(_ ids: Set<UUID>) {
		records.removeAll { ids.contains($0.id) }
		_save()
	}

	func clear() {
		records.removeAll()
		_save()
	}

	private func _load() {
		guard
			let data = try? Data(contentsOf: _url),
			let decoded = try? JSONDecoder().decode([SignRecord].self, from: data)
		else { return }
		records = decoded
	}

	private func _save() {
		guard let data = try? JSONEncoder().encode(records) else { return }
		try? data.write(to: _url, options: .atomic)
	}
}
