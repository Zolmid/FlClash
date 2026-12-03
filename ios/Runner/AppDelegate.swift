import Flutter
import UIKit
import WebKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var replayVisibility: ReplayVisibilityBridge?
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
    replayVisibility = ReplayVisibilityBridge(engineBridge.applicationRegistrar.messenger())
    FlutterEventChannel(
      name: "com.zolmid.zolnit/glass_accessibility", binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setStreamHandler(glassAccessibility)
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
