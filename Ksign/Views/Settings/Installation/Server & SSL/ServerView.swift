//
//  ServerView.swift
//  Feather
//
//  Created by samara on 6.05.2025.
//

import SwiftUI
import NimbleViews

struct ServerView: View {
	@AppStorage("Feather.ipFix") private var _ipFix: Bool = false
	@AppStorage("Feather.serverMethod") private var _serverMethod: Int = 0
	
	private let _serverMethods: [String] = [
		.localized("Fully Local"), 
		.localized("Semi Local")
	]
	
	@State private var _isSecure = false
	@State private var _isUpdating = false
	
	var body: some View {
		Group {
			Section {
				Picker(.localized("Installation Type"), systemImage: "server.rack", selection: $_serverMethod) {
					ForEach(_serverMethods.indices, id: \.self) { index in
						Text(_serverMethods[index]).tag(index)
					}
				}
				Toggle(.localized("Only use localhost address"), systemImage: "lifepreserver", isOn: $_ipFix)
					.disabled(_isSecure)
			}
			
			Section {
				LabeledContent {
					if _isUpdating {
						ProgressView()
					} else {
						Text(_isSecure ? String.localized("Secure") : String.localized("Unavailable"))
							.foregroundStyle(_isSecure ? .green : .orange)
					}
				} label: {
					Label(.localized("HTTPS"), systemImage: _isSecure ? "lock.fill" : "lock.open.fill")
				}
				Button(.localized("Update SSL Certificates"), systemImage: "arrow.down.doc") {
					_update()
				}
				.disabled(_isUpdating)
			} footer: {
				Text(.localized("Ksign keeps this certificate up to date by itself. If HTTPS isn't available, installs use Semi Local over a plain connection."))
			}
		}
		.onAppear { _isSecure = ServerCert.current() != nil }
	}
	
	private func _update() {
		_isUpdating = true
		Task { @MainActor in
			let updated = await ServerCert.refresh()
			_isUpdating = false
			_isSecure = ServerCert.current() != nil
			if updated {
				UINotificationFeedbackGenerator().notificationOccurred(.success)
			} else {
				UIAlertController.showAlertWithOk(
					title: .localized("SSL Certificates"),
					message: .localized("Couldn't get a working certificate. Check your internet connection. A DNS or ad blocker can also cause this.")
				)
			}
		}
	}
}
