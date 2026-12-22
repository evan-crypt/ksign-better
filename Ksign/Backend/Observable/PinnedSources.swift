//
//  PinnedSources.swift
//  Ksign
//

import Foundation

final class PinnedSources: ObservableObject {
	static let shared = PinnedSources()
	private static let _key = "Ksign.pinnedSources"
	
	@Published private(set) var ids: Set<String>
	
	private init() {
		ids = Set(UserDefaults.standard.stringArray(forKey: Self._key) ?? [])
	}
	
	func has(_ source: AltSource) -> Bool {
		ids.contains(source.identifier ?? "")
	}
	
	func toggle(_ source: AltSource) {
		guard let id = source.identifier else { return }
		if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
		_save()
	}
	
	func remove(_ source: AltSource) {
		guard let id = source.identifier, ids.remove(id) != nil else { return }
		_save()
	}
	
	/// Pinned go first
	func sort(_ sources: [AltSource]) -> [AltSource] {
		sources.filter { has($0) } + sources.filter { !has($0) }
	}
	
	private func _save() {
		UserDefaults.standard.set(ids.sorted(), forKey: Self._key)
	}
}
