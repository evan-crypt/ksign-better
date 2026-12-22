//
//  WiFiServer.swift
//  Ksign
//

import Foundation
import Combine
import UIKit
import Vapor

@MainActor
final class WiFiServer: ObservableObject {
	enum Stage: Equatable {
		case receiving
		case adding
		case done(String)
		case failed(String)
	}
	
	struct Item: Identifiable {
		let id: UUID
		let name: String
		var stage: Stage
	}
	
	@Published private(set) var address: String?
	@Published private(set) var problem: String?
	@Published private(set) var code = ""
	@Published private(set) var items: [Item] = []
	
	private var _app: Application?
	private let _gate = Gate()
	
	func start() {
		guard _app == nil else { return }
		problem = nil
		guard let host = ServerInstaller.getLocalAddress(on: ["en0"]) ?? ServerInstaller.getLocalAddress(on: ["bridge100"]) else {
			problem = .localized("Connect to Wi-Fi first, then try again.")
			return
		}
		
		code = _gate.renew()
		for port in [8080, 8090, 8899, Int.random(in: 20000...40000)] {
			guard let app = try? ServerInstaller.setupApp(port: port, cert: nil) else { continue }
			_addRoutes(app)
			do {
				try app.server.start()
				_app = app
				address = "http://\(host):\(port)"
				UIApplication.shared.isIdleTimerDisabled = true
				return
			} catch {
				app.shutdown()
			}
		}
		problem = .localized("The transfer server couldn't start.")
	}
	
	func stop() {
		guard let app = _app else { return }
		_app = nil
		address = nil
		UIApplication.shared.isIdleTimerDisabled = false
		app.server.shutdown()
		app.shutdown()
	}
	
	// MARK: Routes
	
	private func _addRoutes(_ app: Application) {
		app.get { _ -> Response in
			let headers: HTTPHeaders = [
				"Content-Type": "text/html; charset=utf-8",
				"Cache-Control": "no-store",
				"X-Frame-Options": "DENY",
			]
			return Response(status: .ok, headers: headers, body: .init(string: WiFiPage.html))
		}
		
		app.post("check") { [weak self] req -> HTTPStatus in
			self?._check(req) == true ? .ok : .forbidden
		}
		
		app.on(.PUT, "upload", body: .stream) { [weak self] req -> EventLoopFuture<HTTPStatus> in
			let promise = req.eventLoop.makePromise(of: HTTPStatus.self)
			let loop = req.eventLoop
			
			guard
				let self,
				self._check(req),
				let name = Self.cleanName(req.query[String.self, at: "name"]),
				let target = try? Self.makeFile(name)
			else {
				req.body.drain { part in
					switch part {
					case .buffer: break
					case .error(let error): promise.fail(error)
					case .end: promise.succeed(.forbidden)
					}
					return loop.makeSucceededFuture(())
				}
				return promise.futureResult
			}
			
			let id = UUID()
			self._set(id, name, .receiving)
			
			req.body.drain { part in
				switch part {
				case .buffer(let buffer):
					do {
						try target.handle.write(contentsOf: Data(buffer.readableBytesView))
					} catch {
						self._drop(id, name, target, error)
						promise.fail(error)
						return loop.makeFailedFuture(error)
					}
				case .error(let error):
					self._drop(id, name, target, error)
					promise.fail(error)
				case .end:
					try? target.handle.close()
					self._import(id, name, target.url)
					promise.succeed(.ok)
				}
				return loop.makeSucceededFuture(())
			}
			return promise.futureResult
		}
	}
	
	private nonisolated func _check(_ req: Request) -> Bool {
		if _gate.isOpen(req.headers.first(name: "X-Code")) { return true }
		if let fresh = _gate.miss() {
			DispatchQueue.main.async { self.code = fresh }
		}
		return false
	}
	
	// MARK: Files
	
	nonisolated static func cleanName(_ name: String?) -> String? {
		guard let name else { return nil }
		let last = (name.replacingOccurrences(of: "\\", with: "/") as NSString).lastPathComponent
		let clean = last
			.components(separatedBy: .controlCharacters).joined()
			.trimmingCharacters(in: CharacterSet(charactersIn: ". /"))
		guard !clean.isEmpty, clean.utf8.count <= 200 else { return nil }
		return clean
	}
	
	nonisolated static func makeFile(_ name: String) throws -> (url: URL, handle: FileHandle) {
		let folder = FileManager.default.temporaryDirectory.appendingPathComponent("WiFi_\(UUID().uuidString)", isDirectory: true)
		try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
		let url = folder.appendingPathComponent(name)
		FileManager.default.createFile(atPath: url.path, contents: nil)
		return (url, try FileHandle(forWritingTo: url))
	}
	
	private nonisolated func _drop(_ id: UUID, _ name: String, _ target: (url: URL, handle: FileHandle), _ error: Error) {
		try? target.handle.close()
		try? FileManager.default.removeItem(at: target.url.deletingLastPathComponent())
		_set(id, name, .failed(error.localizedDescription))
	}
	
	private nonisolated func _import(_ id: UUID, _ name: String, _ url: URL) {
		_set(id, name, .adding)
		DispatchQueue.main.async {
			IncomingFile.take(url) { result in
				try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
				switch result {
				case .success(.app): self._set(id, name, .done(.localized("In your Library")))
				case .success(.tweak): self._set(id, name, .done(.localized("In your Tweaks Library")))
				case .success(.other): self._set(id, name, .done(.localized("In the Files tab")))
				case .failure(let error): self._set(id, name, .failed(error.localizedDescription))
				}
			}
		}
	}
	
	private nonisolated func _set(_ id: UUID, _ name: String, _ stage: Stage) {
		DispatchQueue.main.async {
			if let index = self.items.firstIndex(where: { $0.id == id }) {
				self.items[index].stage = stage
			} else {
				self.items.insert(Item(id: id, name: name, stage: stage), at: 0)
			}
		}
	}
}

/// New code after 10 misses
private final class Gate: @unchecked Sendable {
	private let _lock = NSLock()
	private var _code = ""
	private var _misses = 0
	
	func renew() -> String {
		_lock.lock()
		defer { _lock.unlock() }
		_misses = 0
		_code = String(format: "%06d", Int.random(in: 0...999_999))
		return _code
	}
	
	func isOpen(_ code: String?) -> Bool {
		_lock.lock()
		defer { _lock.unlock() }
		return !_code.isEmpty && code == _code
	}
	
	func miss() -> String? {
		_lock.lock()
		_misses += 1
		let isFull = _misses >= 10
		_lock.unlock()
		return isFull ? renew() : nil
	}
}
