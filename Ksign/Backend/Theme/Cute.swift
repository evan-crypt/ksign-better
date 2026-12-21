//
//  Cute.swift
//  Ksign
//

import Foundation
import NimbleExtensions

enum Cute {
	static let key = "Ksign.cuteMode"

	static var isOn: Bool {
		UserDefaults.standard.bool(forKey: key)
	}

	static let faces = ["(｡•̀ᴗ-)✧", "ʕ•ᴥ•ʔ", "(≧◡≦)", "(ﾉ◕ヮ◕)ﾉ*:･ﾟ✧", "(˶ᵔ ᵕ ᵔ˶)", "♡(˃͈ દ ˂͈ ༶ )", ":3", ">w<", "uwu"]
	static let sad = ["(｡•́︿•̀｡)", "(╥﹏╥)", "(っ˘̩╭╮˘̩)っ", ":("]

	static func install() {
		NBLocalizeHook.transform = { text in
			isOn ? style(text) : text
		}
	}

	static func face() -> String { faces.randomElement() ?? ":3" }
	static func sadFace() -> String { sad.randomElement() ?? ":(" }

	static func style(_ text: String) -> String {
		if let exact = _map[text] {
			return exact
		}

		let lower = text.lowercased()
		let words = text.split(separator: " ").count
		guard words >= 3 else { return text }

		if _sadWords.contains(where: { lower.contains($0) }) {
			return text + " (｡•́︿•̀｡)"
		}
		if text.hasSuffix(".") {
			return String(text.dropLast()) + " :3"
		}
		if text.hasSuffix("!") {
			return text + " >w<"
		}
		if text.hasSuffix("?") {
			return text + " owo"
		}
		return text
	}

	private static let _sadWords = ["error", "fail", "unable", "invalid", "cannot", "can't", "couldn't", "whoops", "wrong", "expired", "unsupported"]

	private static let _map: [String: String] = [
		"Success": "Yay!! :3",
		"Error": "Oopsie >_<",
		"Alert": "Hey hey! :3",
		"OK": "Okie :3",
		"Done": "All done :3",
		"Cancel": "Nevermind",
		"Sign": "Sign it :3",
		"Install": "Install :3",
		"Sign & Install": "Sign & Install :3",
		"Start Signing": "Start Signing :3",
		"Signing": "Signing... :3",
		"Downloading": "Downloading... (˶ᵔ ᵕ ᵔ˶)",
		"Fetching...": "Fetching... :3",
		"Packaging": "Wrapping it up... :3",
		"Ready": "Ready!! :3",
		"Installing": "Installing... :3",
		"Completed": "Installed!! >w<",
		"No Apps": "No apps here yet... :3",
		"No Files": "No files yet... :3",
		"No Certificate": "No certificate yet :(",
		"No downloaded IPAs": "No IPAs yet... :3",
		"No Tweaks": "No tweaks yet :3",
		"Get started by importing your first IPA file.": "No apps here yet... add some? :3",
		"Get started by importing your first IPA files.": "No apps here yet... add some? :3",
		"Get started by importing your first file.": "Nothing here yet... import something? :3",
		"Get started by downloading your first IPA file.": "Nothing downloaded yet... go grab one? :3",
		"Get started signing by importing your first certificate.": "Import a certificate and let's get signing! :3",
		"An unknown error occurred": "Oopsie, something broke :(",
		"Bad Password": "Wrong password >_<",
		"Please check the password and try again.": "That password didn't work... try again? (｡•́︿•̀｡)",
		"Restart Required": "Restart needed :3",
		"Unknown": "Unknown ?_?",
		"Expired": "Expired :(",
		"Imported": "Imported!! :3",
		"Signed": "Signed!! :3",
	]
}
