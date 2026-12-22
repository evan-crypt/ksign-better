//
//  SignLink.swift
//  Ksign
//

import SwiftUI
import CoreData
import NimbleExtensions

/// Signs from any tab
@MainActor
final class SignLink {
	static let shared = SignLink()
	private(set) var isActive = false
	
	func sign(_ uuid: String) {
		let request: NSFetchRequest<Imported> = Imported.fetchRequest()
		request.predicate = NSPredicate(format: "uuid == %@", uuid)
		guard let app = try? Storage.shared.context.fetch(request).first else { return }
		isActive = true
		_present(SigningView(app: app, signAndInstall: true), style: .fullScreen)
	}
	
	func install() {
		guard isActive else { return }
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self.isActive = false }
		let request: NSFetchRequest<Signed> = Signed.fetchRequest()
		request.sortDescriptors = [NSSortDescriptor(keyPath: \Signed.date, ascending: false)]
		request.fetchLimit = 1
		guard let app = try? Storage.shared.context.fetch(request).first else { return }
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
			self._present(InstallPreviewView(app: app), style: .pageSheet)
		}
	}
	
	private func _present<V: View>(_ view: V, style: UIModalPresentationStyle, tries: Int = 6) {
		guard let top = UIApplication.topViewController() else { return }
		if top.isBeingDismissed || top is UIAlertController {
			guard tries > 0 else { return }
			DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
				self._present(view, style: style, tries: tries - 1)
			}
			return
		}
		let host = UIHostingController(
			rootView: view.environment(\.managedObjectContext, Storage.shared.context)
		)
		host.modalPresentationStyle = style
		if style == .pageSheet {
			host.sheetPresentationController?.detents = [.custom { _ in 200 }]
			host.sheetPresentationController?.prefersGrabberVisible = true
		}
		top.present(host, animated: true)
	}
}
