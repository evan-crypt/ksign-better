//
//  Bookmarks.swift
//  Ksign
//

import SwiftUI

struct Bookmark: Codable, Identifiable, Equatable {
	var id: String { url.absoluteString }
	var title: String
	var url: URL
}

final class Bookmarks: ObservableObject {
	static let shared = Bookmarks()
	private static let _key = "Ksign.bookmarks"
	
	@Published private(set) var list: [Bookmark]
	
	private init() {
		let text = UserDefaults.standard.string(forKey: Self._key) ?? ""
		list = (try? JSONDecoder().decode([Bookmark].self, from: Data(text.utf8))) ?? []
	}
	
	func has(_ url: URL?) -> Bool {
		list.contains { $0.url == url }
	}
	
	func toggle(_ url: URL, title: String) {
		if has(url) {
			list.removeAll { $0.url == url }
		} else {
			list.append(Bookmark(title: title.isEmpty ? (url.host ?? url.absoluteString) : title, url: url))
		}
		_save()
	}
	
	func remove(_ offsets: IndexSet) {
		list.remove(atOffsets: offsets)
		_save()
	}
	
	func move(_ from: IndexSet, _ to: Int) {
		list.move(fromOffsets: from, toOffset: to)
		_save()
	}
	
	private func _save() {
		guard let data = try? JSONEncoder().encode(list) else { return }
		UserDefaults.standard.set(String(decoding: data, as: UTF8.self), forKey: Self._key)
	}
}
