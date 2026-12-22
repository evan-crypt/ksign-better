//
//  Loopback.swift
//  Ksign
//

import Foundation
import CryptoKit
import IDeviceSwift

/// Local WireGuard server
final class Loopback {
	static let shared = Loopback()
	static let host = "10.7.0.1"
	
	private static let _port: UInt16 = 51820
	private static let _keysKey = "Ksign.loopbackKeys"
	
	private let _queue = DispatchQueue(label: "ksign.loopback", qos: .userInitiated)
	private var _source: DispatchSourceRead?
	private var _again = false
	private var _isBusy = false
	private var _peer: WireGuardPeer?
	private var _buffer = [UInt8](repeating: 0, count: 65535)
	
	// MARK: Keys
	
	private static func _keys() -> (server: WireGuardPeer.Key, phone: WireGuardPeer.Key) {
		let saved = (UserDefaults.standard.stringArray(forKey: _keysKey) ?? [])
			.compactMap { Data(base64Encoded: $0) }
			.compactMap { try? WireGuardPeer.Key(rawRepresentation: $0) }
		if saved.count == 2 { return (saved[0], saved[1]) }
		
		let keys = (server: WireGuardPeer.Key(), phone: WireGuardPeer.Key())
		UserDefaults.standard.set(
			[keys.server, keys.phone].map { $0.rawRepresentation.base64EncodedString() },
			forKey: _keysKey
		)
		return keys
	}
	
	/// File for WireGuard
	func config() throws -> URL {
		let keys = _queue.sync { Self._keys() }
		start()
		let text = """
		[Interface]
		PrivateKey = \(keys.phone.rawRepresentation.base64EncodedString())
		Address = 10.7.0.10/24
		
		[Peer]
		PublicKey = \(keys.server.publicKey.rawRepresentation.base64EncodedString())
		AllowedIPs = 10.7.0.0/24
		Endpoint = 127.0.0.1:\(Self._port)
		
		"""
		let url = FileManager.default.temporaryDirectory.appendingPathComponent("Ksign.conf")
		try Data(text.utf8).write(to: url, options: .atomic)
		return url
	}
	
	// MARK: Server
	
	/// Port held by another app
	var isBusy: Bool { _queue.sync { _isBusy } }
	
	/// Only after setup
	func resume() {
		guard UserDefaults.standard.stringArray(forKey: Self._keysKey) != nil else { return }
		start()
	}
	
	func start() {
		_queue.async {
			guard let source = self._source else { return self._bind() }
			self._source = nil
			self._again = true
			source.cancel()
		}
	}
	
	private func _bind() {
		guard _source == nil else { return }
		
		if _peer == nil {
			let keys = Self._keys()
			_peer = WireGuardPeer(key: keys.server, peer: keys.phone.publicKey)
		}
		
		let link = socket(AF_INET, SOCK_DGRAM, 0)
		guard link >= 0 else { return }
		
		var room: Int32 = 1 << 20
		setsockopt(link, SOL_SOCKET, SO_RCVBUF, &room, socklen_t(MemoryLayout<Int32>.size))
		setsockopt(link, SOL_SOCKET, SO_SNDBUF, &room, socklen_t(MemoryLayout<Int32>.size))
		_ = fcntl(link, F_SETFL, O_NONBLOCK)
		
		var address = Self.address("127.0.0.1", Self._port)
		let bound = withUnsafePointer(to: &address) {
			$0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
				bind(link, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
			}
		}
		_isBusy = bound != 0
		guard bound == 0 else {
			close(link)
			return
		}
		
		let source = DispatchSource.makeReadSource(fileDescriptor: link, queue: _queue)
		source.setEventHandler { [weak self] in self?._read(link) }
		source.setCancelHandler { [weak self] in
			close(link)
			guard let self, self._again else { return }
			self._again = false
			self._bind()
		}
		source.resume()
		_source = source
	}
	
	private func _read(_ link: Int32) {
		while true {
			var from = sockaddr_in()
			var size = socklen_t(MemoryLayout<sockaddr_in>.size)
			let count = withUnsafeMutablePointer(to: &from) {
				$0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
					recvfrom(link, &_buffer, _buffer.count, 0, $0, &size)
				}
			}
			guard count >= 0 else {
				if errno == EINTR { continue }
				if errno != EWOULDBLOCK {
					_source?.cancel()
					_source = nil
				}
				return
			}
			
			for reply in _peer?.handle(Data(_buffer[0..<count])) ?? [] {
				reply.withUnsafeBytes { bytes in
					_ = withUnsafePointer(to: &from) {
						$0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
							sendto(link, bytes.baseAddress, bytes.count, 0, $0, size)
						}
					}
				}
			}
		}
	}
	
	// MARK: Check
	
	static func address(_ host: String, _ port: UInt16) -> sockaddr_in {
		var address = sockaddr_in()
		address.sin_family = sa_family_t(AF_INET)
		address.sin_port = port.bigEndian
		inet_pton(AF_INET, host, &address.sin_addr)
		return address
	}
	
	/// Blocks up to 8s
	static func isUp() -> Bool {
		let link = socket(AF_INET, SOCK_STREAM, 0)
		guard link >= 0 else { return false }
		defer { close(link) }
		_ = fcntl(link, F_SETFL, O_NONBLOCK)
		
		var address = address(host, HeartbeatManager.shared.isRsd ? 49152 : 62078)
		let result = withUnsafePointer(to: &address) {
			$0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
				connect(link, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
			}
		}
		if result == 0 { return true }
		guard errno == EINPROGRESS else { return false }
		
		var wait = pollfd(fd: link, events: Int16(POLLOUT), revents: 0)
		guard poll(&wait, 1, 8000) == 1 else { return false }
		var error: Int32 = 0
		var size = socklen_t(MemoryLayout<Int32>.size)
		getsockopt(link, SOL_SOCKET, SO_ERROR, &error, &size)
		return error == 0
	}
}
