//
//  SignStageView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

enum SignPhase {
	case working, done, failed
}

struct SignStageView: View {
	var icon: UIImage?
	var name: String
	var phase: SignPhase
	
	@AppStorage(NBTheme.textKey) private var _themeText: String = ""
	
	private let _size: CGFloat = 96
	private var _ringSize: CGFloat { _size + 52 }
	
	var body: some View {
		ZStack {
			Rectangle()
				.fill(.ultraThinMaterial)
				.ignoresSafeArea()
			
			VStack(spacing: 30) {
				_hero()
				_text()
			}
			.padding(.horizontal, 32)
		}
	}
	
	@ViewBuilder
	private func _hero() -> some View {
		let colors = Palette.ring(_themeText)
		
		ZStack {
			if phase == .working {
				OrbitRing(colors: colors, size: _ringSize)
					.transition(.scale(scale: 0.8).combined(with: .opacity))
			}
			if phase == .done, NBMotion.isOn {
				Burst(colors: colors, size: _ringSize)
			}
			
			Image(uiImage: icon ?? UIImage(named: "App_Unknown") ?? UIImage())
				.appIconStyle(size: _size)
				.shadow(color: colors[0].opacity(0.45), radius: 22, y: 8)
				.breath(phase == .working)
				.scaleEffect(phase == .done ? 1.08 : 1)
				.saturation(phase == .failed ? 0.2 : 1)
				.overlay(alignment: .bottomTrailing) {
					if phase != .working {
						ResultBadge(isGood: phase == .done, size: 36)
							.offset(x: 12, y: 12)
					}
				}
		}
		.frame(width: _ringSize, height: _ringSize)
		.shake(phase == .failed ? 1 : 0)
	}
	
	@ViewBuilder
	private func _text() -> some View {
		VStack(spacing: 6) {
			ZStack {
				Text(_title)
					.font(.title2.bold())
					.id(_title)
					.transition(.opacity.combined(with: .offset(y: 10)))
			}
			Text(name)
				.font(.subheadline)
				.foregroundStyle(.secondary)
				.lineLimit(2)
				.multilineTextAlignment(.center)
			
			if phase == .working, !NBMotion.isOn {
				ProgressView().padding(.top, 8)
			}
		}
		.accessibilityElement(children: .combine)
	}
	
	private var _title: String {
		switch phase {
		case .working: return .localized("Signing")
		case .done: return .localized("Signed")
		case .failed: return .localized("Signing Failed")
		}
	}
	
	static func icon(for app: AppInfoPresentable) -> UIImage? {
		guard
			let name = app.icon,
			let folder = Storage.shared.getAppDirectory(for: app)
		else { return nil }
		return UIImage(contentsOfFile: folder.appendingPathComponent(name).path)
	}
}

struct OrbitRing: View {
	var colors: [Color]
	var size: CGFloat
	
	var body: some View {
		TimelineView(.animation(minimumInterval: nil, paused: !NBMotion.isOn)) { timeline in
			let time = timeline.date.timeIntervalSinceReferenceDate
			ZStack {
				Circle()
					.stroke(Color.primary.opacity(0.07), lineWidth: 5)
				
				ZStack {
					_arc().blur(radius: 10).opacity(0.7)
					_arc()
				}
				.rotationEffect(.degrees((time * 150).truncatingRemainder(dividingBy: 360)))
				
				ForEach(0..<3, id: \.self) { index in
					_dot(index, time: time)
				}
			}
		}
		.frame(width: size, height: size)
	}
	
	private func _arc() -> some View {
		Circle()
			.trim(from: 0, to: 0.72)
			.stroke(AngularGradient(colors: colors, center: .center), style: StrokeStyle(lineWidth: 5, lineCap: .round))
	}
	
	private func _dot(_ index: Int, time: Double) -> some View {
		let angle = -time * (0.7 + Double(index) * 0.18) + Double(index) * 2.1
		let radius = Double(size) / 2 + 17 + 5 * sin(time * 1.4 + Double(index))
		return Image(systemName: "sparkle")
			.font(.system(size: 9 + CGFloat(index) * 2))
			.foregroundStyle(colors[index % colors.count])
			.opacity(0.55 + 0.45 * sin(time * 2.2 + Double(index) * 1.7))
			.offset(x: cos(angle) * radius, y: sin(angle) * radius)
	}
}

struct SignStagePreview: View {
	@State private var _phase: SignPhase = .working
	
	var body: some View {
		SignStageView(icon: UIImage(named: "App_Unknown"), name: "Ksign", phase: _phase)
			.task {
				try? await Task.sleep(nanoseconds: 2_200_000_000)
				guard !Task.isCancelled else { return }
				NBMotion.run(NBMotion.pop) { _phase = .done }
				Celebrate.fire()
			}
	}
}
