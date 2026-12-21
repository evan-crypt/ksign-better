//
//  AppTheme.swift
//  Ksign
//

import SwiftUI
import NimbleViews

enum AppTheme: String, CaseIterable, Identifiable {
	case none
	case rainbow
	case bi
	case trans
	case pan
	case lesbian
	case nonbinary
	case ace
	case progress
	case femboy

	var id: String { rawValue }

	var name: String {
		switch self {
		case .none: return .localized("None")
		case .rainbow: return .localized("Rainbow")
		case .bi: return .localized("Bisexual")
		case .trans: return .localized("Trans")
		case .pan: return .localized("Pansexual")
		case .lesbian: return .localized("Lesbian")
		case .nonbinary: return .localized("Nonbinary")
		case .ace: return .localized("Asexual")
		case .progress: return .localized("Progress Pride")
		case .femboy: return .localized("Femboy")
		}
	}

	/// Real flag stripes
	var stripes: [String] {
		switch self {
		case .none: return []
		case .rainbow: return ["E40303", "FF8C00", "FFED00", "008026", "004CFF", "732982"]
		case .bi: return ["D60270", "D60270", "9B4F96", "0038A8", "0038A8"]
		case .trans: return ["5BCEFA", "F5A9B8", "FFFFFF", "F5A9B8", "5BCEFA"]
		case .pan: return ["FF218C", "FFD800", "21B1FF"]
		case .lesbian: return ["D52D00", "EF7627", "FF9A56", "FFFFFF", "D162A4", "B55690", "A30262"]
		case .nonbinary: return ["FCF434", "FFFFFF", "9C59D1", "2C2C2C"]
		case .ace: return ["000000", "A3A3A3", "FFFFFF", "800080"]
		case .progress: return ["000000", "784F17", "5BCEFA", "F5A9B8", "FFFFFF", "E40303", "FF8C00", "FFED00", "008026", "004CFF", "732982"]
		case .femboy: return ["F7A8D8", "C8A2F0", "FFFFFF", "A7D8FF"]
		}
	}

	/// Readable on light and dark
	var text: [String] {
		switch self {
		case .none: return []
		case .rainbow: return ["E40303", "FF8C00", "1AA33A", "004CFF", "8E3BA8"]
		case .bi: return ["D60270", "9B4F96", "2F5BD8"]
		case .trans: return ["3BAEE0", "E8789A", "3BAEE0"]
		case .pan: return ["FF218C", "E0A800", "21B1FF"]
		case .lesbian: return ["D52D00", "EF7627", "D162A4", "A30262"]
		case .nonbinary: return ["C9B800", "9C59D1", "7A55B0"]
		case .ace: return ["8A8A8A", "A040A0"]
		case .progress: return ["3BAEE0", "E8789A", "E40303", "FF8C00", "1AA33A", "004CFF", "8E3BA8"]
		case .femboy: return ["E879B9", "A77BE0", "6DB6F0"]
		}
	}

	/// System tint color
	var tint: String? {
		switch self {
		case .none: return nil
		case .rainbow: return "8E3BA8"
		case .bi: return "9B4F96"
		case .trans: return "E8789A"
		case .pan: return "FF218C"
		case .lesbian: return "D162A4"
		case .nonbinary: return "9C59D1"
		case .ace: return "A040A0"
		case .progress: return "3BAEE0"
		case .femboy: return "E879B9"
		}
	}

	var stripeColors: [Color] { stripes.compactMap { NBTheme.color(hex: $0) } }
	var textColors: [Color] { text.compactMap { NBTheme.color(hex: $0) } }

	var gradient: LinearGradient {
		LinearGradient(colors: textColors, startPoint: .leading, endPoint: .trailing)
	}
}
