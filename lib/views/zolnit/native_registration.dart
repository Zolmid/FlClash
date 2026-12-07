import 'dart:async';

import 'package:fl_clash/common/context.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'brand.dart';
import 'glass.dart';
import 'turnstile.dart';

class ZolnitAccountVerification {
  const ZolnitAccountVerification({this.siteKey});

  final String? siteKey;

  static ZolnitAccountVerification? fromConfig(Json config) {
    final captcha = config['is_captcha'];
    final recaptcha = config['is_recaptcha'];
    if (captcha == 0 && (recaptcha == null || recaptcha == 0)) {
      return const ZolnitAccountVerification();
    }
    final key = config['turnstile_site_key'];
    if ((captcha == 1 || recaptcha == 1) &&
        config['captcha_type'] == 'turnstile' &&
        key is String &&
        RegExp(r'^[A-Za-z0-9_-]{10,100}$').hasMatch(key)) {
      return ZolnitAccountVerification(siteKey: key);
    }
    return null;
  }
}

class ZolnitRegistrationFields {
  const ZolnitRegistrationFields({
    required this.emailCode,
    required this.inviteRequired,
    required this.terms,
    this.verification = const ZolnitAccountVerification(),
  });

  final bool emailCode;
  final bool inviteRequired;
  final Uri terms;

  final ZolnitAccountVerification verification;

  static ZolnitRegistrationFields? fromConfig(Uri origin, Json config) {
    final verify = config['is_email_verify'];
    final invite = config['is_invite_force'];
    final termsAddress = config['tos_url'];
    final verification = ZolnitAccountVerification.fromConfig(config);
    if (verification == null ||
        (verify != 0 && verify != 1) ||
        (invite != 0 && invite != 1) ||
        termsAddress is! String ||
        termsAddress.trim().isEmpty) {
      return null;
    }
    final address = Uri.tryParse(termsAddress);
    if (address == null) return null;
    final terms = origin.resolveUri(address);
    if (terms.scheme != 'https' ||
        !terms.hasAuthority ||
        terms.origin != origin.origin ||
        terms.userInfo.isNotEmpty ||
        terms.path.isEmpty ||
        terms.path == '/') {
      return null;
    }
    return ZolnitRegistrationFields(
      emailCode: verify == 1,
      inviteRequired: invite == 1,
      terms: terms,
      verification: verification,
    );
  }
}

class ZolnitNativeAccountForm extends StatefulWidget {
  const ZolnitNativeAccountForm.registration({
    super.key,
    required this.session,
    required ZolnitRegistrationFields this.fields,
    this.verifyHuman = showZolnitTurnstile,
  }) : recoveryVerification = null;

  const ZolnitNativeAccountForm.recovery({
    super.key,
    required this.session,
    this.recoveryVerification = const ZolnitAccountVerification(),
    this.verifyHuman = showZolnitTurnstile,
  }) : fields = null;

  final ZolnitSessionController session;
  final ZolnitRegistrationFields? fields;
  final ZolnitAccountVerification? recoveryVerification;
  final ZolnitVerifyHuman verifyHuman;

  @override
  State<ZolnitNativeAccountForm> createState() =>
      _ZolnitNativeAccountFormState();
}

class _ZolnitNativeAccountFormState extends State<ZolnitNativeAccountForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _invite = TextEditingController();
  final _code = TextEditingController();
  late int _accountGeneration = widget.session.accountGeneration;
  bool _consent = false;
  bool _sending = false;
  bool _submitting = false;
  String? _sentTo;
  String? _failure;
  Timer? _resend;

  bool get _busy => _sending || _submitting;
  bool get _sameAccount =>
      mounted && widget.session.accountGeneration == _accountGeneration;
  String? get _siteKey =>
      (widget.fields?.verification ?? widget.recoveryVerification)?.siteKey;

  Future<String?> _challenge(String siteKey) async {
    FocusScope.of(context).unfocus();
    try {
      return await widget.verifyHuman(context, siteKey);
    } catch (_) {
      throw const ClientFailure('verification_unavailable');
    }
  }

  String get _address => _email.text.trim();
  bool get _validEmail =>
      _address.length <= 64 &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_address);

  Future<void> _sendCode() async {
    if (_busy ||
        _resend?.isActive == true ||
        widget.session.authenticated ||
        widget.session.accountGeneration != _accountGeneration) {
      return;
    }
    if (!_validEmail) {
      setState(() => _failure = 'invalid_email');
      return;
    }
    final address = _address;
    setState(() {
      _sending = true;
      _failure = null;
    });
    try {
      final siteKey = _siteKey;
      final token = siteKey == null ? null : await _challenge(siteKey);
      if (!_sameAccount || (siteKey != null && token == null)) return;
      if (await widget.session.api.sendEmailCode(
            address,
            turnstileToken: token,
          ) !=
          true) {
        throw const ClientFailure('invalid_response');
      }
      if (!mounted || widget.session.accountGeneration != _accountGeneration) {
        return;
      }
      _sentTo = address;
      _resend = Timer(const Duration(seconds: 60), () {
        if (mounted) setState(() {});
      });
    } on ClientFailure catch (error) {
      if (_sameAccount) _failure = error.code;
    } catch (_) {
      if (_sameAccount) _failure = 'network';
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _submit() async {
    final fields = widget.fields;
    if (_busy ||
        (fields != null && !_consent) ||
        widget.session.authenticated ||
        widget.session.accountGeneration != _accountGeneration ||
        _form.currentState?.validate() != true) {
      return;
    }
    setState(() {
      _submitting = true;
      _failure = null;
    });
    try {
      final siteKey = fields?.verification.siteKey;
      final token = siteKey == null ? null : await _challenge(siteKey);
      if (!_sameAccount || (siteKey != null && token == null)) return;
      final body = <String, dynamic>{
        'turnstile_token': ?token,
        'email': _address,
        'password': _password.text,
        if (fields == null || fields.emailCode) 'email_code': _code.text.trim(),
        if (fields != null && _invite.text.trim().isNotEmpty)
          'invite_code': _invite.text.trim(),
      };
      if (fields == null) {
        if (await widget.session.api.resetPassword(body) != true) {
          throw const ClientFailure('invalid_response');
        }
      } else {
        final register = widget.session.register(body);
        _accountGeneration = widget.session.accountGeneration;
        await register;
      }
      if (!mounted || widget.session.accountGeneration != _accountGeneration) {
        return;
      }
      if (fields == null || widget.session.authenticated) {
        Navigator.of(context).pop(true);
      } else {
        _failure = widget.session.failure ?? 'invalid_response';
      }
    } on ClientFailure catch (error) {
      if (mounted && widget.session.accountGeneration == _accountGeneration) {
        _failure = error.code;
      }
    } catch (_) {
      if (mounted && widget.session.accountGeneration == _accountGeneration) {
        _failure = 'network';
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _resend?.cancel();
    _email.dispose();
    _password.dispose();
    _invite.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final fields = widget.fields;
    return Scaffold(
      appBar: ZolnitAppBar(
        title: Text(
          fields == null ? text.zolnitForgotPassword : text.zolnitRegister,
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ZolnitAccessPanel(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _form,
                    child: AutofillGroup(
                      onDisposeAction: AutofillContextAction.cancel,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          TextFormField(
                            key: const ValueKey('zolnit-account-form-email'),
                            controller: _email,
                            enabled: !_busy,
                            decoration: InputDecoration(
                              labelText: text.zolnitEmail,
                            ),
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            validator: (_) =>
                                _validEmail ? null : text.zolnitEmailInvalid,
                          ),
                          if (fields == null || fields.emailCode) ...[
                            TextFormField(
                              key: const ValueKey('zolnit-account-form-code'),
                              controller: _code,
                              enabled: !_busy,
                              decoration: InputDecoration(
                                labelText: text.zolnitEmailVerificationCode,
                              ),
                              keyboardType: TextInputType.number,
                              autofillHints: const [AutofillHints.oneTimeCode],
                              validator: (value) =>
                                  RegExp(
                                    r'^\d{6}$',
                                  ).hasMatch(value?.trim() ?? '')
                                  ? null
                                  : text.zolnitEmailVerificationCode,
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: _busy || _resend?.isActive == true
                                    ? null
                                    : () => unawaited(_sendCode()),
                                child: Text(
                                  _resend?.isActive == true &&
                                          _sentTo == _address
                                      ? text.zolnitEmailCodeSent
                                      : text.zolnitSendEmailCode,
                                ),
                              ),
                            ),
                          ],
                          TextFormField(
                            key: const ValueKey('zolnit-account-form-password'),
                            controller: _password,
                            enabled: !_busy,
                            decoration: InputDecoration(
                              labelText: text.zolnitNewPassword,
                            ),
                            obscureText: true,
                            autofillHints: const [AutofillHints.newPassword],
                            validator: (value) => (value?.length ?? 0) < 8
                                ? text.zolnitPasswordTooShort
                                : null,
                          ),
                          if (fields != null) ...[
                            TextFormField(
                              controller: _invite,
                              enabled: !_busy,
                              decoration: InputDecoration(
                                labelText: text.zolnitInviteCode,
                              ),
                              validator: (value) =>
                                  fields.inviteRequired &&
                                      (value?.trim().isEmpty ?? true)
                                  ? text.zolnitInviteCode
                                  : null,
                            ),
                            CheckboxListTile(
                              value: _consent,
                              contentPadding: EdgeInsets.zero,
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(
                                      () => _consent = value == true,
                                    ),
                              title: Text(text.zolnitAcceptRegistrationTerms),
                            ),
                            TextButton(
                              onPressed: () => unawaited(
                                launchUrl(
                                  fields.terms,
                                  mode: LaunchMode.externalApplication,
                                ),
                              ),
                              child: Text(text.zolnitReadRegistrationTerms),
                            ),
                          ],
                          if (_failure == 'verification_unavailable')
                            Text(text.zolnitSecurityVerificationFailed)
                          else
                            ZolnitFailureMessage(
                              code: _failure,
                              serverMessage: widget.session.failureMessage,
                            ),
                          FilledButton(
                            onPressed: _busy || (fields != null && !_consent)
                                ? null
                                : () => unawaited(_submit()),
                            child: Text(
                              fields == null
                                  ? text.confirm
                                  : text.zolnitRegister,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
