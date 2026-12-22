//
//  SettingsTunnelView.swift
//  Feather (idevice)
//
//  Created by samara on 29.04.2025.
//

import SwiftUI
import NimbleViews
import IDeviceSwift

// MARK: - View
struct TunnelView: View {
	@State private var _isImportingPairingPresenting = false
	
	@State var doesHavePairingFile = false
	@State private var _isTesting = false
	
	// MARK: Body
    var body: some View {
		Group {
			Section {
				if #available(iOS 17.4, *) {
				} else {
					_tunnelInfo()
					TunnelHeaderView()
				}
			} footer: {
				if doesHavePairingFile {
					Text(.localized("Seems like you've gotten your hands on your pairing file!"))
				} else {
					Text(.localized("No pairing file found, please import it."))
				}
			}
			
			Section {
				Button(.localized("Import Pairing File"), systemImage: "square.and.arrow.down") {
					_isImportingPairingPresenting = true
				}
				if #available(iOS 17.4, *) {
				} else {
					Button(.localized("Restart Heartbeat"), systemImage: "arrow.counterclockwise") {
						HeartbeatManager.shared.start(true)
						
						DispatchQueue.global(qos: .userInitiated).async {
							if !HeartbeatManager.shared.checkSocketConnection().isConnected {
								DispatchQueue.main.async {
									UIAlertController.showAlertWithOk(
										title: "Socket",
										message: "Unable to connect to TCP. Make sure you have loopback VPN enabled and you are on WiFi or Airplane mode."
									)
								}
							}
						}
					}
				}
			}
			
			NBSection("WireGuard") {
				Button(.localized("Get WireGuard"), systemImage: "arrow.down.app") {
					UIApplication.open("https://apps.apple.com/app/wireguard/id1441195209")
				}
				Button(.localized("Add Tunnel to WireGuard"), systemImage: "square.and.arrow.up") {
					_shareConfig()
				}
				Button {
					_test()
				} label: {
					HStack {
						Label(.localized("Test Connection"), systemImage: "antenna.radiowaves.left.and.right")
						Spacer()
						if _isTesting { ProgressView() }
					}
				}
				.disabled(_isTesting)
			} footer: {
				Text(.localized("Get WireGuard, tap Add Tunnel and pick WireGuard in the share sheet, then turn the Ksign tunnel on. It never leaves your device and only works while Ksign is open. iOS allows one VPN at a time, so your other VPN turns off."))
			}
			
			NBSection(.localized("Help")) {
				Button(.localized("Pairing File Guide"), systemImage: "questionmark.circle") {
					UIApplication.open("https://github.com/claration/Impactor#pairing-file")
				}
			}
		}
		.sheet(isPresented: $_isImportingPairingPresenting) {
			FileImporterRepresentableView(
				allowedContentTypes:  [.xmlPropertyList, .plist, .mobiledevicepairing],
				onDocumentsPicked: { urls in
					guard let selectedFileURL = urls.first else { return }
					FR.movePairing(selectedFileURL)
					doesHavePairingFile = true
				}
			)
		}
		.onAppear {
			if FileManager.default.fileExists(atPath: HeartbeatManager.pairingFile()) {
				doesHavePairingFile = true
			} else {
				doesHavePairingFile = false
			}
		}
    }
	
	private func _shareConfig() {
		do {
			UIActivityViewController.show(activityItems: [try Loopback.shared.config()])
		} catch {
			UIAlertController.showAlertWithOk(title: .localized("Error"), message: error.localizedDescription)
		}
	}
	
	private func _test() {
		_isTesting = true
		Task {
			let isUp = await Task.detached { Loopback.isUp() }.value
			_isTesting = false
			UIAlertController.showAlertWithOk(
				title: isUp ? String.localized("Connected") : String.localized("Not Connected"),
				message: isUp
					? String.localized("The tunnel works.")
					: AppDataError.noTunnel.localizedDescription
			)
		}
	}
	
	@ViewBuilder
	private func _tunnelInfo() -> some View {
		HStack {
			VStack(alignment: .leading, spacing: 6) {
				Text(.localized("Heartbeat"))
					.font(.headline)
				Text(.localized("The heartbeat is activated in the background, it will restart when the app is re-opened or prompted. If the status below is pulsing, that means its healthy."))
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
		}
	}
}
