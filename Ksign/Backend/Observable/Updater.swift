//
//  Updater.swift
//  Ksign
//

import Foundation

struct AppRelease: Decodable, Equatable {
	struct Asset: Decodable, Equatable {
		let name: String
		let url: URL
		
		enum CodingKeys: String, CodingKey {
			case name
			case url = "browser_download_url"
		}
	}
	
	let tag: String
	let name: String?
	let body: String?
	let page: URL
	let assets: [Asset]
	
	enum CodingKeys: String, CodingKey {
		case tag = "tag_name"
		case name, body, assets
		case page = "html_url"
	}
	
	/// v1.6.1-19 is 19
	var build: Int { Int(tag.split(separator: "-").last ?? "") ?? 0 }
	
	var version: String {
		let text = tag.split(separator: "-").first.map(String.init) ?? tag
		return text.hasPrefix("v") ? String(text.dropFirst()) : text
	}
	
	var ipa: URL? { assets.first { $0.name.hasSuffix(".ipa") }?.url }
	
	var changes: [String] {
		(body ?? "")
			.split(whereSeparator: \.isNewline)
			.map { $0.trimmingCharacters(in: .whitespaces) }
			.filter { $0.hasPrefix("- ") }
			.map { $0.dropFirst(2).replacingOccurrences(of: "[skip ci]", with: "").trimmingCharacters(in: .whitespaces) }
	}
}

@MainActor
final class Updater: ObservableObject {
	static let shared = Updater()
	static let autoKey = "Ksign.autoUpdateCheck"
	private static let _dateKey = "Ksign.lastUpdateCheck"
	private static let _api = URL(string: "https://api.github.com/repos/evan-crypt/ksign-better/releases/latest")!
	
	enum State: Equatable {
		case idle, checking, current
		case found(AppRelease)
		case failed(String)
	}
	
	@Published private(set) var state: State = .idle
	
	static var build: Int {
		Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") ?? 0
	}
	
	var release: AppRelease? {
		if case .found(let release) = state { return release }
		return nil
	}
	
	func autoCheck() {
		let defaults = UserDefaults.standard
		guard defaults.object(forKey: Self.autoKey) as? Bool ?? true else { return }
		let last = defaults.object(forKey: Self._dateKey) as? Date ?? .distantPast
		guard release == nil, Date().timeIntervalSince(last) > 6 * 3600 else { return }
		Task { await check(quiet: true) }
	}
	
	func check(quiet: Bool = false) async {
		guard state != .checking else { return }
		state = .checking
		do {
			var request = URLRequest(url: Self._api, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
			request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
			let (data, response) = try await URLSession.shared.data(for: request)
			guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
			let release = try JSONDecoder().decode(AppRelease.self, from: data)
			UserDefaults.standard.set(Date(), forKey: Self._dateKey)
			state = release.build > Self.build ? .found(release) : .current
		} catch {
			state = quiet ? .idle : .failed(error.localizedDescription)
		}
	}
	
	func install(_ release: AppRelease) -> Bool {
		guard let url = release.ipa else { return false }
		_ = DownloadManager.shared.startDownload(
			from: url,
			id: "FeatherManualDownload_\(UUID().uuidString)",
			sign: true
		)
		return true
	}
}
