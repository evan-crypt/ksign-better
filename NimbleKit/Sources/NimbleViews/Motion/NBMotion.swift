//
//  NBMotion.swift
//  NimbleKit
//

import SwiftUI
import UIKit

@MainActor
public enum NBMotion {
	public static let animationsKey = "Ksign.animations"
	public static let livingKey = "Ksign.livingBackground"
	
	public static let spring = Animation.spring(response: 0.45, dampingFraction: 0.82)
	public static let pop = Animation.spring(response: 0.38, dampingFraction: 0.6)
	
	public static var isOn: Bool {
		let enabled = UserDefaults.standard.object(forKey: animationsKey) as? Bool ?? true
		return enabled && !UIAccessibility.isReduceMotionEnabled
	}
	
	public static func run(_ animation: Animation, _ body: () -> Void) {
		withAnimation(isOn ? animation : nil, body)
	}
}

public struct NBPressStyle: ButtonStyle {
	public init() {}
	
	public func makeBody(configuration: Configuration) -> some View {
		configuration.label
			.contentShape(Rectangle())
			.scaleEffect(configuration.isPressed && NBMotion.isOn ? 0.96 : 1)
			.opacity(configuration.isPressed ? 0.85 : 1)
			.animation(NBMotion.pop, value: configuration.isPressed)
	}
}

struct NBCascade: ViewModifier {
	var index: Int
	var shown: Bool
	
	func body(content: Content) -> some View {
		let isOn = NBMotion.isOn
		let isHidden = isOn && !shown
		let delay = Double(min(index, 12)) * 0.035
		
		content
			.opacity(isHidden ? 0 : 1)
			.offset(y: isHidden ? 18 : 0)
			.scaleEffect(isHidden ? 0.97 : 1)
			.animation(isOn && shown ? NBMotion.spring.delay(delay) : nil, value: shown)
	}
}

extension View {
	/// Staggered entrance
	public func nbCascade(_ index: Int, shown: Bool) -> some View {
		modifier(NBCascade(index: index, shown: shown))
	}
}
