import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/ui/loading.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'motion.dart';

typedef ZolnitVerifyHuman =
    Future<String?> Function(BuildContext context, String siteKey);

final _document = Uri.https('link.zolmid.com', '/robots.txt');
const _desktopChannel = 'ZolnitVerification';
const _challengeLimit = Duration(minutes: 3);
const _frameHost = 'challenges.cloudflare.com';

bool _isChallengeDocument(String url) => Uri.tryParse(url) == _document;

/// Load a first-party plain-text document to give the official widget the same
/// HTTPS origin as the website. No website app or registration code is loaded.
String _script(String siteKey, String sender, {required bool dark}) =>
    '''
(() => {
  if (location.href !== ${jsonEncode(_document.toString())} ||
      document.contentType !== 'text/plain') return;
  const send = token => $sender;
  const root = document.createElement('div');
  document.body.replaceChildren(root);
  document.body.style.cssText =
    'margin:0;min-height:100vh;display:grid;place-items:center;background:${dark ? '#202427' : '#fafafa'}';
  const viewport = document.createElement('meta');
  viewport.name = 'viewport';
  viewport.content = 'width=device-width,initial-scale=1';
  document.head.append(viewport);
  const script = document.createElement('script');
  script.src = 'https://$_frameHost/turnstile/v0/api.js?render=explicit';
  script.onerror = () => send('');
  script.onload = () => {
    try {
      turnstile.render(root, {
        sitekey: ${jsonEncode(siteKey)},
        theme: ${jsonEncode(dark ? 'dark' : 'light')},
        size: innerWidth < 300 ? 'compact' : 'normal',
        'response-field': false,
        'error-callback': () => { send(''); return true; },
        'expired-callback': () => send(''),
        'timeout-callback': () => send(''),
        callback: send
      });
      send('ready');
    } catch (_) { send(''); }
  };
  document.head.append(script);
})()
''';

bool _validToken(String value) =>
    value.length > 10 &&
    value.length <= 2048 &&
    RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(value);

Future<String?> showZolnitTurnstile(
  BuildContext context,
  String siteKey,
) async {
  if (Platform.isWindows || Platform.isLinux) {
    final text = context.appLocalizations;
    return _desktopChallenge(
      siteKey,
      title: text.zolnitSecurityVerification,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
  }
  return showZolnitDialog<String>(
    context,
    (_) => _TurnstileDialog(siteKey: siteKey),
  );
}

Future<String?> _desktopChallenge(
  String siteKey, {
  required String title,
  required bool dark,
}) async {
  if (!await WebviewWindow.isWebviewAvailable()) {
    throw StateError('Verification webview unavailable');
  }
  final browser = await WebviewWindow.create(
    configuration: CreateConfiguration(
      windowWidth: 380,
      windowHeight: 230,
      title: title,
      titleBar: const TitleBarOptions(
        showNavigation: false,
        showReload: false,
        showHost: false,
      ),
    ),
  );
  final result = Completer<String?>();
  void finish(String? value) {
    if (!result.isCompleted) result.complete(value);
  }

  var injected = false;
  var failed = false;
  void fail() {
    failed = true;
    finish(null);
  }

  Future<void> inject() async {
    final state = browser.navigationState.value;
    if (injected || state.isLoading || !_isChallengeDocument(state.url ?? '')) {
      return;
    }
    injected = true;
    try {
      await browser.evaluateJavaScript(
        _script(
          siteKey,
          'window.desktopWebview.postMessage("$_desktopChannel", token)',
          dark: dark,
        ),
      );
    } catch (_) {
      fail();
    }
  }

  void onNavigation() => unawaited(inject());
  final errors = browser.onLoadError.listen((_) => fail());
  final deadline = Timer(_challengeLimit, fail);
  browser.navigationState.addListener(onNavigation);
  unawaited(browser.onClose.then((_) => finish(null)));
  try {
    browser.addJavaScriptMessageHandler(_desktopChannel, (message) {
      final value = message.data;
      if (message.origin != _document.origin ||
          message.url != _document ||
          value is! String) {
        return;
      }
      if (value.isEmpty) fail();
      if (_validToken(value)) finish(value);
    });
    await browser.setOnUrlRequestCallback(_isChallengeDocument);
    await browser.launch(_document.toString());
    final token = await result.future;
    if (failed) throw StateError('Security verification failed');
    return token;
  } finally {
    deadline.cancel();
    browser.navigationState.removeListener(onNavigation);
    browser.removeJavaScriptHandler(_desktopChannel);
    await errors.cancel();
    try {
      await browser.close();
    } catch (_) {}
  }
}

class _TurnstileDialog extends StatefulWidget {
  const _TurnstileDialog({required this.siteKey});

  final String siteKey;

  @override
  State<_TurnstileDialog> createState() => _TurnstileDialogState();
}

class _TurnstileDialogState extends State<_TurnstileDialog> {
  WebViewController? _controller;
  Timer? _deadline;
  bool _ready = false;
  bool _failed = false;
  int _attempt = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_attempt == 0) _load();
  }

  void _load() {
    final attempt = ++_attempt;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final random = Random.secure();
    final channel =
        'ZolnitVerification${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
    _deadline?.cancel();
    _controller = null;
    _ready = false;
    _failed = false;

    bool current() => mounted && attempt == _attempt && !_failed;
    void fail() {
      if (!current()) return;
      _deadline?.cancel();
      setState(() {
        _failed = true;
        _controller = null;
      });
    }

    _deadline = Timer(_challengeLimit, fail);
    Future<void> configure() async {
      try {
        final controller = WebViewController();
        await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
        final platform = controller.platform;
        if (platform is AndroidWebViewController) {
          final cookies = WebViewCookieManager().platform;
          if (cookies is AndroidWebViewCookieManager) {
            await cookies.setAcceptThirdPartyCookies(platform, true);
          }
        }
        await controller.addJavaScriptChannel(
          channel,
          onMessageReceived: (message) {
            if (!current()) return;
            final value = message.message;
            if (value == 'ready') {
              setState(() => _ready = true);
            } else if (_validToken(value)) {
              _deadline?.cancel();
              _attempt++;
              zolnitCloseDialog(context, value);
            } else if (value.isEmpty) {
              fail();
            }
          },
        );
        var injected = false;
        await controller.setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: (request) {
              final url = Uri.tryParse(request.url);
              final allowed = request.isMainFrame
                  ? _isChallengeDocument(request.url)
                  : url != null &&
                        ((url.scheme == 'https' && url.host == _frameHost) ||
                            request.url == 'about:blank' ||
                            request.url == 'about:srcdoc');
              return allowed
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            },
            onWebResourceError: (error) {
              if (error.isForMainFrame == true) fail();
            },
            onPageFinished: (url) async {
              if (!current() || !_isChallengeDocument(url) || injected) return;
              injected = true;
              try {
                await controller.runJavaScript(
                  _script(
                    widget.siteKey,
                    'window.$channel.postMessage(token)',
                    dark: dark,
                  ),
                );
              } catch (_) {
                fail();
              }
            },
          ),
        );
        if (!current()) return;
        setState(() => _controller = controller);
        await controller.loadRequest(_document);
      } catch (_) {
        fail();
      }
    }

    unawaited(configure());
  }

  @override
  void dispose() {
    _deadline?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final controller = _controller;
    return AlertDialog(
      title: Text(text.zolnitSecurityVerification),
      content: _failed
          ? Text(text.zolnitSecurityVerificationFailed)
          : SizedBox(
              width: 330,
              height: 155,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (controller != null) WebViewWidget(controller: controller),
                  if (!_ready)
                    const IgnorePointer(child: CommonCircleLoading(size: 24)),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => zolnitCloseDialog<String>(context),
          child: Text(text.cancel),
        ),
        if (_failed)
          FilledButton(
            onPressed: () => setState(_load),
            child: Text(text.retry),
          ),
      ],
    );
  }
}
