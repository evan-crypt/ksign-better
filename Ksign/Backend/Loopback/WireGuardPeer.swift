//
//  WireGuardPeer.swift
//  Ksign
//

import Foundation
import CryptoKit

/// Echoes packets back
final class WireGuardPeer {
	typealias Key = Curve25519.KeyAgreement.PrivateKey
	typealias PublicKey = Curve25519.KeyAgreement.PublicKey
	
	private struct Session {
		let id: UInt32
		let peerId: UInt32
		let send: SymmetricKey
		let receive: SymmetricKey
		var counter: UInt64 = 0
	}
	
	private struct Hello {
		let id: UInt32
		let key: Key
		let chain: Data
		let hash: Data
		let date: Date
	}
	
	private enum Failure: Error { case bad }
	
	private static let _chain = Blake2s.hash(Data("Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s".utf8))
	private static let _hash = Blake2s.hash(_chain + Data("WireGuard v1 zx2c4 Jason@zx2c4.com".utf8))
	
	private let _key: Key
	private let _peer: PublicKey
	private var _sessions: [Session] = []
	private var _hello: Hello?
	private var _lastStamp = Data()
	
	init(key: Key, peer: PublicKey) {
		_key = key
		_peer = peer
	}
	
	/// Returns the replies
	func handle(_ packet: Data) -> [Data] {
		let packet = Data(packet)
		guard packet.count >= 32 else { return [] }
		
		switch packet[0] {
		case 1 where packet.count == 148: return (try? _answer(packet)).map { [$0] } ?? []
		case 2 where packet.count == 92: return (try? _finish(packet)).map { [$0] } ?? []
		case 4: return _echo(packet)
		default: return []
		}
	}
	
	// MARK: Packets
	
	private func _echo(_ packet: Data) -> [Data] {
		let id = Self._int(packet[4..<8])
		guard let index = _sessions.firstIndex(where: { $0.id == id }) else {
			// Lost the session
			return (try? _greet()).flatMap { $0 }.map { [$0] } ?? []
		}
		guard
			var plain = try? Self._open(
				packet[16...],
				_sessions[index].receive,
				counter: UInt64(Self._int(packet[8..<12])) | UInt64(Self._int(packet[12..<16])) << 32
			),
			plain.count >= 20,
			plain[0] >> 4 == 4
		else { return [] }
		
		// Swap the addresses
		let source = Data(plain[12..<16])
		plain.replaceSubrange(12..<16, with: Data(plain[16..<20]))
		plain.replaceSubrange(16..<20, with: source)
		
		return (try? _wrap(plain, index)).map { [$0] } ?? []
	}
	
	private func _wrap(_ plain: Data, _ index: Int) throws -> Data {
		let session = _sessions[index]
		_sessions[index].counter += 1
		return try Data([4, 0, 0, 0])
			+ Self._bytes(session.peerId)
			+ Self._bytes(UInt32(truncatingIfNeeded: session.counter))
			+ Self._bytes(UInt32(truncatingIfNeeded: session.counter >> 32))
			+ Self._seal(plain, session.send, counter: session.counter)
	}
	
	// MARK: Handshake
	
	private func _answer(_ packet: Data) throws -> Data {
		guard _mac(packet[..<116], for: _key.publicKey) == packet[116..<132] else { throw Failure.bad }
		
		let theirs = Data(packet[8..<40])
		var hash = Blake2s.hash(Self._hash + _key.publicKey.rawRepresentation)
		hash = Blake2s.hash(hash + theirs)
		var chain = Self._derive(Self._chain, theirs, 1)[0]
		
		var keys = Self._derive(chain, try Self._share(_key, PublicKey(rawRepresentation: theirs)), 2)
		chain = keys[0]
		let sealed = Data(packet[40..<88])
		guard try Self._open(sealed, SymmetricKey(data: keys[1]), hash: hash) == _peer.rawRepresentation else {
			throw Failure.bad
		}
		hash = Blake2s.hash(hash + sealed)
		
		keys = Self._derive(chain, try Self._share(_key, _peer), 2)
		chain = keys[0]
		let sealedStamp = Data(packet[88..<116])
		let stamp = try Self._open(sealedStamp, SymmetricKey(data: keys[1]), hash: hash)
		guard _lastStamp.lexicographicallyPrecedes(stamp) else { throw Failure.bad }
		_lastStamp = stamp
		hash = Blake2s.hash(hash + sealedStamp)
		
		let mine = Key()
		let point = mine.publicKey.rawRepresentation
		hash = Blake2s.hash(hash + point)
		chain = Self._derive(chain, point, 1)[0]
		chain = Self._derive(chain, try Self._share(mine, PublicKey(rawRepresentation: theirs)), 1)[0]
		chain = Self._derive(chain, try Self._share(mine, _peer), 1)[0]
		
		keys = Self._derive(chain, Data(count: 32), 3)
		hash = Blake2s.hash(hash + keys[1])
		let proof = try Self._seal(Data(), SymmetricKey(data: keys[2]), hash: hash)
		
		let id = UInt32.random(in: .min ... .max)
		let ends = Self._derive(keys[0], Data(), 2)
		_add(Session(
			id: id,
			peerId: Self._int(packet[4..<8]),
			send: SymmetricKey(data: ends[1]),
			receive: SymmetricKey(data: ends[0])
		))
		return _sign(Data([2, 0, 0, 0]) + Self._bytes(id) + packet[4..<8] + point + proof)
	}
	
	/// Starts a handshake
	private func _greet() throws -> Data? {
		if let hello = _hello, Date().timeIntervalSince(hello.date) < 1 { return nil }
		
		let mine = Key()
		let point = mine.publicKey.rawRepresentation
		var hash = Blake2s.hash(Self._hash + _peer.rawRepresentation)
		hash = Blake2s.hash(hash + point)
		var chain = Self._derive(Self._chain, point, 1)[0]
		
		var keys = Self._derive(chain, try Self._share(mine, _peer), 2)
		chain = keys[0]
		let sealed = try Self._seal(_key.publicKey.rawRepresentation, SymmetricKey(data: keys[1]), hash: hash)
		hash = Blake2s.hash(hash + sealed)
		
		keys = Self._derive(chain, try Self._share(_key, _peer), 2)
		chain = keys[0]
		let stamp = try Self._seal(Self._stamp(), SymmetricKey(data: keys[1]), hash: hash)
		hash = Blake2s.hash(hash + stamp)
		
		let id = UInt32.random(in: .min ... .max)
		_hello = Hello(id: id, key: mine, chain: chain, hash: hash, date: Date())
		return _sign(Data([1, 0, 0, 0]) + Self._bytes(id) + point + sealed + stamp)
	}
	
	private func _finish(_ packet: Data) throws -> Data {
		guard
			let hello = _hello,
			Self._int(packet[8..<12]) == hello.id,
			_mac(packet[..<60], for: _key.publicKey) == packet[60..<76]
		else { throw Failure.bad }
		
		let theirs = Data(packet[12..<44])
		let point = try PublicKey(rawRepresentation: theirs)
		var hash = Blake2s.hash(hello.hash + theirs)
		var chain = Self._derive(hello.chain, theirs, 1)[0]
		chain = Self._derive(chain, try Self._share(hello.key, point), 1)[0]
		chain = Self._derive(chain, try Self._share(_key, point), 1)[0]
		
		let keys = Self._derive(chain, Data(count: 32), 3)
		hash = Blake2s.hash(hash + keys[1])
		_ = try Self._open(packet[44..<60], SymmetricKey(data: keys[2]), hash: hash)
		
		_hello = nil
		let ends = Self._derive(keys[0], Data(), 2)
		_add(Session(
			id: hello.id,
			peerId: Self._int(packet[4..<8]),
			send: SymmetricKey(data: ends[0]),
			receive: SymmetricKey(data: ends[1])
		))
		// Confirms the key
		return try _wrap(Data(), _sessions.count - 1)
	}
	
	private func _add(_ session: Session) {
		_sessions = _sessions.suffix(3) + [session]
	}
	
	// MARK: Crypto
	
	private func _sign(_ packet: Data) -> Data {
		packet + _mac(packet, for: _peer) + Data(count: 16)
	}
	
	private func _mac(_ packet: Data, for key: PublicKey) -> Data {
		Blake2s.hash(packet, key: Blake2s.hash(Data("mac1----".utf8) + key.rawRepresentation), size: 16)
	}
	
	private static func _derive(_ key: Data, _ input: Data, _ count: Int) -> [Data] {
		let secret = Blake2s.hmac(input, key: key)
		var last = Data()
		return (1...count).map {
			last = Blake2s.hmac(last + [UInt8($0)], key: secret)
			return last
		}
	}
	
	private static func _share(_ key: Key, _ other: PublicKey) throws -> Data {
		try key.sharedSecretFromKeyAgreement(with: other).withUnsafeBytes { Data($0) }
	}
	
	private static func _nonce(_ counter: UInt64) throws -> ChaChaPoly.Nonce {
		try ChaChaPoly.Nonce(
			data: Data(count: 4)
				+ _bytes(UInt32(truncatingIfNeeded: counter))
				+ _bytes(UInt32(truncatingIfNeeded: counter >> 32))
		)
	}
	
	private static func _seal(_ plain: Data, _ key: SymmetricKey, counter: UInt64 = 0, hash: Data = Data()) throws -> Data {
		let box = try ChaChaPoly.seal(plain, using: key, nonce: _nonce(counter), authenticating: hash)
		return box.ciphertext + box.tag
	}
	
	private static func _open(_ sealed: Data, _ key: SymmetricKey, counter: UInt64 = 0, hash: Data = Data()) throws -> Data {
		let box = try ChaChaPoly.SealedBox(
			nonce: _nonce(counter),
			ciphertext: sealed.dropLast(16),
			tag: sealed.suffix(16)
		)
		return Data(try ChaChaPoly.open(box, using: key, authenticating: hash))
	}
	
	private static func _stamp() -> Data {
		let now = Date().timeIntervalSince1970
		let seconds = UInt64(now) + 0x400000000000000a
		let nanos = UInt32((now - now.rounded(.down)) * 1_000_000_000)
		return withUnsafeBytes(of: seconds.bigEndian) { Data($0) }
			+ withUnsafeBytes(of: nanos.bigEndian) { Data($0) }
	}
	
	private static func _int(_ data: Data) -> UInt32 {
		data.reversed().reduce(0) { $0 << 8 | UInt32($1) }
	}
	
	private static func _bytes(_ value: UInt32) -> Data {
		withUnsafeBytes(of: value.littleEndian) { Data($0) }
	}
}
