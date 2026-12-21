//
//  Motion.swift
//  Ksign
//

import SwiftUI
import NimbleViews

enum Palette {
	static func ring(_ raw: String) -> [Color] {
		let colors = NBTheme.colors(raw)
		if colors.count > 1 { return colors + [colors[0]] }
		let tint = AccentColorManager.shared.currentAccentColor
		return [tint, tint.opacity(0.35), tint]
	}
}

struct Breath: ViewModifier {
	var isOn: Bool
	
	func body(content: Content) -> some View {
		TimelineView(.animation(minimumInterval: nil, paused: !isOn)) { timeline in
			let time = timeline.date.timeIntervalSinceReferenceDate
			content.scaleEffect(isOn ? 1 + 0.02 * sin(time * 2.6) : 1)
		}
	}
}

struct Shake: GeometryEffect {
	var animatableData: CGFloat
	
	func effectValue(size: CGSize) -> ProjectionTransform {
		let x = sin(animatableData * .pi * 6) * 8
		return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
	}
}

extension View {
	func breath(_ isOn: Bool) -> some View {
		modifier(Breath(isOn: isOn && NBMotion.isOn))
	}
	
	func shake(_ count: Int) -> some View {
		modifier(Shake(animatableData: CGFloat(NBMotion.isOn ? count : 0)))
			.animation(.easeOut(duration: 0.45), value: count)
	}
}

struct Shine: View {
	private let _width: CGFloat = 70
	
	var body: some View {
		GeometryReader { geo in
			TimelineView(.animation) { timeline in
				let time = timeline.date.timeIntervalSinceReferenceDate
				let step = (time / 1.9).truncatingRemainder(dividingBy: 1)
				LinearGradient(colors: [.clear, .white.opacity(0.6), .clear], startPoint: .leading, endPoint: .trailing)
					.frame(width: _width)
					.offset(x: -_width + (geo.size.width + _width) * step)
			}
		}
		.allowsHitTesting(false)
	}
}

// MARK: - Result marks

struct CheckShape: Shape {
	func path(in rect: CGRect) -> Path {
		var path = Path()
		path.move(to: CGPoint(x: rect.minX + rect.width * 0.27, y: rect.minY + rect.height * 0.52))
		path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.44, y: rect.minY + rect.height * 0.68))
		path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.74, y: rect.minY + rect.height * 0.35))
		return path
	}
}

struct CrossShape: Shape {
	func path(in rect: CGRect) -> Path {
		let box = rect.insetBy(dx: rect.width * 0.32, dy: rect.height * 0.32)
		var path = Path()
		path.move(to: CGPoint(x: box.minX, y: box.minY))
		path.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
		path.move(to: CGPoint(x: box.maxX, y: box.minY))
		path.addLine(to: CGPoint(x: box.minX, y: box.maxY))
		return path
	}
}

struct ResultBadge: View {
	var isGood: Bool
	var size: CGFloat
	
	@State private var _shown = false
	@State private var _drawn = false
	
	var body: some View {
		ZStack {
			Circle().fill(isGood ? AccentColorManager.shared.currentAccentColor : .red)
			Group {
				if isGood {
					CheckShape().trim(from: 0, to: _drawn ? 1 : 0).stroke(.white, style: _line)
				} else {
					CrossShape().trim(from: 0, to: _drawn ? 1 : 0).stroke(.white, style: _line)
				}
			}
		}
		.frame(width: size, height: size)
		.shadow(color: .black.opacity(0.25), radius: size * 0.15, y: 2)
		.scaleEffect(_shown ? 1 : 0.01)
		.onAppear {
			NBMotion.run(NBMotion.pop) { _shown = true }
			NBMotion.run(.easeOut(duration: 0.3).delay(0.16)) { _drawn = true }
		}
	}
	
	private var _line: StrokeStyle {
		StrokeStyle(lineWidth: size * 0.11, lineCap: .round, lineJoin: .round)
	}
}

struct Burst: View {
	var colors: [Color]
	var size: CGFloat
	
	@State private var _isOut = false
	
	var body: some View {
		ZStack {
			_circle(scale: 1.75, delay: 0)
			_circle(scale: 1.4, delay: 0.1)
		}
		.frame(width: size, height: size)
		.allowsHitTesting(false)
		.onAppear { _isOut = true }
	}
	
	private func _circle(scale: CGFloat, delay: Double) -> some View {
		Circle()
			.stroke(AngularGradient(colors: colors, center: .center), lineWidth: _isOut ? 0.5 : 5)
			.scaleEffect(_isOut ? scale : 0.9)
			.opacity(_isOut ? 0 : 0.9)
			.animation(.easeOut(duration: 0.8).delay(delay), value: _isOut)
	}
}
