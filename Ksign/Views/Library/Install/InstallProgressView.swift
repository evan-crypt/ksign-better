//
//  InstallProgressView.swift
//  Feather
//
//  Created by samara on 23.04.2025.
//

import SwiftUI
import IDeviceSwift
import NimbleViews

struct InstallProgressView: View {
	@AppStorage(NBTheme.textKey) private var _themeText: String = ""
	
	var app: AppInfoPresentable
	@ObservedObject var viewModel: InstallerStatusViewModel
	
	private var _phase: SignPhase {
		switch viewModel.status {
		case .completed(.success): return .done
		case .completed(.failure), .broken: return .failed
		default: return .working
		}
	}
	
	var body: some View {
		let phase = _phase
		let colors = Palette.ring(_themeText)
		
		ZStack {
			_ring(colors)
				.scaleEffect(phase == .working ? 1 : 0.8)
				.opacity(phase == .working ? 1 : 0)
			
			if phase == .done, NBMotion.isOn {
				Burst(colors: colors, size: 66)
			}
			
			_appIcon(phase)
				.breath(phase == .working)
				.scaleEffect(phase == .working ? 0.83 : 1)
				.overlay(alignment: .bottomTrailing) {
					if phase != .working {
						ResultBadge(isGood: phase == .done, size: 22)
							.offset(x: 7, y: 7)
					}
				}
		}
		.shake(phase == .failed ? 1 : 0)
		.animation(NBMotion.isOn ? NBMotion.pop : nil, value: phase)
	}
	
	@ViewBuilder
	private func _ring(_ colors: [Color]) -> some View {
		ZStack {
			Circle().stroke(Color.primary.opacity(0.08), lineWidth: 4)
			Circle()
				.trim(from: 0, to: viewModel.overallProgress)
				.stroke(
					AngularGradient(colors: colors, center: .center),
					style: StrokeStyle(lineWidth: 4, lineCap: .round)
				)
				.rotationEffect(.degrees(-90))
				.animation(.smooth, value: viewModel.overallProgress)
		}
		.frame(width: 66, height: 66)
	}
	
	@ViewBuilder
	private func _appIcon(_ phase: SignPhase) -> some View {
		ZStack {
			FRAppIconView(app: app, size: 54)
				.opacity(0.2)
			
			FRAppIconView(app: app, size: 54)
				.mask {
					PieShape(progress: phase == .working ? viewModel.overallProgress : 1)
						.scaleEffect(phase == .working ? 1.5 : 2.2)
				}
				.animation(.smooth, value: viewModel.overallProgress)
		}
		.saturation(phase == .failed ? 0.2 : 1)
	}
	
	struct PieShape: Shape {
		var progress: Double
		
		func path(in rect: CGRect) -> Path {
			var path = Path()
			let center = CGPoint(x: rect.midX, y: rect.midY)
			let radius = min(rect.width, rect.height) / 2
			let startAngle = Angle(degrees: -90)
			let endAngle = Angle(degrees: -90 + progress * 360)
			
			path.move(to: center)
			path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
			path.closeSubpath()
			
			return path
		}
		
		var animatableData: Double {
			get { progress }
			set { progress = newValue }
		}
	}
}
