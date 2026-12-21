//
//  String+localized.swift
//  NimbleKit
//
//  Created by samara on 20.03.2025.
//

import Foundation.NSString
import SwiftUI

/// Lets the app restyle text
public enum NBLocalizeHook {
	nonisolated(unsafe) public static var transform: ((String) -> String)?
	
	static func apply(_ text: String) -> String {
		transform?(text) ?? text
	}
}

extension String {
	// from: https://github.com/NSAntoine/Antoine/blob/main/Antoine/Backend/Extensions/Foundation.swift#L43-L55
	// was given permission to use any code from antoine as I like - thank you Serena!~
	
	static public func localized(_ name: String) -> String {
		return NBLocalizeHook.apply(NSLocalizedString(name, comment: ""))
	}
	
	static public func localized(_ name: String, arguments: CVarArg...) -> String {
		return String(format: NBLocalizeHook.apply(NSLocalizedString(name, comment: "")), arguments: arguments)
	}
	/// Localizes the current string using the main bundle.
	///
	/// - Returns: The localized string.
	public func localized() -> String {
		return String.localized(self)
	}
}

extension LocalizedStringKey {
	static public func localized(_ key: String) -> LocalizedStringKey {
		guard NBLocalizeHook.transform != nil, !key.contains("%") else {
			return LocalizedStringKey(key)
		}
		let text = NSLocalizedString(key, comment: "")
		let styled = NBLocalizeHook.apply(text)
		return styled == text ? LocalizedStringKey(key) : LocalizedStringKey(styled)
	}
}
