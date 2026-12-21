//
//  CatSprites.swift
//  Ksign
//

import UIKit

enum CatCoat: Int, CaseIterable, Identifiable {
	case orange
	case white
	case black
	case gray
	case theme
	
	var id: Int { rawValue }
	
	var name: String {
		switch self {
		case .orange: return .localized("Orange")
		case .white: return .localized("White")
		case .black: return .localized("Black")
		case .gray: return .localized("Gray")
		case .theme: return .localized("Theme Color")
		}
	}
	
	var palette: [Character: UIColor] {
		let pink = UIColor(themeHex: "F59AB8") ?? .systemPink
		switch self {
		case .orange:
			return ["k": UIColor(themeHex: "2A1E24")!, "w": UIColor(themeHex: "F5A046")!, "p": pink, "e": UIColor(themeHex: "1E1A1C")!]
		case .white:
			return ["k": UIColor(themeHex: "3A3036")!, "w": UIColor(themeHex: "F6F2EF")!, "p": pink, "e": UIColor(themeHex: "4A90E2")!]
		case .black:
			return ["k": UIColor(themeHex: "0E0D10")!, "w": UIColor(themeHex: "2E2C34")!, "p": pink, "e": UIColor(themeHex: "F2D04B")!]
		case .gray:
			return ["k": UIColor(themeHex: "2A2A30")!, "w": UIColor(themeHex: "A3A3AE")!, "p": pink, "e": UIColor(themeHex: "6BBF59")!]
		case .theme:
			let body = ThemeManager.shared.tintUIColor ?? AccentColorManager.shared.currentUIColor
			return ["k": UIColor(themeHex: "241C22")!, "w": body, "p": pink, "e": UIColor(themeHex: "1E1A1C")!]
		}
	}
}

enum CatSprites {
	/// One 16x16 frame
	static func image(_ name: String, coat: CatCoat) -> UIImage? {
		guard let rows = frames[name] else { return nil }
		let palette = coat.palette
		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		return UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16), format: format).image { ctx in
			for (y, row) in rows.enumerated() {
				for (x, char) in row.enumerated() {
					guard let color = palette[char] else { continue }
					color.setFill()
					ctx.fill(CGRect(x: x, y: y, width: 1, height: 1))
				}
			}
		}
	}
	
	static let frames: [String: [String]] = [
		"sit": [
			"................",
			"................",
			"...k.......k....",
			"..kpk.....kpk...",
			"..kwwkkkkkwwk...",
			"..kwwwwwwwwwk...",
			".kwwewwwwwewwk..",
			".kwwewwwwwewwk..",
			".kwwwwwpwwwwwk..",
			"..kwwwkwkwwwk...",
			"...kkwwwwwkk....",
			"...kwwwwwwwk....",
			"..kwwwwwwwwwk.k.",
			"..kwwkwwwkwwkkwk",
			"..kwwkwwwkwwwwk.",
			"..kkkkkkkkkkkk.."
		],
		"walk1": [
			"................",
			"................",
			"................",
			"...........k..k.",
			"..........kpkkpk",
			"..........kwwwwk",
			"..........kwwewk",
			"k.........kwwpwk",
			"kk..kkkkkkkwwwk.",
			".k.kwwwwwwwwwk..",
			"..kwwwwwwwwwwk..",
			"..kwwwwwwwwwwk..",
			"...kwwkkkkwwk...",
			"...kwk....kwk...",
			"...kk.....kk....",
			"................"
		],
		"walk2": [
			"................",
			"................",
			"................",
			"...........k..k.",
			"k.........kpkkpk",
			"kk........kwwwwk",
			".k........kwwewk",
			".k........kwwpwk",
			"..k.kkkkkkkwwwk.",
			"...kwwwwwwwwwk..",
			"..kwwwwwwwwwwk..",
			"..kwwwwwwwwwwk..",
			"..kwwkkkkkkwwk..",
			".kwk........kwk.",
			".kk..........kk.",
			"................"
		],
		"sleep1": [
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"....kkkkkkk.....",
			"...kwwwwwwwkk.k.",
			"..kwwwwwwwwwwkpk",
			".kwwwwwwwwwwwwwk",
			".kwwkkwwwwwkkwwk",
			".kwkwwkwwwwwwpwk",
			".kwwwwwwwwwwwwk.",
			"..kkkkkkkkkkkk..",
			"................"
		],
		"sleep2": [
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"....kkkkkkk.....",
			"...kwwwwwwwkk.k.",
			"..kwwwwwwwwwwkpk",
			".kwwkkwwwwwkkwwk",
			".kwkwwkwwwwwwpwk",
			".kwwwwwwwwwwwwk.",
			"..kkkkkkkkkkkk..",
			"................"
		],
		"groom": [
			"................",
			"................",
			"...k.......k....",
			"..kpk.....kpk...",
			"..kwwkkkkkwwk...",
			"..kwwwwwwwwwk...",
			".kwwkkwwwkkwwk..",
			".kwwwwwwwwwwwk..",
			".kwwwwwpwwwwwk..",
			"..kwwwkpkwwwk...",
			"...kkwwpwwkk....",
			"..kwkwwwwwwwk...",
			"..kwwkwwwwwwwk.k",
			"..kwwkwwwkwwkkwk",
			"..kwwkwwwkwwwwk.",
			"..kkkkkkkkkkkk.."
		],
	]
}
