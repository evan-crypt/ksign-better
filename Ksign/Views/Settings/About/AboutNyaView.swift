//
//  AboutNyaView.swift
//  Ksign
//
//  Created by Nagata Asami on 23/5/25.
//

import SwiftUI
import NukeUI
import NimbleViews

enum KsignBetter {
	static let author = "EvanCrypt"
	static let github = "evan-crypt"
	static let repo = "https://github.com/evan-crypt/ksign-better"
	static let avatar = URL(string: "https://github.com/\(github).png")

	static let originalAuthor = "Nyasami"
	static let originalGithub = "nyasami"
	static let originalRepo = "https://github.com/nyasami/ksign"
	static let originalSponsors = "https://github.com/sponsors/nyasami"
}

// MARK: - View
struct AboutNyaView: View {
	// MARK: Body
	var body: some View {
		NBList(.localized("About")) {
			Section {
				_header()
			}
			.listRowBackground(EmptyView())

			NBSection(.localized("Ksign Better")) {
				_credit(name: KsignBetter.author, desc: .localized("Developer"), github: KsignBetter.github)
				Button(.localized("GitHub Repository"), systemImage: "chevron.left.forwardslash.chevron.right") {
					UIApplication.open(KsignBetter.repo)
				}
				Button(.localized("What's New"), systemImage: "sparkles") {
					_showWhatsNew()
				}
			}

			NBSection(.localized("Original Ksign")) {
				_credit(name: KsignBetter.originalAuthor, desc: .localized("Creator of Ksign"), github: KsignBetter.originalGithub)
				Button(.localized("Original Ksign on GitHub"), systemImage: "safari") {
					UIApplication.open(KsignBetter.originalRepo)
				}
				Button(.localized("Support the Original Developer"), systemImage: "heart") {
					UIApplication.open(KsignBetter.originalSponsors)
				}
				Button(.localized("Original Ksign Patch Notes"), systemImage: "doc.text") {
					_showOriginalNotes()
				}
			} footer: {
				Text(.localized("Ksign Better is built on Ksign by Nyasami. Thank you for making it!"))
			}

			NBSection(.localized("Acknowledgements")) {
				NavigationLink(destination: AboutView()) {
					Label(.localized("About the original Feather"), systemImage: "leaf")
				}
				Button(.localized("FilePickerFixer by VoidyWay (AGPL-3.0)"), systemImage: "doc.badge.gearshape") {
					UIApplication.open(FilePickerFix.sourceURL)
				}
			} footer: {
				Text(Bundle.main.bundleIdentifier ?? "")
			}
		}
	}

	@ViewBuilder
	private func _header() -> some View {
		VStack(spacing: 8) {
			LazyImage(url: KsignBetter.avatar) { state in
				if let image = state.image {
					image.resizable().scaledToFill()
				} else {
					Image(systemName: "person.crop.circle.fill")
						.resizable()
						.foregroundStyle(.secondary)
				}
			}
			.frame(width: 88, height: 88)
			.clipShape(Circle())
			.overlay(Circle().strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))

			Text(KsignBetter.author)
				.font(.largeTitle)
				.bold()
				.nbThemedText()

			Text(verbatim: "Ksign Better • \(Bundle.main.version) (\(Updater.build))")
				.font(.footnote)
				.foregroundStyle(.secondary)

			Button {
				UIApplication.open("https://github.com/\(KsignBetter.github)")
			} label: {
				Text(.localized("View on GitHub")).bg()
			}
			.font(.footnote)
			.padding(.top, 4)
		}
		.frame(maxWidth: .infinity)
	}

	private func _showWhatsNew() {
		UIAlertController.showAlertWithOk(
			title: .localized("What's New in Ksign Better"),
			message: .localized("- Built-in browser that keeps your logins\n- Wi-Fi transfer from a computer\n- Sign & Install All\n- App data backup\n- WireGuard loopback instead of LocalDevVPN\n- Update checks inside the app\n- Open IPAs and tweaks from any app\n- Pinned sources, and app sources in Get Info\n- ksign://sign links\n- New logo and app icons"),
			isCancel: true
		)
	}

	private func _showOriginalNotes() {
		UIAlertController.showAlertWithOk(
			title: .localized("From Nyasami"),
			message: .localized("This version introduces:\n\n- Optimization for iOS 26\n- Bulk installation support for multiple apps\n- idevice installation method\n- Custom injection path & support for injecting tweaks into App Extensions\n- Support for .bundle files as tweaks (copied directly into the app bundle)\n- rsd support\n- Fix empty display name handling in Info.plist\n- Fix URL scheme issues for Ksign\n- Fix codesigning errors on specific apps with unusual bundle structures\n- Localization updates for German, Russian, Arabic, and Vietnamese"),
			isCancel: true,
			thankYou: true
		)
	}
}

// MARK: - Extension: view
extension AboutNyaView {
	@ViewBuilder
	private func _credit(
		name: String?,
		desc: String?,
		github: String
	) -> some View {
		FRIconCellView(
			title: name ?? github,
			subtitle: desc ?? "",
			iconUrl: URL(string: "https://github.com/\(github).png")!,
			trailing: AnyView(
				Image(systemName: "arrow.up.right")
					.foregroundStyle(.secondary)
			)
		)
		.contentShape(Rectangle())
		.onTapGesture {
			if let url = URL(string: "https://github.com/\(github)") {
				UIApplication.shared.open(url)
			}
		}
	}
}
