//
//  IncomingFile.swift
//  Ksign
//

import UIKit
import NimbleExtensions
import ZIPFoundation

/// Files from other apps
enum IncomingFile {
	enum Kind {
		case app(String?)
		case tweak
		case other
	}
	
	@MainActor
	static func open(_ url: URL) {
		let name = url.lastPathComponent
		take(url) { result in
			switch result {
			case .success(.app(let id)):
				let later = UIAlertAction(title: .localized("Later"), style: .cancel)
				let sign = UIAlertAction(title: .localized("Sign & Install"), style: .default) { _ in
					if let id { SignLink.shared.sign(id) }
				}
				UIAlertController.showAlert(
					title: .localized("Added to Library"),
					message: name,
					actions: id == nil ? [later] : [later, sign]
				)
			case .success(.tweak):
				UIAlertController.showAlertWithOk(title: .localized("Added to Tweaks Library"), message: name)
			case .success(.other):
				UIAlertController.showAlertWithOk(
					title: .localized("Saved to Files"),
					message: .localized("%@ isn't an app or a tweak, so it was saved to the Files tab.", arguments: name)
				)
			case .failure(let error):
				UIAlertController.showAlertWithOk(
					title: .localized("Couldn't Open File"),
					message: "\(name)\n\(error.localizedDescription)"
				)
			}
		}
	}
	
	@MainActor
	static func take(_ url: URL, done: @escaping @MainActor (Result<Kind, Error>) -> Void) {
		let scoped = url.startAccessingSecurityScopedResource()
		DispatchQueue.global(qos: .userInitiated).async {
			let result = Result { try _stage(url) }
			if scoped { url.stopAccessingSecurityScopedResource() }
			DispatchQueue.main.async {
				switch result {
				case .success(let file): _route(file, done: done)
				case .failure(let error): done(.failure(error))
				}
			}
		}
	}
	
	private static func _stage(_ url: URL) throws -> URL {
		let files = FileManager.default
		let folder = files.temporaryDirectory.appendingPathComponent("Incoming_\(UUID().uuidString)", isDirectory: true)
		try files.createDirectory(at: folder, withIntermediateDirectories: true)
		
		let ext = url.pathExtension.lowercased()
		var name = url.lastPathComponent
		if ext != "ipa", ext != "tipa", _isApp(url) {
			name = url.deletingPathExtension().lastPathComponent + ".ipa"
		}
		let dest = folder.appendingPathComponent(name)
		
		if url.path.contains("/Documents/Inbox/") || url.path.hasPrefix(files.temporaryDirectory.path) {
			try files.moveItem(at: url, to: dest)
			return dest
		}
		
		var problem: NSError?
		var failure: Error?
		NSFileCoordinator().coordinate(readingItemAt: url, options: .withoutChanges, error: &problem) { source in
			do { try files.copyItem(at: source, to: dest) } catch { failure = error }
		}
		if let error = problem ?? failure { throw error }
		return dest
	}
	
	private static func _isApp(_ url: URL) -> Bool {
		guard let archive = try? Archive(url: url, accessMode: .read) else { return false }
		return archive.contains { $0.path.hasPrefix("Payload/") }
	}
	
	@MainActor
	private static func _route(_ file: URL, done: @escaping @MainActor (Result<Kind, Error>) -> Void) {
		let folder = file.deletingLastPathComponent()
		let ext = file.pathExtension.lowercased()
		
		if ext == "ipa" || ext == "tipa" {
			let manager = DownloadManager.shared
			let download = manager.startArchive(from: file, id: "FeatherManualDownload_\(UUID().uuidString)")
			manager.handlePachageFile(url: file, dl: download) { error in
				try? FileManager.default.removeItem(at: folder)
				DispatchQueue.main.async {
					if let error { done(.failure(error)) } else { done(.success(.app(download.importedId))) }
				}
			}
			return
		}
		
		defer { try? FileManager.default.removeItem(at: folder) }
		
		if TweaksLibrary.allowed.contains(ext), TweaksLibrary.add([file]) == 1 {
			done(.success(.tweak))
			return
		}
		
		do {
			try FileManager.default.moveItem(at: file, to: freeName(file.lastPathComponent, in: .documentsDirectory))
			done(.success(.other))
		} catch {
			done(.failure(error))
		}
	}
	
	/// Never overwrites
	static func freeName(_ name: String, in folder: URL) -> URL {
		let base = (name as NSString).deletingPathExtension
		let ext = (name as NSString).pathExtension
		var url = folder.appendingPathComponent(name)
		var count = 2
		while FileManager.default.fileExists(atPath: url.path) {
			url = folder.appendingPathComponent(ext.isEmpty ? "\(base) \(count)" : "\(base) \(count).\(ext)")
			count += 1
		}
		return url
	}
}
