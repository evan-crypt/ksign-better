//
//  CertWarningsView.swift
//  Ksign
//

import SwiftUI
import NimbleViews

struct CertWarningsView: View {
	@AppStorage(CertExpiry.enabledKey) private var _isEnabled: Bool = true
	@AppStorage(CertExpiry.daysKey) private var _days: Int = 3
	@State private var _isDenied = false
	
	var body: some View {
		NBList(.localized("Expiry Warnings")) {
			Section {
				Toggle(.localized("Warn Before Expiry"), isOn: $_isEnabled)
				Stepper(value: $_days, in: 1...30) {
					Text(verbatim: String.localized("%lld days before", arguments: Int64(_days)))
				}
				.disabled(!_isEnabled)
			} footer: {
				if _isDenied {
					Text(.localized("Notifications are turned off for Ksign. Turn them on in the Settings app to get warnings."))
				} else {
					Text(.localized("You'll get a notification before each certificate expires, and another when it does."))
				}
			}
		}
		.onAppear(perform: _sync)
		.onChange(of: _isEnabled) { _ in _sync() }
		.onChange(of: _days) { _ in CertExpiry.schedule() }
	}
	
	private func _sync() {
		guard _isEnabled else {
			CertExpiry.schedule()
			return
		}
		CertExpiry.requestAccess { granted in
			_isDenied = !granted
			CertExpiry.schedule()
		}
	}
}
