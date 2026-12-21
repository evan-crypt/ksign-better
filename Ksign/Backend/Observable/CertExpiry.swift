//
//  CertExpiry.swift
//  Ksign
//

import Foundation
import CoreData
import UserNotifications

enum CertExpiry {
	static let enabledKey = "Ksign.certWarnings"
	static let daysKey = "Ksign.certWarningDays"
	private static let _prefix = "ksign.cert."

	static var isEnabled: Bool {
		UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
	}

	static var days: Int {
		let value = UserDefaults.standard.integer(forKey: daysKey)
		return value > 0 ? value : 3
	}

	/// Certs expiring soon
	static func soon(_ certs: [CertificatePair]) -> [CertificatePair] {
		let limit = Date().addingTimeInterval(TimeInterval(days) * 86_400)
		return certs.filter { ($0.expiration ?? .distantFuture) <= limit }
	}

	static func requestAccess(_ completion: @escaping (Bool) -> Void) {
		UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
			DispatchQueue.main.async { completion(granted) }
		}
	}

	static func schedule() {
		let center = UNUserNotificationCenter.current()

		center.getPendingNotificationRequests { pending in
			let old = pending.map(\.identifier).filter { $0.hasPrefix(_prefix) }
			center.removePendingNotificationRequests(withIdentifiers: old)

			guard isEnabled else { return }

			center.getNotificationSettings { settings in
				guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

				DispatchQueue.main.async {
					let request: NSFetchRequest<CertificatePair> = CertificatePair.fetchRequest()
					let certs = (try? Storage.shared.context.fetch(request)) ?? []
					for cert in certs {
						_schedule(cert, center: center)
					}
				}
			}
		}
	}

	private static func _schedule(_ cert: CertificatePair, center: UNUserNotificationCenter) {
		guard let expiration = cert.expiration, let uuid = cert.uuid else { return }
		let name = cert.nickname ?? Storage.shared.getProvisionFileDecoded(for: cert)?.Name ?? .localized("Your certificate")

		let warnDate = expiration.addingTimeInterval(-TimeInterval(days) * 86_400)
		let items: [(Date, String, String)] = [
			(warnDate, "warn", .localized("%@ expires in %lld days. Re-sign your apps before then.", arguments: name, Int64(days))),
			(expiration, "expired", .localized("%@ has expired. Apps signed with it will stop opening.", arguments: name)),
		]

		for (date, kind, body) in items where date > Date() {
			let content = UNMutableNotificationContent()
			content.title = .localized("Certificate Expiring")
			content.body = body
			content.sound = .default

			let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
			let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
			center.add(UNNotificationRequest(identifier: "\(_prefix)\(uuid).\(kind)", content: content, trigger: trigger))
		}
	}
}
