//
//  AppLockView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct AppLockView: View {
	@AppStorage(AppLock.enabledKey) private var _isEnabled: Bool = false
	@AppStorage(AppLock.delayKey) private var _delay: Int = 0
	@State private var _error: String?
	
	private let _delays: [(String, Int)] = [
		(.localized("Immediately"), 0),
		(.localized("After 1 Minute"), 60),
		(.localized("After 5 Minutes"), 300),
		(.localized("After 15 Minutes"), 900),
	]
	
	private var _unavailable: String? { AppLock.unavailableReason() }
	
	var body: some View {
		NBList(String.localized("%@ Lock", arguments: AppLock.biometryName)) {
			Section {
				Toggle(isOn: Binding(get: { _isEnabled }, set: _toggle)) {
					Label(String.localized("Lock with %@", arguments: AppLock.biometryName), systemImage: AppLock.biometryIcon)
				}
				.disabled(_unavailable != nil && !_isEnabled)
				
				if _isEnabled {
					Picker(.localized("Require"), selection: $_delay) {
						ForEach(_delays, id: \.1) { item in
							Text(item.0).tag(item.1)
						}
					}
				}
			} footer: {
				VStack(alignment: .leading, spacing: 6) {
					if let reason = _unavailable ?? _error {
						Text(reason).foregroundStyle(.orange)
					}
					Text(.localized("Ksign locks when you leave it and only unlocks with Face ID. There's no passcode option, so if Face ID stops working (for example after too many failed tries), lock your iPhone and unlock it with your passcode to turn Face ID back on."))
				}
			}
		}
	}
	
	private func _toggle(_ newValue: Bool) {
		_error = nil
		let reason: String = newValue
			? .localized("Turn on Face ID Lock")
			: .localized("Turn off Face ID Lock")
		
		AppLock.verify(reason: reason) { success, error in
			if success {
				AppLock.shared.setEnabled(newValue)
				_isEnabled = newValue
			} else {
				_error = error
			}
		}
	}
}
