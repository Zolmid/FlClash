import AuthenticationServices
import Flutter
import UIKit
import WebKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var replayVisibility: ReplayVisibilityBridge?
  private var releaseExport: ReleaseExportBridge?
  private var passkeyBridge: AnyObject?
  private let glassAccessibility = GlassAccessibilityStream()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    ServiceChannel.register(with: engineBridge.applicationRegistrar.messenger())
    WebSessionBridge.register(engineBridge.applicationRegistrar.messenger())
    releaseExport = ReleaseExportBridge(engineBridge.applicationRegistrar.messenger())
    replayVisibility = ReplayVisibilityBridge(engineBridge.applicationRegistrar.messenger())
    if #available(iOS 16.0, *) {
      passkeyBridge = ZolnitPasskeyBridge(engineBridge.applicationRegistrar.messenger())
    }
    FlutterEventChannel(
      name: "com.zolmid.zolnit/glass_accessibility", binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setStreamHandler(glassAccessibility)
  }
}

private final class ReleaseExportBridge: NSObject, UIDocumentPickerDelegate {
  private let channel: FlutterMethodChannel
  private var pending: FlutterResult?

  init(_ messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "com.zolmid.zolnit/release_export", binaryMessenger: messenger
    )
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "save" else { result(FlutterMethodNotImplemented); return }
      guard let self, self.pending == nil, let path = call.arguments as? String else {
        result(FlutterError(code: "export_unavailable", message: nil, details: nil))
        return
      }
      let file = URL(fileURLWithPath: path).resolvingSymlinksInPath()
      let directory = file.deletingLastPathComponent()
      let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        .first?.resolvingSymlinksInPath()
      let temporary = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
      let parent = directory.deletingLastPathComponent().path
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      var current = scenes.first { $0.activationState == .foregroundActive }?
        .windows.first { $0.isKeyWindow }?.rootViewController
      while let presented = current?.presentedViewController { current = presented }
      guard directory.lastPathComponent.hasPrefix("zolnit-manual-"),
        parent == temporary.path || parent == cache?.path,
        (try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
        let presenter = current, !presenter.isBeingDismissed else {
        result(FlutterError(code: "export_unavailable", message: nil, details: nil))
        return
      }
      self.pending = result
      let picker = UIDocumentPickerViewController(forExporting: [file], asCopy: true)
      picker.delegate = self
      presenter.present(picker, animated: true)
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(!urls.isEmpty)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(false)
  }

  private func finish(_ saved: Bool) {
    let result = pending
    pending = nil
    result?(saved)
  }
}

@available(iOS 16.0, *)
private final class ZolnitPasskeyBridge: NSObject, ASAuthorizationControllerDelegate,
    ASAuthorizationControllerPresentationContextProviding {
  private let channel: FlutterMethodChannel
  private var controller: ASAuthorizationController?
  private var completion: FlutterResult?
  private weak var anchor: ASPresentationAnchor?
  private let relyingParty = "link.zolmid.com"

  init(_ messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.zolmid.zolnit/passkey", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(false); return }
      switch call.method {
      case "available": result(self.available)
      case "get": self.authorize(call.arguments, result)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private var available: Bool { Bundle.main.bundleIdentifier == "com.zolmid.zolnit" }

  private func authorize(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard available, completion == nil,
          let json = arguments as? String, json.utf8.count <= 8192,
          let options = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
          options["rpId"] as? String == relyingParty,
          options["userVerification"] as? String == "required",
          let value = options["challenge"] as? String, value.count == 43,
          let challenge = Data(base64Encoded: value.replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/") + "="),
          challenge.count == 32,
          let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .filter({ $0.activationState == .foregroundActive }).flatMap(\.windows)
            .first(where: \.isKeyWindow) else {
      result(FlutterError(code: "unavailable", message: nil, details: nil))
      return
    }
    let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: relyingParty)
    let request = provider.createCredentialAssertionRequest(challenge: challenge)
    request.userVerificationPreference = .required
    let authorization = ASAuthorizationController(authorizationRequests: [request])
    anchor = window
    completion = result
    controller = authorization
    authorization.delegate = self
    authorization.presentationContextProvider = self
    authorization.performRequests()
  }

  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
    anchor ?? ASPresentationAnchor()
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
    guard self.controller === controller else { return }
    guard let proof = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion else {
      finish(FlutterError(code: "unavailable", message: nil, details: nil))
      return
    }
    func encode(_ data: Data) -> String {
      data.base64EncodedString().replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
    let id = encode(proof.credentialID)
    let credential: [String: Any] = [
      "id": id, "rawId": id, "type": "public-key",
      "response": [
        "clientDataJSON": encode(proof.rawClientDataJSON),
        "authenticatorData": encode(proof.rawAuthenticatorData),
        "signature": encode(proof.signature),
        "userHandle": encode(proof.userID),
      ],
    ]
    guard let data = try? JSONSerialization.data(withJSONObject: credential) else {
      finish(FlutterError(code: "unavailable", message: nil, details: nil))
      return
    }
    finish(String(decoding: data, as: UTF8.self))
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
    guard self.controller === controller else { return }
    let cancelled = (error as? ASAuthorizationError)?.code == .canceled
    finish(FlutterError(code: cancelled ? "cancelled" : "unavailable", message: nil, details: nil))
  }

  private func finish(_ value: Any) {
    let result = completion
    completion = nil
    controller = nil
    anchor = nil
    result?(value)
  }
}

private final class GlassAccessibilityStream: NSObject, FlutterStreamHandler {
    private var observer: NSObjectProtocol?

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        _ = onCancel(withArguments: nil)
        events(UIAccessibility.isReduceTransparencyEnabled)
        observer = NotificationCenter.default.addObserver(
            forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification, object: nil, queue: .main
        ) { _ in events(UIAccessibility.isReduceTransparencyEnabled) }
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        return nil
    }

    deinit { _ = onCancel(withArguments: nil) }
}

private final class ReplayVisibilityBridge: NSObject {
  private let channel: FlutterMethodChannel
  private var armed = false

  init(_ messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.zolmid.zolnit/replay_visibility", binaryMessenger: messenger)
    super.init()
    NotificationCenter.default.addObserver(self, selector: #selector(revoke),
      name: UIApplication.willResignActiveNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(revoke),
      name: UIScene.willDeactivateNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(revoke),
      name: UIScreen.capturedDidChangeNotification, object: nil)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(false); return }
      guard call.method == "visible" else { result(FlutterMethodNotImplemented); return }
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        .filter { $0.activationState == .foregroundActive }
      guard UIApplication.shared.applicationState == .active, scenes.count == 1,
            let window = scenes[0].windows.first(where: { $0.isKeyWindow }),
            !window.screen.isCaptured,
            let controller = window.rootViewController as? FlutterViewController,
            controller.presentedViewController == nil else {
        self.armed = false
        result(false)
        return
      }
      self.armed = true
      result(true)
    }
  }

  @objc private func revoke() {
    guard armed else { return }
    armed = false
    channel.invokeMethod("revoke", arguments: nil)
  }

  deinit {
    channel.setMethodCallHandler(nil)
    NotificationCenter.default.removeObserver(self)
  }
}

private final class WebSessionBridge: NSObject, WKNavigationDelegate, UIAdaptivePresentationControllerDelegate {
  private static let shared = WebSessionBridge()
  private let landing = "https://link.zolmid.com/theme/ZolNit/app-login.html"
  private let destinations: Set<String> = ["/", "/#/dashboard", "/#/ticket", "/#/profile", "/theme/ZolNit/downloads.html"]
  private var controller: UIViewController?
  private var web: WKWebView?
  private var authenticatedTarget: String?
  private var grant: (String, String)?
  private var openResult: FlutterResult?
  private var timeout: DispatchWorkItem?

  static func register(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.zolmid.zolnit/web_session", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "close": shared.close(); result(true)
      case "open":
        guard let args = call.arguments as? [String: String], let code = args["code"],
          let destination = args["destination"],
          code.range(of: "^[A-Za-z0-9_-]{43}$", options: .regularExpression) != nil,
          shared.destinations.contains(destination), let presenter = shared.presenter() else {
          result(false); return
        }
        shared.close()
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: .zero, configuration: config)
        let vc = UIViewController()
        vc.view.backgroundColor = .systemBackground
        let close = UIButton(type: .system)
        close.setTitle("×", for: .normal)
        close.addTarget(shared, action: #selector(shared.close), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false
        web.translatesAutoresizingMaskIntoConstraints = false
        vc.view.addSubview(close)
        vc.view.addSubview(web)
        NSLayoutConstraint.activate([
          close.topAnchor.constraint(equalTo: vc.view.safeAreaLayoutGuide.topAnchor),
          close.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor, constant: -16),
          close.heightAnchor.constraint(equalToConstant: 44),
          web.topAnchor.constraint(equalTo: close.bottomAnchor),
          web.leadingAnchor.constraint(equalTo: vc.view.leadingAnchor),
          web.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor),
          web.bottomAnchor.constraint(equalTo: vc.view.bottomAnchor),
        ])
        shared.controller = vc
        shared.web = web
        shared.grant = (code, destination)
        shared.authenticatedTarget = ["/#/ticket", "/#/profile"].contains(destination)
          ? "https://link.zolmid.com" + destination : nil
        shared.openResult = result
        let timeout = DispatchWorkItem { [weak shared] in shared?.close() }
        shared.timeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 15, execute: timeout)
        web.navigationDelegate = shared
        presenter.present(vc, animated: true) {
          vc.presentationController?.delegate = shared
          web.load(URLRequest(url: URL(string: shared.landing)!))
        }
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private func presenter() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    var current = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }?.rootViewController
    while let next = current?.presentedViewController { current = next }
    return current
  }

  @objc private func close() {
    grant = nil
    authenticatedTarget = nil
    timeout?.cancel()
    timeout = nil
    let pending = openResult
    openResult = nil
    pending?(false)
    web?.stopLoading()
    web?.navigationDelegate = nil
    web = nil
    let old = controller
    controller = nil
    old?.dismiss(animated: true)
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { close() }

  private func isInstallLink(_ url: URL) -> Bool {
    let profile = "^/api/v1/zolnit/client/apple/profile/[A-Za-z0-9_-]{43}/zolnit-device-enrollment\\.mobileconfig$"
    let manifest = "^/api/v1/zolnit/client/apple/ota/[A-Za-z0-9_-]{43}/manifest\\.plist$"
    func validHTTPS(_ value: URL, _ pattern: String) -> Bool {
      guard value.scheme == "https", value.host == "link.zolmid.com", value.port == nil || value.port == 443,
        value.user == nil, value.password == nil, value.query == nil, value.fragment == nil else { return false }
      return value.path.range(of: pattern, options: .regularExpression) != nil
    }
    if validHTTPS(url, profile) { return true }
    let prefix = "itms-services://?action=download-manifest&url="
    let raw = url.absoluteString
    guard raw.hasPrefix(prefix), raw.count <= 1024 else { return false }
    let encoded = String(raw.dropFirst(prefix.count))
    guard !encoded.isEmpty, encoded.rangeOfCharacter(from: CharacterSet(charactersIn: "&# \n\r\t")) == nil,
      let decoded = encoded.removingPercentEncoding, let manifestURL = URL(string: decoded) else { return false }
    return validHTTPS(manifestURL, manifest)
  }

  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
               decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    guard let url = action.request.url else { decisionHandler(.cancel); return }
    if action.targetFrame?.isMainFrame == true && url.absoluteString != landing &&
      (grant != nil || (authenticatedTarget != nil && url.absoluteString != authenticatedTarget)) {
      decisionHandler(.cancel); close(); return
    }
    if webView.url?.absoluteString == "https://link.zolmid.com/theme/ZolNit/downloads.html",
      action.targetFrame?.isMainFrame == true, isInstallLink(url) {
      decisionHandler(.cancel)
      let alert = UIAlertController(title: "ZolNit", message: "Open the installation link in iOS?", preferredStyle: .alert)
      alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
      alert.addAction(UIAlertAction(title: "Open", style: .default) { _ in UIApplication.shared.open(url) })
      controller?.present(alert, animated: true)
      return
    }
    guard url.scheme == "https", url.host == "link.zolmid.com",
      url.port == nil || url.port == 443, url.user == nil, url.password == nil,
      action.targetFrame != nil else { decisionHandler(.cancel); return }
    decisionHandler(.allow)
  }

  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
    if webView === web && openResult != nil { close() }
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    guard webView === web, openResult != nil else { return }
    if let target = authenticatedTarget, grant == nil,
      webView.url?.absoluteString == target {
      webView.evaluateJavaScript("(function(){try{const s=JSON.parse(localStorage.getItem('VUE_NAIVE_ACCESS_TOKEN')||'null');return location.href==='\(target)' && typeof s?.value==='string' && /^Bearer [A-Za-z0-9_]{40,128}$/.test(s.value) && Number.isSafeInteger(s.expire) && s.expire>Date.now() && s.expire<=Date.now()+31*60*1000}catch(_){return false}})()") { [weak self, weak webView] valid, error in
        guard let self = self, webView === self.web, let result = self.openResult else { return }
        guard error == nil && (valid as? Bool) == true else { self.close(); return }
        self.authenticatedTarget = nil
        self.timeout?.cancel()
        self.timeout = nil
        self.openResult = nil
        result(true)
      }
      return
    }
    guard webView.url?.absoluteString == landing, let value = grant,
      let data = try? JSONSerialization.data(withJSONObject: [value.0, value.1]),
      let args = String(data: data, encoding: .utf8),
      let landingData = try? JSONSerialization.data(withJSONObject: [landing]),
      let landingArray = String(data: landingData, encoding: .utf8) else { return }
    grant = nil
    webView.evaluateJavaScript("(function(){if(window.top===window && window.location.href===\(landingArray)[0] && window.ZolNitWebSession && typeof window.ZolNitWebSession.accept==='function'){window.ZolNitWebSession.accept(...\(args));return true}return false})()") { [weak self, weak webView] value, error in
      guard let self = self, webView === self.web, let result = self.openResult else { return }
      if error != nil || (value as? Bool) != true { self.close(); return }
      if self.authenticatedTarget != nil { return }
      self.timeout?.cancel()
      self.timeout = nil
      self.openResult = nil
      result(true)
    }
  }
}
