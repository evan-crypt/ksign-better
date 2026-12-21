//
//  FilePickerFix.swift
//  Ksign
//

import Foundation
import ZsignSwift

/// AGPL-3.0 tweak
enum FilePickerFix {
	static let key = "Ksign.filePickerFix"
	static let sourceURL = "https://github.com/VoidyWay/FilePickerFixer"
	private static let _name = "FilePickerFixer.dylib"
	
	static var isOn: Bool {
		UserDefaults.standard.object(forKey: key) as? Bool ?? true
	}
	
	/// Avoids linking
	static var bundled: URL? {
		Bundle.main.url(forResource: "FilePickerFixer", withExtension: "fpf")
	}
	
	static var isAvailable: Bool { bundled != nil }
	
	static func inject(into app: URL) throws {
		guard isOn, let source = bundled, let exe = Bundle(url: app)?.executableURL else { return }
		
		let frameworks = app.appendingPathComponent("Frameworks")
		try FileManager.default.createDirectoryIfNeeded(at: frameworks)
		
		let destination = frameworks.appendingPathComponent(_name)
		if !FileManager.default.fileExists(atPath: destination.path) {
			try FileManager.default.copyItem(at: source, to: destination)
		}
		
		_ = Zsign.injectDyLib(
			appExecutable: exe.path,
			with: "@executable_path/Frameworks/\(_name)"
		)
	}
}
