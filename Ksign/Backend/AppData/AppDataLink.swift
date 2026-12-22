//
//  AppDataLink.swift
//  Ksign
//

import Foundation
import Network
import IDevice
import IDeviceSwift

struct InstalledApp: Identifiable, Hashable {
	let id: String
	let name: String
	let version: String
	/// Needs get-task-allow
	let isFull: Bool
	/// Needs file sharing
	let isShared: Bool
	
	var isAllowed: Bool { isFull || isShared }
}

enum AppDataError: LocalizedError {
	case noPairing, noTunnel, notAllowed, badBackup
	case device(String)
	case partial(Int)
	
	var errorDescription: String? {
		switch self {
		case .noPairing: return .localized("Import a pairing file first, in Settings > Installation.")
		case .noTunnel: return .localized("Can't reach this device. Turn on LocalDevVPN and connect to Wi-Fi, then try again.")
		case .notAllowed: return .localized("iOS doesn't allow access to this app's data.")
		case .badBackup: return .localized("This isn't a Ksign app data backup.")
		case .device(let text): return text
		case .partial(let count): return .localized("%lld files couldn't be written.", arguments: Int64(count))
		}
	}
}

final class AppDataLink {
	typealias Step = (_ files: Int, _ bytes: Int64) -> Void
	
	private static let _host = "10.7.0.1"
	private static let _chunk = 1024 * 1024
	private static let _skip: Set<String> = ["/Library/Caches", "/Library/SplashBoard"]
	
	private var _provider: OpaquePointer?
	private var _adapter: OpaquePointer?
	private var _handshake: OpaquePointer?
	
	init() throws {
		guard FileManager.default.fileExists(atPath: HeartbeatManager.pairingFile()) else {
			throw AppDataError.noPairing
		}
		let isRsd = HeartbeatManager.shared.isRsd
		guard Self._canReach(isRsd ? 49152 : 62078) else { throw AppDataError.noTunnel }
		if isRsd { try _openTunnel() } else { try _openProvider() }
	}
	
	deinit {
		rsd_handshake_free(_handshake)
		adapter_free(_adapter)
		idevice_provider_free(_provider)
	}
	
	// MARK: Connect
	
	private func _openTunnel() throws {
		var pairing: OpaquePointer?
		try Self._check(rp_pairing_file_read(HeartbeatManager.pairingFile(), &pairing))
		defer { rp_pairing_file_free(pairing) }
		
		var address = Self._address(49152)
		let error = withUnsafePointer(to: &address) {
			$0.withMemoryRebound(to: idevice_sockaddr.self, capacity: 1) {
				tunnel_create_rppairing(
					$0,
					socklen_t(MemoryLayout<sockaddr_in>.size),
					"IdeviceKit",
					pairing,
					nil,
					nil,
					&_adapter,
					&_handshake
				)
			}
		}
		try Self._check(error)
	}
	
	private func _openProvider() throws {
		HeartbeatManager.shared.start()
		var pairing: OpaquePointer?
		try Self._check(idevice_pairing_file_read(HeartbeatManager.pairingFile(), &pairing))
		
		var address = Self._address(UInt16(LOCKDOWN_PORT))
		let error = withUnsafePointer(to: &address) {
			$0.withMemoryRebound(to: idevice_sockaddr.self, capacity: 1) {
				idevice_tcp_provider_new($0, pairing, "Ksign-AppData", &_provider)
			}
		}
		try Self._check(error)
	}
	
	private static func _address(_ port: UInt16) -> sockaddr_in {
		var address = sockaddr_in()
		address.sin_family = sa_family_t(AF_INET)
		address.sin_port = port.bigEndian
		inet_pton(AF_INET, _host, &address.sin_addr)
		return address
	}
	
	private static func _canReach(_ port: UInt16) -> Bool {
		guard let port = NWEndpoint.Port(rawValue: port) else { return false }
		let link = NWConnection(host: NWEndpoint.Host(_host), port: port, using: .tcp)
		let wait = DispatchSemaphore(value: 0)
		link.stateUpdateHandler = { state in
			if case .ready = state { wait.signal() }
		}
		link.start(queue: .global(qos: .userInitiated))
		defer { link.cancel() }
		return wait.wait(timeout: .now() + 5) == .success
	}
	
	private static func _check(_ error: UnsafeMutablePointer<IdeviceFfiError>?) throws {
		guard let error else { return }
		defer { idevice_error_free(error) }
		let text = error.pointee.message.map { String(cString: $0) } ?? "Error \(error.pointee.code)"
		throw AppDataError.device(text)
	}
	
	// MARK: Apps
	
	func apps() throws -> [InstalledApp] {
		var client: OpaquePointer?
		if _adapter != nil {
			try Self._check(installation_proxy_connect_rsd(_adapter, _handshake, &client))
		} else {
			try Self._check(installation_proxy_connect(_provider, &client))
		}
		defer { installation_proxy_client_free(client) }
		
		var raw: UnsafeMutableRawPointer?
		var count = 0
		try Self._check(installation_proxy_get_apps(client, "User", nil, 0, &raw, &count))
		guard let raw else { return [] }
		
		let nodes = raw.assumingMemoryBound(to: UnsafeMutableRawPointer?.self)
		defer { idevice_plist_array_free(nodes, UInt(count)) }
		
		return (0..<count)
			.compactMap { nodes[$0].flatMap(Self._parse) }
			.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
	}
	
	private static func _parse(_ node: UnsafeMutableRawPointer) -> InstalledApp? {
		var xml: UnsafeMutablePointer<CChar>?
		var length: UInt32 = 0
		plist_to_xml(node, &xml, &length)
		guard let xml else { return nil }
		defer { free(xml) }
		
		let data = Data(bytes: xml, count: Int(length))
		guard
			let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
			let id = info["CFBundleIdentifier"] as? String
		else { return nil }
		
		let rights = info["Entitlements"] as? [String: Any]
		return InstalledApp(
			id: id,
			name: info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? id,
			version: info["CFBundleShortVersionString"] as? String ?? "",
			isFull: rights?["get-task-allow"] as? Bool ?? false,
			isShared: info["UIFileSharingEnabled"] as? Bool ?? false
		)
	}
	
	private func _open(_ id: String, full: Bool) throws -> OpaquePointer {
		var client: OpaquePointer?
		if _adapter != nil {
			try Self._check(house_arrest_client_connect_rsd(_adapter, _handshake, &client))
		} else {
			try Self._check(house_arrest_client_connect(_provider, &client))
		}
		
		// Consumes client
		var files: OpaquePointer?
		try Self._check(
			full
			? house_arrest_vend_container(client, id, &files)
			: house_arrest_vend_documents(client, id, &files)
		)
		guard let files else { throw AppDataError.notAllowed }
		return files
	}
	
	private static func _roots(_ full: Bool) -> [String] {
		full ? ["/Documents", "/Library"] : ["/Documents"]
	}
	
	// MARK: Back up
	
	/// Returns skipped count
	func pull(_ id: String, full: Bool, to folder: URL, step: Step) throws -> Int {
		let afc = try _open(id, full: full)
		defer { afc_client_free(afc) }
		
		var files = 0, skipped = 0
		var bytes: Int64 = 0
		
		func walk(_ path: String) throws {
			let local = folder.appendingPathComponent(path, isDirectory: true)
			try FileManager.default.createDirectory(at: local, withIntermediateDirectories: true)
			
			for name in try _list(afc, path) {
				let item = "\(path)/\(name)"
				if Self._skip.contains(item) { continue }
				guard let kind = try? _kind(afc, item) else {
					skipped += 1
					continue
				}
				
				if kind == "S_IFDIR" {
					do { try walk(item) } catch let error as AppDataError {
						skipped += 1
						if case .device = error { continue }
						throw error
					}
				} else if kind == "S_IFREG" {
					do {
						bytes += try _read(afc, item, to: folder.appendingPathComponent(item))
						files += 1
						step(files, bytes)
					} catch let error as AppDataError {
						guard case .device = error else { throw error }
						skipped += 1
					}
				}
			}
		}
		
		for root in Self._roots(full) { try walk(root) }
		// Still connected?
		_ = try _list(afc, "/Documents")
		return skipped
	}
	
	// MARK: Restore
	
	func push(_ folder: URL, to id: String, full: Bool, step: Step) throws {
		let afc = try _open(id, full: full)
		defer { afc_client_free(afc) }
		
		var files = 0, failed = 0
		var bytes: Int64 = 0
		
		func walk(_ path: String) throws {
			let local = folder.appendingPathComponent(path, isDirectory: true)
			let items = try FileManager.default.contentsOfDirectory(
				at: local,
				includingPropertiesForKeys: [.isDirectoryKey]
			)
			for item in items {
				let remote = "\(path)/\(item.lastPathComponent)"
				if try item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true {
					try? Self._check(afc_make_directory(afc, remote))
					try walk(remote)
				} else {
					do {
						bytes += try _write(afc, item, to: remote)
						files += 1
						step(files, bytes)
					} catch {
						failed += 1
					}
				}
			}
		}
		
		for root in Self._roots(full) {
			let local = folder.appendingPathComponent(root)
			guard FileManager.default.fileExists(atPath: local.path) else { continue }
			for name in try _list(afc, root) where !Self._skip.contains("\(root)/\(name)") {
				try? Self._check(afc_remove_path_and_contents(afc, "\(root)/\(name)"))
			}
			try walk(root)
		}
		if failed > 0 { throw AppDataError.partial(failed) }
	}
	
	// MARK: Files
	
	private func _list(_ afc: OpaquePointer, _ path: String) throws -> [String] {
		var names: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
		var count = 0
		try Self._check(afc_list_directory(afc, path, &names, &count))
		guard let names else { return [] }
		defer {
			for index in 0..<count { idevice_string_free(names[index]) }
			idevice_outer_slice_free(names, UInt(count))
		}
		return (0..<count)
			.compactMap { names[$0].map { String(cString: $0) } }
			.filter { $0 != "." && $0 != ".." && !$0.contains("/") }
	}
	
	private func _kind(_ afc: OpaquePointer, _ path: String) throws -> String {
		var info = AfcFileInfo()
		try Self._check(afc_get_file_info(afc, path, &info))
		defer { afc_file_info_free(&info) }
		return info.st_ifmt.map { String(cString: $0) } ?? ""
	}
	
	private func _read(_ afc: OpaquePointer, _ path: String, to local: URL) throws -> Int64 {
		var file: OpaquePointer?
		try Self._check(afc_file_open(afc, path, AfcRdOnly, &file))
		defer { idevice_error_free(afc_file_close(file)) }
		
		FileManager.default.createFile(atPath: local.path, contents: nil)
		let handle = try FileHandle(forWritingTo: local)
		defer { try? handle.close() }
		
		var total: Int64 = 0
		while true {
			var data: UnsafeMutablePointer<UInt8>?
			var count = 0
			try Self._check(afc_file_read(file, &data, UInt(Self._chunk), &count))
			guard let data, count > 0 else { break }
			defer { afc_file_read_data_free(data, count) }
			try handle.write(contentsOf: Data(bytes: data, count: count))
			total += Int64(count)
		}
		return total
	}
	
	private func _write(_ afc: OpaquePointer, _ local: URL, to path: String) throws -> Int64 {
		let handle = try FileHandle(forReadingFrom: local)
		defer { try? handle.close() }
		
		var file: OpaquePointer?
		try Self._check(afc_file_open(afc, path, AfcWrOnly, &file))
		defer { idevice_error_free(afc_file_close(file)) }
		
		var total: Int64 = 0
		while let data = try handle.read(upToCount: Self._chunk), !data.isEmpty {
			try data.withUnsafeBytes { bytes in
				try Self._check(afc_file_write(file, bytes.bindMemory(to: UInt8.self).baseAddress, data.count))
			}
			total += Int64(data.count)
		}
		return total
	}
}
