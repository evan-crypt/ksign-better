//
//  ServerCert.swift
//  Ksign
//

import Foundation
import Security
import NIOSSL
import OSLog

enum ServerCert {
	struct Pair {
		let host: String
		let tls: TLSConfiguration
	}
	
	private struct Source {
		let host: String
		let crt: String
		let key: String
	}
	
	private static let _sources = [
		Source(
			host: "127-0-0-1.local-ip.sh",
			crt: "https://local-ip.sh/server.pem",
			key: "https://local-ip.sh/server.key"
		),
		Source(
			host: "127-0-0-1.local-ip.medicmobile.org",
			crt: "https://local-ip.medicmobile.org/fullchain",
			key: "https://local-ip.medicmobile.org/key"
		),
	]
	
	private static let _lock = NSLock()
	private static var _blocked: Set<String> = []
	
	private static var _saved: URL {
		URL.documentsDirectory.appendingPathComponent("App").appendingPathComponent("Server")
	}
	
	/// Nil means no HTTPS
	static func current() -> Pair? {
		for folder in [_saved, Bundle.main.bundleURL] {
			if let pair = _load(folder), !_isBlocked(pair.host) { return pair }
		}
		return nil
	}
	
	// MARK: Refresh
	
	static func start() {
		Task.detached(priority: .utility) {
			if _load(_saved, days: 14) == nil {
				_ = await refresh()
			}
			checkHost()
		}
	}
	
	static func refresh() async -> Bool {
		for source in _sources {
			if await _fetch(source) {
				checkHost()
				if !_isBlocked(source.host) { return true }
			}
		}
		return false
	}
	
	private static func _fetch(_ source: Source) async -> Bool {
		guard
			let crt = await _get(source.crt),
			let key = await _get(source.key),
			_isTrusted(crt, host: source.host, days: 0)
		else { return false }
		
		let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
		defer { try? FileManager.default.removeItem(at: temp) }
		
		do {
			try _write(crt, key, source.host, to: temp)
			guard _load(temp) != nil else { return false }
			try _write(crt, key, source.host, to: _saved)
			return true
		} catch {
			Logger.misc.error("Saving server certificate failed: \(error)")
			return false
		}
	}
	
	private static func _get(_ link: String) async -> String? {
		guard let url = URL(string: link) else { return nil }
		let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
		guard
			let (data, response) = try? await URLSession.shared.data(for: request),
			(response as? HTTPURLResponse)?.statusCode == 200
		else { return nil }
		return String(data: data, encoding: .utf8)
	}
	
	private static func _write(_ crt: String, _ key: String, _ host: String, to folder: URL) throws {
		try FileManager.default.createDirectoryIfNeeded(at: folder)
		try key.write(to: folder.appendingPathComponent("server.pem"), atomically: true, encoding: .utf8)
		try crt.write(to: folder.appendingPathComponent("server.crt"), atomically: true, encoding: .utf8)
		try host.write(to: folder.appendingPathComponent("commonName.txt"), atomically: true, encoding: .utf8)
	}
	
	// MARK: Checks
	
	private static func _load(_ folder: URL, days: Double = 0) -> Pair? {
		let crt = folder.appendingPathComponent("server.crt")
		let pem = folder.appendingPathComponent("server.pem")
		let name = folder.appendingPathComponent("commonName.txt")
		
		guard
			let text = try? String(contentsOf: crt, encoding: .utf8),
			let host = try? String(contentsOf: name, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
			!host.contains("*"),
			_isTrusted(text, host: host, days: days)
		else { return nil }
		
		do {
			let tls = TLSConfiguration.makeServerConfiguration(
				certificateChain: try NIOSSLCertificate.fromPEMFile(crt.path).map { .certificate($0) },
				privateKey: .privateKey(try NIOSSLPrivateKey(file: pem.path, format: .pem))
			)
			// checks the key too
			_ = try NIOSSLContext(configuration: tls)
			return Pair(host: host, tls: tls)
		} catch {
			return nil
		}
	}
	
	private static func _isTrusted(_ pem: String, host: String, days: Double) -> Bool {
		let certs = pem.components(separatedBy: "-----BEGIN CERTIFICATE-----").dropFirst().compactMap { part -> SecCertificate? in
			guard
				let body = part.components(separatedBy: "-----END CERTIFICATE-----").first,
				let data = Data(base64Encoded: body, options: .ignoreUnknownCharacters)
			else { return nil }
			return SecCertificateCreateWithData(nil, data as CFData)
		}
		guard !certs.isEmpty else { return false }
		
		var trust: SecTrust?
		let policy = SecPolicyCreateSSL(true, host as CFString)
		guard
			SecTrustCreateWithCertificates(certs as CFArray, policy, &trust) == errSecSuccess,
			let trust
		else { return false }
		
		SecTrustSetNetworkFetchAllowed(trust, false)
		SecTrustSetVerifyDate(trust, Date().addingTimeInterval(days * 86400) as CFDate)
		return SecTrustEvaluateWithError(trust, nil)
	}
	
	// MARK: DNS
	
	/// Some DNS blocks this
	static func checkHost() {
		// offline proves nothing
		guard !_resolve("api.palera.in").isEmpty else { return }
		
		for host in _sources.map(\.host) {
			let works = _resolve(host).contains("127.0.0.1")
			_lock.lock()
			if works { _blocked.remove(host) } else { _blocked.insert(host) }
			_lock.unlock()
		}
	}
	
	private static func _isBlocked(_ host: String) -> Bool {
		_lock.lock()
		defer { _lock.unlock() }
		return _blocked.contains(host)
	}
	
	private static func _resolve(_ host: String) -> [String] {
		var hints = addrinfo()
		hints.ai_family = AF_UNSPEC
		hints.ai_socktype = SOCK_STREAM
		var list: UnsafeMutablePointer<addrinfo>?
		guard getaddrinfo(host, nil, &hints, &list) == 0 else { return [] }
		defer { freeaddrinfo(list) }
		
		var found: [String] = []
		var next = list
		while let item = next {
			var name = [CChar](repeating: 0, count: Int(NI_MAXHOST))
			if getnameinfo(item.pointee.ai_addr, item.pointee.ai_addrlen, &name, socklen_t(name.count), nil, 0, NI_NUMERICHOST) == 0 {
				found.append(String(cString: name))
			}
			next = item.pointee.ai_next
		}
		return found
	}
}
