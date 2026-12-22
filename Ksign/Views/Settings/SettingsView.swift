//
//  SettingsView.swift
//  Feather
//
//  Created by samara on 10.04.2025.
//

import SwiftUI
import NimbleViews

// MARK: - View
struct SettingsView: View {
    @ObservedObject private var _updater = Updater.shared
    @AppStorage("feather.selectedCert") private var _storedSelectedCert: Int = 0
    @FetchRequest(
        entity: CertificatePair.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \CertificatePair.date, ascending: false)],
        animation: .snappy
    ) private var _certificates: FetchedResults<CertificatePair>
    
    private var selectedCertificate: CertificatePair? {
        guard
            _storedSelectedCert >= 0,
            _storedSelectedCert < _certificates.count
        else {
            return nil
        }
        return _certificates[_storedSelectedCert]
    }
    
    
	// MARK: Body
    var body: some View {
		NBNavigationView(.localized("Settings")) {
			Form {
				Section {
					NavigationLink(destination: AboutNyaView()) {
						FRIconCellView(
							title: KsignBetter.author,
							subtitle: .localized("Ksign Better • About & Credits"),
							iconUrl: KsignBetter.avatar
						)
					}
				}
				
				if let release = _updater.release {
					Section {
						NavigationLink(destination: UpdateView()) {
							Label {
								VStack(alignment: .leading, spacing: 2) {
									Text(.localized("Update Available")).fontWeight(.semibold)
									Text(verbatim: "Ksign \(release.version) (\(release.build))")
										.font(.footnote)
										.foregroundStyle(.secondary)
								}
							} icon: {
								Image(systemName: "arrow.down.circle.fill")
							}
						}
					}
				}
				
				NBSection(.localized("Look & Feel")) {
					NavigationLink(destination: AppearanceView()) {
						Label(.localized("Appearance & Themes"), systemImage: "paintbrush")
					}
					NavigationLink(destination: AppIconView()) {
						Label(.localized("App Icon"), systemImage: "app.badge")
					}
				}
                
                NBSection(.localized("Certificates")) {
                    if let cert = selectedCertificate {
                        CertificatesCellView(cert: cert)
                    } else {
                        Text(.localized("No Certificate"))
                            .font(.footnote)
                            .foregroundColor(.disabled())
                    }
                    if let cert = selectedCertificate, let expiration = cert.expiration, !CertExpiry.soon([cert]).isEmpty {
                        let warning: String = expiration < Date()
                            ? String.localized("This certificate has expired.")
                            : String.localized("This certificate expires %@.", arguments: expiration.formatted(.relative(presentation: .named)))
                        Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                    }
                    NavigationLink(destination: CertificatesView()) {
                        Label(.localized("Certificates"), systemImage: "signature")
                    }
                    NavigationLink(destination: CertWarningsView()) {
                        Label(.localized("Expiry Warnings"), systemImage: "bell.badge")
                    }
                } footer: {
                    Text(.localized("Add and manage certificates used for signing applications."))
                }
				
				NBSection(.localized("Signing & Installing")) {
					NavigationLink(destination: ConfigurationView()) {
                        Label(.localized("Signing Options"), systemImage: "gear")
                    }
					NavigationLink(destination: TweaksLibraryView()) {
                        Label(.localized("Tweaks Library"), systemImage: "puzzlepiece.extension")
                    }
					NavigationLink(destination: SigningHistoryView()) {
                        Label(.localized("Signing History"), systemImage: "clock.arrow.circlepath")
                    }
					NavigationLink(destination: InstallationView()) {
                        Label(.localized("Installation"), systemImage: "server.rack")
                    }
					NavigationLink(destination: ArchiveView()) {
                        Label(.localized("Archive & Extraction"), systemImage: "archivebox")
                    }
				}
				
				NBSection(.localized("App")) {
					NavigationLink(destination: AppFeaturesView()) {
                        Label(.localized("App Features"), systemImage: "sparkles")
                    }
                    NavigationLink(destination: UpdateView()) {
                        Label(.localized("Updates"), systemImage: "arrow.down.circle")
                    }
                    NavigationLink(destination: LogsView(manager: LogsManager.shared)) {
                        Label(.localized("Logs"), systemImage: "apple.terminal")
                    }
				}
				
				_directories()
                
                NBSection(.localized("Privacy")) {
                    NavigationLink(destination: AppLockView()) {
                        Label(String.localized("%@ Lock", arguments: AppLock.biometryName), systemImage: AppLock.biometryIcon)
                    }
                }
                
                NBSection(.localized("Data")) {
                    NavigationLink(destination: BackupView()) {
                        Label(.localized("Backup & Restore"), systemImage: "externaldrive")
                    }
                    NavigationLink(destination: AppDataView()) {
                        Label(.localized("App Data Backup"), systemImage: "square.stack.3d.up")
                    }
                    NavigationLink(destination: ResetView()) {
                        Label(.localized("Reset"), systemImage: "trash")
                    }
                } footer: {
                    Text(.localized("Reset the applications sources, certificates, apps, and general contents."))
                }
				
				Section {
					Button(.localized("GitHub Repository"), systemImage: "safari") {
						UIApplication.open(KsignBetter.repo)
					}
				}
            }
			.nbThemedBackground()
        }
    }
}

// MARK: - View extension
extension SettingsView {
	@ViewBuilder
	private func _directories() -> some View {
		NBSection(.localized("Files")) {
			Button(.localized("Open Documents"), systemImage: "folder") {
				UIApplication.open(URL.documentsDirectory.toSharedDocumentsURL()!)
			}
			Button(.localized("Open Archives"), systemImage: "folder") {
				UIApplication.open(FileManager.default.archives.toSharedDocumentsURL()!)
			}
		} footer: {
			Text(.localized("All of Ksign files except certificates are contained in the documents directory, here are some quick links to these."))
		}
	}
}
