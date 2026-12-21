//
//  TweaksLibrary.swift
//  Ksign
//

import Foundation

enum TweaksLibrary {
	static let defaultsKey = "Ksign.defaultTweaks"
	static let allowed: Set<String> = ["dylib", "deb", "framework", "bundle"]
	
	static var folder: URL { FileManager.default.tweaks }
	
	static func list() -> [URL] {
		let files = (try? FileManager.default.contentsOfDirectory(
			at: folder,
			includingPropertiesForKeys: [.fileSizeKey, .creationDateKey],
			options: [.skipsHiddenFiles]
		)) ?? []
		return files
			.filter { allowed.contains($0.pathExtension.lowercased()) }
			.sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
	}
	
	// MARK: Defaults
	
	static var defaults: Set<String> {
		get { Set(UserDefaults.standard.stringArray(forKey: defaultsKey) ?? []) }
		set { UserDefaults.standard.set(Array(newValue).sorted(), forKey: defaultsKey) }
	}
	
	static func isDefault(_ url: URL) -> Bool {
		defaults.contains(url.lastPathComponent)
	}
	
	static func setDefault(_ url: URL, _ on: Bool) {
		var set = defaults
		if on { set.insert(url.lastPathComponent) } else { set.remove(url.lastPathComponent) }
		defaults = set
	}
	
	/// Adds default tweaks
	static func apply(_ options: Options) -> Options {
		var options = options
		let names = defaults
		guard !names.isEmpty else { return options }
		for url in list() where names.contains(url.lastPathComponent) {
			if !options.injectionFiles.contains(url) {
				options.injectionFiles.append(url)
			}
		}
		return options
	}
	
	// MARK: Files
	
	@discardableResult
	static func add(_ urls: [URL]) -> Int {
		try? FileManager.default.createDirectoryIfNeeded(at: folder)
		var count = 0
		for url in urls where allowed.contains(url.pathExtension.lowercased()) {
			let scoped = url.startAccessingSecurityScopedResource()
			defer { if scoped { url.stopAccessingSecurityScopedResource() } }
			let dest = folder.appendingPathComponent(url.lastPathComponent)
			do {
				if FileManager.default.fileExists(atPath: dest.path) {
					try FileManager.default.removeItem(at: dest)
				}
				try FileManager.default.copyItem(at: url, to: dest)
				count += 1
			} catch {
				print("Tweak import failed: \(error)")
			}
		}
		return count
	}
	
	static func remove(_ url: URL) {
		try? FileManager.default.removeItem(at: url)
		setDefault(url, false)
	}
	
	static func rename(_ url: URL, to name: String) -> URL? {
		let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !clean.isEmpty, !clean.contains("/") else { return nil }
		let ext = url.pathExtension
		let final = clean.lowercased().hasSuffix(".\(ext.lowercased())") ? clean : "\(clean).\(ext)"
		let dest = folder.appendingPathComponent(final)
		guard dest != url, !FileManager.default.fileExists(atPath: dest.path) else { return nil }
		do {
			try FileManager.default.moveItem(at: url, to: dest)
			if isDefault(url) {
				setDefault(url, false)
				setDefault(dest, true)
			}
			return dest
		} catch {
			return nil
		}
	}
	
	// MARK: Info
	
	static func size(_ url: URL) -> Int64 {
		var isDir: ObjCBool = false
		guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }
		if !isDir.boolValue {
			return Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
		}
		var total: Int64 = 0
		let walker = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey])
		while let item = walker?.nextObject() as? URL {
			total += Int64((try? item.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
		}
		return total
	}
	
	static func date(_ url: URL) -> Date? {
		try? url.resourceValues(forKeys: [.creationDateKey]).creationDate
	}
	
	static func icon(_ url: URL) -> String {
		switch url.pathExtension.lowercased() {
		case "deb": return "shippingbox.fill"
		case "framework": return "square.stack.3d.up.fill"
		case "bundle": return "folder.fill"
		default: return "puzzlepiece.extension.fill"
		}
	}
	
	static func kind(_ url: URL) -> String {
		switch url.pathExtension.lowercased() {
		case "deb": return .localized("Debian Package")
		case "framework": return .localized("Framework")
		case "bundle": return .localized("Bundle")
		default: return .localized("Dynamic Library")
		}
	}
}
