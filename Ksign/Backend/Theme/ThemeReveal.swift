//
//  ThemeReveal.swift
//  Ksign
//

import UIKit
import NimbleViews

@MainActor
enum ThemeReveal {
	private static weak var _shot: UIView?
	
	static func run(from point: CGPoint, change: () -> Void) {
		_shot?.removeFromSuperview()
		
		guard
			NBMotion.isOn,
			let window = Celebrate.keyWindow(),
			let shot = window.snapshotView(afterScreenUpdates: false)
		else {
			change()
			return
		}
		
		shot.frame = window.bounds
		shot.isUserInteractionEnabled = false
		window.addSubview(shot)
		_shot = shot
		
		let size = window.bounds.size
		let radius = hypot(max(point.x, size.width - point.x), max(point.y, size.height - point.y))
		let mask = CAShapeLayer()
		mask.fillRule = .evenOdd
		mask.path = _hole(at: point, radius: 1, in: window.bounds)
		shot.layer.mask = mask
		
		change()
		
		// let SwiftUI redraw
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
			let end = _hole(at: point, radius: radius, in: window.bounds)
			CATransaction.begin()
			CATransaction.setCompletionBlock { shot.removeFromSuperview() }
			let grow = CABasicAnimation(keyPath: "path")
			grow.fromValue = mask.path
			grow.toValue = end
			grow.duration = 0.6
			grow.timingFunction = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
			mask.path = end
			mask.add(grow, forKey: "grow")
			CATransaction.commit()
		}
	}
	
	nonisolated private static func _hole(at point: CGPoint, radius: CGFloat, in rect: CGRect) -> CGPath {
		let path = CGMutablePath()
		path.addRect(rect)
		path.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
		return path
	}
}
