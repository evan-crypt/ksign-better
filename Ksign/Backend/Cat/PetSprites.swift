//
//  PetSprites.swift
//  Ksign
//

import UIKit

enum PetSpecies: Int, CaseIterable, Identifiable {
	case cat
	case fox
	case bunny
	case dog
	
	var id: Int { rawValue }
	
	var name: String {
		switch self {
		case .cat: return .localized("Cat")
		case .fox: return .localized("Fox")
		case .bunny: return .localized("Bunny")
		case .dog: return .localized("Puppy")
		}
	}
	
	/// Walk speed scale
	var speed: CGFloat {
		switch self {
		case .cat: return 1
		case .fox: return 1.2
		case .bunny: return 1.35
		case .dog: return 1.1
		}
	}
}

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
}

enum PetSprites {
	private static func _hex(_ hex: String) -> UIColor {
		UIColor(themeHex: hex) ?? .gray
	}
	
	static func palette(_ species: PetSpecies, coat: CatCoat) -> [Character: UIColor] {
		let pink = _hex("F59AB8")
		switch species {
		case .fox:
			return ["k": _hex("2A1C1A"), "w": _hex("E87A30"), "c": _hex("FAF0E6"), "p": pink, "e": _hex("1E1816")]
		case .bunny:
			return ["k": _hex("463C42"), "w": _hex("F6F2F0"), "c": _hex("FFFFFF"), "p": pink, "e": _hex("3C2832")]
		case .dog:
			return ["k": _hex("2E201A"), "w": _hex("E2BE8C"), "d": _hex("8C5A37"), "p": pink, "e": _hex("1E1614")]
		case .cat:
			switch coat {
			case .orange:
				return ["k": _hex("2A1E24"), "w": _hex("F5A046"), "p": pink, "e": _hex("1E1A1C")]
			case .white:
				return ["k": _hex("3A3036"), "w": _hex("F6F2EF"), "p": pink, "e": _hex("4A90E2")]
			case .black:
				return ["k": _hex("0E0D10"), "w": _hex("2E2C34"), "p": pink, "e": _hex("F2D04B")]
			case .gray:
				return ["k": _hex("2A2A30"), "w": _hex("A3A3AE"), "p": pink, "e": _hex("6BBF59")]
			case .theme:
				let body = ThemeManager.shared.tintUIColor ?? AccentColorManager.shared.currentUIColor
				return ["k": _hex("241C22"), "w": body, "p": pink, "e": _hex("1E1A1C")]
			}
		}
	}
	
	/// One 16x16 frame
	static func image(_ name: String, species: PetSpecies, coat: CatCoat) -> UIImage? {
		guard let rows = frames[species]?[name] else { return nil }
		let palette = palette(species, coat: coat)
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
	
	static let frames: [PetSpecies: [String: [String]]] = [
		.cat: [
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
		],
		.fox: [
			"sit": [
				"................",
				"..k.........k...",
				".kwk.......kwk..",
				".kwwk.....kwwk..",
				".kwwwkkkkkwwwk..",
				"..kwwwwwwwwwk...",
				".kwwewwwwwewwk..",
				".kcwewwwwwewck..",
				"..kccwwkwwcck...",
				"...kkcccccck....",
				"...kwcccccwk..kk",
				"..kwwcccccwwkkwk",
				"..kwwcccccwwkwck",
				"..kwwkwwwkwwwck.",
				"..kkkkkkkkkkkk..",
				"................"
			],
			"walk1": [
				"................",
				"................",
				"..........k...k.",
				".........kwk.kwk",
				".........kwwkwwk",
				".........kwwwwwk",
				"k........kwwewwk",
				"wk.......kcwwwck",
				"wwk.kkkkkkcccck.",
				"cwwkwwwwwwwckk..",
				".kwwwwwwwwwwk...",
				"..kwwwwwwwwwk...",
				"...kwwkkkkwwk...",
				"...kwk....kwk...",
				"...kk.....kk....",
				"................"
			],
			"walk2": [
				"................",
				"................",
				"..........k...k.",
				".k.......kwk.kwk",
				"kwk......kwwkwwk",
				"wwk......kwwwwwk",
				"cwk......kwwewwk",
				".cwk.....kcwwwck",
				"..kkkkkkkkcccck.",
				"...kwwwwwwwckk..",
				"..kwwwwwwwwwk...",
				"..kwwwwwwwwwk...",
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
				"..kwwwwwwwwwwkwk",
				".kccwwwwwwwwwwwk",
				".kcckkwwwwwkkwwk",
				".kcwwwkwwwwwwcck",
				".kwwwwwwwwwwwck.",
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
				"..kccwwwwwwwwkwk",
				".kcckkwwwwwkkwwk",
				".kcwwwkwwwwwwcck",
				".kwwwwwwwwwwwck.",
				"..kkkkkkkkkkkk..",
				"................"
			],
			"groom": [
				"................",
				"..k.........k...",
				".kwk.......kwk..",
				".kwwk.....kwwk..",
				".kwwwkkkkkwwwk..",
				"..kwwwwwwwwwk...",
				".kwkkwwwwwkkwk..",
				".kcwwwwwwwwwck..",
				"..kccwwkwwcck...",
				"...kkccpccck....",
				"..kwkcccccwk..kk",
				"..kwwkccccwwkkwk",
				"..kwwcccccwwkwck",
				"..kwwkwwwkwwwck.",
				"..kkkkkkkkkkkk..",
				"................"
			],
		],
		.bunny: [
			"sit": [
				"....kk...kk.....",
				"...kpwk.kwpk....",
				"...kpwk.kwpk....",
				"...kpwk.kwpk....",
				"...kwwkkkwwk....",
				"..kwwwwwwwwwk...",
				"..kwewwwwwewk...",
				"..kwewwpwwewk...",
				"..kwwwwkwwwwk...",
				"...kkwwwwwkk....",
				"..kwwwwwwwwwk...",
				".kwwwwwwwwwwwk..",
				".kwwkwwwwwkwwkkk",
				".kwwkwwwwwkwwkck",
				".kkkkkkkkkkkkkk.",
				"................"
			],
			"walk1": [
				"................",
				"...........kk...",
				"..........kwpk..",
				"..........kwpk..",
				".........kwwpk..",
				".........kwwwwk.",
				".........kwwewk.",
				".........kwwwwpk",
				"....kkkkkkwwwwk.",
				"..kkwwwwwwwwwk..",
				".kckwwwwwwwwwk..",
				".kkwwwwwwwwwwk..",
				"..kwwwwwwwwwk...",
				"...kwwk..kwwk...",
				"...kkk....kkk...",
				"................"
			],
			"walk2": [
				"...........kk...",
				"..........kwpk..",
				"..........kwpk..",
				".........kwwpk..",
				".........kwwwwk.",
				".........kwwewk.",
				".........kwwwwpk",
				"....kkkkkkwwwwk.",
				"..kkwwwwwwwwwk..",
				".kckwwwwwwwwwk..",
				".kkwwwwwwwwwwk..",
				"..kwwwwwwwwwwk..",
				"..kwwkkkkkkwwk..",
				".kwwk......kwwk.",
				".kkk........kkk.",
				"................"
			],
			"sleep1": [
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				".......kkkkkk...",
				"......kpwwwwpk..",
				"....kkkkkkkwwk..",
				"...kwwwwwwwkkk..",
				"..kwwwwwwwwwwwk.",
				".kckwwwwwkkwwwk.",
				".kkwwwwwwwwwwpk.",
				"..kwwwwwwwwwwk..",
				"...kkkkkkkkkk...",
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
				".......kkkkkk...",
				"......kpwwwwpk..",
				"....kkkkkkkwwk..",
				"...kwwwwwwwkkk..",
				".kckwwwwwkkwwwk.",
				".kkwwwwwwwwwwpk.",
				"..kwwwwwwwwwwk..",
				"...kkkkkkkkkk...",
				"................"
			],
			"groom": [
				"....kk...kk.....",
				"...kpwk.kwpk....",
				"...kpwk.kwpk....",
				"...kpwk.kwpk....",
				"...kwwkkkwwk....",
				"..kwwwwwwwwwk...",
				"..kwkkwwwkkwk...",
				"..kwwwwpwwwwk...",
				"..kwwwkpkwwwk...",
				"...kkwwpwwkk....",
				"..kwkwwwwwwwk...",
				".kwwwkwwwwwwwk..",
				".kwwkwwwwwkwwkkk",
				".kwwkwwwwwkwwkck",
				".kkkkkkkkkkkkkk.",
				"................"
			],
		],
		.dog: [
			"sit": [
				"................",
				"................",
				"...kkk.....kkk..",
				"..kdddkkkkkdddk.",
				"..kddwwwwwwwddk.",
				"..kdwwwwwwwwwdk.",
				"..kdwewwwwwewdk.",
				"...kwewwwwwewk..",
				"...kwwwkkkwwwk..",
				"....kwwwpwwwk...",
				"....kkwwwwwkk.k.",
				"...kwwwwwwwwwkdk",
				"..kwwwwwwwwwwkdk",
				"..kwwkwwwwkwwwk.",
				"..kkkkkkkkkkkk..",
				"................"
			],
			"walk1": [
				"................",
				"................",
				"................",
				".........kkkkk..",
				"........kdwwwwk.",
				".k......kdwwewk.",
				"kdk.....kdwwwwkk",
				".kdk....kkwwwwwk",
				"..kkkkkkkkwwwkk.",
				"...kwwwwwwwwwk..",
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
				".........kkkkk..",
				"..k.....kdwwwwk.",
				".kdk....kdwwewk.",
				".kdk....kdwwwwkk",
				"..kdk...kkwwwwwk",
				"...kkkkkkkwwwkk.",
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
				"....kkkkkkkk....",
				"...kwwwwwwwwkk..",
				"..kwwwwwwwwkddk.",
				".kdkwwwwwwkddddk",
				".kdkwwwwwwkwwwwk",
				".kwwwwwwwwkkwwpk",
				"..kwwwwwwwwwwwk.",
				"...kkkkkkkkkkk..",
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
				"....kkkkkkkk....",
				"...kwwwwwwwwkk..",
				"..kwwwwwwwwkddk.",
				".kdkwwwwwwkddddk",
				".kdkwwwwwwkkwwpk",
				"..kwwwwwwwwwwwk.",
				"...kkkkkkkkkkk..",
				"................"
			],
			"groom": [
				"................",
				"................",
				"...kkk.....kkk..",
				"..kdddkkkkkdddk.",
				"..kddwwwwwwwddk.",
				"..kdwwwwwwwwwdk.",
				"..kdkkwwwwkkwdk.",
				"...kwwwwwwwwwk..",
				"...kwwwkkkwwwk..",
				"....kwwwpwwwk...",
				"....kkwwpwwkk.k.",
				"...kwwwwwwwwwkdk",
				"..kwwwwwwwwwwkdk",
				"..kwwkwwwwkwwwk.",
				"..kkkkkkkkkkkk..",
				"................"
			],
		],
	]
}
