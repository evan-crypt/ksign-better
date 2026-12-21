//
//  AppLock.swift
//  Ksign
//

import SwiftUI
import UIKit
import LocalAuthentication

final class AppLock: ObservableObject {
	static let shared = AppLock()
	static let enabledKey = "Ksign.faceIDLock"
	static let delayKey = "Ksign.faceIDLockDelay"

	@Published private(set) var isLocked: Bool
	@Published private(set) var isCovered = false
	@Published var message: String?

	private var _window: UIWindow?
	private var _backgroundedAt: Date?
	private var _isAuthenticating = false
	private var _observing = false

	var isEnabled: Bool { UserDefaults.standard.bool(forKey: Self.enabledKey) }
	private var _delay: TimeInterval { TimeInterval(UserDefaults.standard.integer(forKey: Self.delayKey)) }

	private init() {
		isLocked = UserDefaults.standard.bool(forKey: Self.enabledKey)
	}

	// MARK: Biometrics

	static var biometryName: String {
		let context = LAContext()
		_ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
		return context.biometryType == .touchID ? "Touch ID" : "Face ID"
	}

	static var biometryIcon: String {
		biometryName == "Touch ID" ? "touchid" : "faceid"
	}

	/// Nil when usable
	static func unavailableReason() -> String? {
		var error: NSError?
		if LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
			return nil
		}
		return describe(error)
	}

	static func describe(_ error: Error?) -> String? {
		guard let error = error as? LAError else { return error?.localizedDescription }
		switch error.code {
		case .userCancel, .systemCancel, .appCancel:
			return nil
		case .biometryLockout:
			return .localized("Face ID is locked after too many tries. Lock your iPhone and unlock it with your passcode to turn Face ID back on, then try again.")
		case .biometryNotEnrolled:
			return .localized("Face ID isn't set up on this device. Set it up in the Settings app first.")
		case .biometryNotAvailable:
			return .localized("Face ID isn't available. Check that Ksign is allowed to use Face ID in the Settings app.")
		default:
			return error.localizedDescription
		}
	}

	/// Biometrics only, no passcode
	static func verify(reason: String, completion: @escaping (Bool, String?) -> Void) {
		let context = LAContext()
		context.localizedFallbackTitle = ""

		var error: NSError?
		guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
			completion(false, describe(error))
			return
		}

		context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
			DispatchQueue.main.async {
				completion(success, success ? nil : describe(error))
			}
		}
	}

	// MARK: Lifecycle

	func start() {
		guard !_observing else { return }
		_observing = true

		let center = NotificationCenter.default
		center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
			guard let self, self.isEnabled, !self._isAuthenticating else { return }
			self.isCovered = true
			self._show()
		}
		center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
			guard let self, self.isEnabled else { return }
			self._backgroundedAt = Date()
			self.isCovered = true
			self._show()
		}
		center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
			guard let self, self.isEnabled, let since = self._backgroundedAt else { return }
			if Date().timeIntervalSince(since) >= self._delay {
				self.isLocked = true
			}
			self._backgroundedAt = nil
		}
		center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
			self?._resume()
		}

		if isLocked {
			_show()
			_resume()
		}
	}

	private func _resume() {
		guard isEnabled else {
			isLocked = false
			_hide()
			return
		}
		if isLocked {
			_show()
			unlock()
		} else if !_isAuthenticating {
			isCovered = false
			_hide()
		}
	}

	func unlock() {
		guard isLocked, !_isAuthenticating, UIApplication.shared.applicationState == .active else { return }
		_isAuthenticating = true
		message = nil

		Self.verify(reason: .localized("Unlock Ksign")) { [weak self] success, error in
			guard let self else { return }
			self._isAuthenticating = false
			if success {
				self.isLocked = false
				self.isCovered = false
				self._hide()
			} else {
				self.message = error
			}
		}
	}

	/// Called after toggling
	func setEnabled(_ enabled: Bool) {
		UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
		if !enabled {
			isLocked = false
			isCovered = false
			_hide()
		}
	}

	// MARK: Window

	private func _show() {
		if _window == nil {
			guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
			let window = UIWindow(windowScene: scene)
			window.windowLevel = .alert + 10
			window.tintColor = AccentColorManager.shared.currentUIColor
			let host = UIHostingController(rootView: LockScreenView(lock: self))
			host.view.backgroundColor = .clear
			window.rootViewController = host
			_window = window
		}
		_window?.isHidden = false
	}

	private func _hide() {
		_window?.isHidden = true
	}
}

struct LockScreenView: View {
	@ObservedObject var lock: AppLock

	var body: some View {
		ZStack {
			Rectangle()
				.fill(.ultraThinMaterial)
				.ignoresSafeArea()

			if lock.isLocked {
				VStack(spacing: 18) {
					Image(systemName: "lock.fill")
						.font(.system(size: 44, weight: .semibold))
						.foregroundStyle(.tint)

					Text(.localized("Ksign is Locked"))
						.font(.title2.bold())

					if let message = lock.message {
						Text(message)
							.font(.footnote)
							.foregroundStyle(.secondary)
							.multilineTextAlignment(.center)
							.padding(.horizontal, 32)
					}

					Button {
						lock.unlock()
					} label: {
						Label(String.localized("Unlock with %@", arguments: AppLock.biometryName), systemImage: AppLock.biometryIcon)
							.font(.headline)
							.padding(.horizontal, 22)
							.padding(.vertical, 12)
							.background(Capsule().fill(Color.accentColor.opacity(0.18)))
					}
				}
			}
		}
	}
}
