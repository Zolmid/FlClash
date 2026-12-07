import 'dart:async';

import 'package:fl_clash/common/context.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'brand.dart';
import 'glass.dart';

class ZolnitRegistrationFields {
  const ZolnitRegistrationFields({
    required this.emailCode,
    required this.inviteRequired,
    required this.terms,
  });

  final bool emailCode;
  final bool inviteRequired;
  final Uri terms;

  static ZolnitRegistrationFields? fromConfig(Uri origin, Json config) {
    final verify = config['is_email_verify'];
    final invite = config['is_invite_force'];
    final termsAddress = config['tos_url'];
    if (config['is_captcha'] != 0 ||
        (config['is_recaptcha'] != null && config['is_recaptcha'] != 0) ||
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
    );
  }
}

class ZolnitNativeRegistrationPage extends StatefulWidget {
  const ZolnitNativeRegistrationPage({
    super.key,
    required this.session,
    required this.fields,
  });

  final ZolnitSessionController session;
  final ZolnitRegistrationFields fields;

  @override
  State<ZolnitNativeRegistrationPage> createState() =>
      _ZolnitNativeRegistrationPageState();
}

class _ZolnitNativeRegistrationPageState
    extends State<ZolnitNativeRegistrationPage> {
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
      if (await widget.session.api.sendEmailCode(address) != true) {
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
      if (mounted) _failure = error.code;
    } catch (_) {
      if (mounted) _failure = 'network';
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _register() async {
    if (_busy ||
        !_consent ||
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
      final register = widget.session.register({
        'email': _address,
        'password': _password.text,
        if (_invite.text.trim().isNotEmpty) 'invite_code': _invite.text.trim(),
        if (widget.fields.emailCode) 'email_code': _code.text.trim(),
      });
      _accountGeneration = widget.session.accountGeneration;
      await register;
      if (!mounted || widget.session.accountGeneration != _accountGeneration) {
        return;
      }
      if (widget.session.authenticated) {
        Navigator.of(context).pop(true);
      } else {
        _failure = widget.session.failure ?? 'invalid_response';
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
    return Scaffold(
      appBar: ZolnitAppBar(title: Text(text.zolnitRegister)),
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
                          if (widget.fields.emailCode) ...[
                            TextFormField(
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
                          TextFormField(
                            controller: _invite,
                            enabled: !_busy,
                            decoration: InputDecoration(
                              labelText: text.zolnitInviteCode,
                            ),
                            validator: (value) =>
                                widget.fields.inviteRequired &&
                                    (value?.trim().isEmpty ?? true)
                                ? text.zolnitInviteCode
                                : null,
                          ),
                          CheckboxListTile(
                            value: _consent,
                            contentPadding: EdgeInsets.zero,
                            onChanged: _busy
                                ? null
                                : (value) =>
                                      setState(() => _consent = value == true),
                            title: Text(text.zolnitAcceptRegistrationTerms),
                          ),
                          TextButton(
                            onPressed: () => unawaited(
                              launchUrl(
                                widget.fields.terms,
                                mode: LaunchMode.externalApplication,
                              ),
                            ),
                            child: Text(text.zolnitReadRegistrationTerms),
                          ),
                          ZolnitFailureMessage(
                            code: _failure,
                            serverMessage: widget.session.failureMessage,
                          ),
                          FilledButton(
                            onPressed: !_consent || _busy
                                ? null
                                : () => unawaited(_register()),
                            child: Text(text.zolnitRegister),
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
