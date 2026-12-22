//
//  BrowserModel.swift
//  Ksign
//

import SwiftUI
import WebKit
import Combine
import NimbleViews

@MainActor
final class BrowserModel: NSObject, ObservableObject {
	let web: WKWebView
	weak var downloads: IPADownloadManager?
	
	@Published var title = ""
	@Published var url: URL?
	@Published var progress = 0.0
	@Published var isLoading = false
	@Published var canGoBack = false
	@Published var canGoForward = false
	@Published var problem: String?
	@Published var notice: String?
	
	private var _bag: Set<AnyCancellable> = []
	private var _noticeId = 0
	private var _last: URL?
	
	override init() {
		let config = WKWebViewConfiguration()
		config.websiteDataStore = .default()
		config.allowsInlineMediaPlayback = true
		let version = UIDevice.current.systemVersion
		config.applicationNameForUserAgent = "Version/\(version) Mobile/15E148 Safari/604.1"
		web = WKWebView(frame: .zero, configuration: config)
		super.init()
		
		web.navigationDelegate = self
		web.uiDelegate = self
		web.allowsBackForwardNavigationGestures = true
		
		web.publisher(for: \.title).sink { [weak self] in self?.title = $0 ?? "" }.store(in: &_bag)
		web.publisher(for: \.url).sink { [weak self] in self?.url = $0 }.store(in: &_bag)
		web.publisher(for: \.estimatedProgress).sink { [weak self] in self?.progress = $0 }.store(in: &_bag)
		web.publisher(for: \.isLoading).sink { [weak self] in self?.isLoading = $0 }.store(in: &_bag)
		web.publisher(for: \.canGoBack).sink { [weak self] in self?.canGoBack = $0 }.store(in: &_bag)
		web.publisher(for: \.canGoForward).sink { [weak self] in self?.canGoForward = $0 }.store(in: &_bag)
	}
	
	func open(_ url: URL) {
		problem = nil
		self.url = url
		_last = url
		web.load(URLRequest(url: url))
	}
	
	func go(_ text: String) {
		let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !text.isEmpty else { return }
		if let url = Self.address(text) {
			if url.scheme == "itms-services" { _fetch(url) } else { open(url) }
			return
		}
		var search = URLComponents(string: "https://duckduckgo.com/")!
		search.queryItems = [URLQueryItem(name: "q", value: text)]
		if let url = search.url { open(url) }
	}
	
	static func address(_ text: String) -> URL? {
		let lower = text.lowercased()
		if lower.hasPrefix("http://") || lower.hasPrefix("https://") || lower.hasPrefix("itms-services://") {
			return URL(string: text)
		}
		guard !text.contains(" "), text.contains(".") || lower.hasPrefix("localhost") else { return nil }
		return URL(string: "https://\(text)")
	}
	
	func reload() {
		if web.url == nil, let _last { open(_last) } else { web.reload() }
	}
	
	func clearData(_ done: @escaping () -> Void) {
		let types = WKWebsiteDataStore.allWebsiteDataTypes()
		WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {
			DispatchQueue.main.async(execute: done)
		}
	}
	
	func show(_ text: String) {
		_noticeId += 1
		let id = _noticeId
		NBMotion.run(NBMotion.spring) { notice = text }
		DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
			guard let self, self._noticeId == id else { return }
			NBMotion.run(NBMotion.spring) { self.notice = nil }
		}
	}
	
	private func _fetch(_ url: URL) {
		downloads?.handleITMSServicesURL(url) { result in
			DispatchQueue.main.async { [weak self] in
				switch result {
				case .success(let name): self?.show(.localized("Downloading %@", arguments: name))
				case .failure(let error): self?._alert(error.localizedDescription)
				}
			}
		}
	}
	
	private func _alert(_ text: String) {
		UIAlertController.showAlertWithOk(title: .localized("Error"), message: text)
	}
	
	private func _take(_ download: WKDownload) {
		downloads?.add(download) { [weak self] name in
			self?.show(.localized("Downloading %@", arguments: name))
		}
	}
	
	private func _fail(_ error: Error) {
		let error = error as NSError
		// 102: became download
		if error.code == NSURLErrorCancelled || (error.domain == "WebKitErrorDomain" && error.code == 102) { return }
		problem = error.localizedDescription
	}
}

// MARK: - Navigation
extension BrowserModel: WKNavigationDelegate {
	func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
		guard let url = action.request.url, let scheme = url.scheme?.lowercased() else {
			decisionHandler(.allow)
			return
		}
		
		switch scheme {
		case "itms-services":
			_fetch(url)
			decisionHandler(.cancel)
		case "http", "https", "about", "data", "blob", "file":
			decisionHandler(action.shouldPerformDownload ? .download : .allow)
		default:
			if action.navigationType == .linkActivated { UIApplication.shared.open(url) }
			decisionHandler(.cancel)
		}
	}
	
	func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) {
		let response = navigationResponse.response
		let ext = response.url?.pathExtension.lowercased() ?? ""
		let isPage = response.mimeType?.contains("html") ?? false
		let header = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition") ?? ""
		let isFile = header.lowercased().hasPrefix("attachment") || (["ipa", "tipa"].contains(ext) && !isPage)
		decisionHandler(isFile || !navigationResponse.canShowMIMEType ? .download : .allow)
	}
	
	func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
		_take(download)
	}
	
	func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
		_take(download)
	}
	
	func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
		problem = nil
	}
	
	func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
		_fail(error)
	}
	
	func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
		_fail(error)
	}
	
	func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
		webView.reload()
	}
}

// MARK: - Dialogs
extension BrowserModel: WKUIDelegate {
	func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
		if action.request.url != nil { webView.load(action.request) }
		return nil
	}
	
	func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable () -> Void) {
		let ok = UIAlertAction(title: .localized("OK"), style: .default) { _ in completionHandler() }
		_ask(frame, message, [ok]) { completionHandler() }
	}
	
	func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (Bool) -> Void) {
		let no = UIAlertAction(title: .localized("Cancel"), style: .cancel) { _ in completionHandler(false) }
		let yes = UIAlertAction(title: .localized("OK"), style: .default) { _ in completionHandler(true) }
		_ask(frame, message, [no, yes]) { completionHandler(false) }
	}
	
	private func _ask(_ frame: WKFrameInfo, _ text: String, _ actions: [UIAlertAction], blocked: () -> Void) {
		guard let top = UIApplication.topViewController(), !(top is UIAlertController), !top.isBeingDismissed else {
			blocked()
			return
		}
		UIAlertController.showAlert(top, title: frame.securityOrigin.host, message: text, actions: actions)
	}
}

struct BrowserPage: UIViewRepresentable {
	let model: BrowserModel
	
	func makeUIView(context: Context) -> WKWebView { model.web }
	func updateUIView(_ view: WKWebView, context: Context) {}
}
