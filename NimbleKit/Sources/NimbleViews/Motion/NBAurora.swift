//
//  NBAurora.swift
//  NimbleKit
//

import SwiftUI
import UIKit

struct NBAurora: UIViewRepresentable {
	var colors: [Color]
	var strength: CGFloat
	
	func makeUIView(context: Context) -> NBAuroraView {
		NBAuroraView()
	}
	
	func updateUIView(_ view: NBAuroraView, context: Context) {
		view.set(colors.map { UIColor($0) }, strength: strength)
	}
}

final class NBAuroraView: UIView {
	private var _blobs: [CAGradientLayer] = []
	private var _colors: [UIColor] = []
	private var _strength: CGFloat = 0
	private var _size: CGSize = .zero
	
	private let _path: [CGPoint] = [
		CGPoint(x: 0.10, y: 0.12),
		CGPoint(x: 0.85, y: 0.22),
		CGPoint(x: 0.95, y: 0.62),
		CGPoint(x: 0.45, y: 0.85),
		CGPoint(x: 0.02, y: 0.60),
	]
	
	override init(frame: CGRect) {
		super.init(frame: frame)
		isUserInteractionEnabled = false
		clipsToBounds = true
	}
	
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}
	
	func set(_ colors: [UIColor], strength: CGFloat) {
		guard colors != _colors || strength != _strength else { return }
		_colors = colors
		_strength = strength
		_build()
	}
	
	override func layoutSubviews() {
		super.layoutSubviews()
		guard bounds.size != _size else { return }
		_size = bounds.size
		_place()
	}
	
	private func _build() {
		_blobs.forEach { $0.removeFromSuperlayer() }
		_blobs = _pick().map { color in
			let blob = CAGradientLayer()
			blob.type = .radial
			blob.startPoint = CGPoint(x: 0.5, y: 0.5)
			blob.endPoint = CGPoint(x: 1, y: 1)
			blob.colors = [
				color.withAlphaComponent(_strength).cgColor,
				color.withAlphaComponent(_strength * 0.45).cgColor,
				color.withAlphaComponent(0).cgColor,
			]
			blob.locations = [0, 0.45, 1]
			layer.addSublayer(blob)
			return blob
		}
		_place()
	}
	
	private func _pick() -> [UIColor] {
		let limit = _path.count
		guard _colors.count > limit else { return _colors }
		return (0..<limit).map { _colors[$0 * (_colors.count - 1) / (limit - 1)] }
	}
	
	private func _place() {
		guard bounds.width > 0, bounds.height > 0 else { return }
		let side = max(bounds.width, bounds.height) * 0.8
		
		CATransaction.begin()
		CATransaction.setDisableActions(true)
		for (index, blob) in _blobs.enumerated() {
			let stops = (0...3).map { step -> CGPoint in
				let point = _path[(index + step) % _path.count]
				return CGPoint(x: point.x * bounds.width, y: point.y * bounds.height)
			}
			blob.bounds = CGRect(x: 0, y: 0, width: side, height: side)
			blob.position = stops[0]
			blob.removeAllAnimations()
			
			let drift = CAKeyframeAnimation(keyPath: "position")
			drift.values = (stops + [stops[0]]).map { NSValue(cgPoint: $0) }
			drift.calculationMode = .cubicPaced
			drift.duration = 34 + Double(index) * 6
			drift.repeatCount = .infinity
			drift.isRemovedOnCompletion = false
			blob.add(drift, forKey: "drift")
			
			let swell = CABasicAnimation(keyPath: "transform.scale")
			swell.fromValue = 0.9
			swell.toValue = 1.2
			swell.duration = 9 + Double(index) * 2
			swell.autoreverses = true
			swell.repeatCount = .infinity
			swell.isRemovedOnCompletion = false
			swell.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
			blob.add(swell, forKey: "swell")
		}
		CATransaction.commit()
	}
}
