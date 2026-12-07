import 'dart:async';

import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'brand.dart';
import 'glass.dart';
import 'passkey.dart';
import 'skin.dart';

class ZolnitLoginPage extends StatefulWidget {
  const ZolnitLoginPage({
    super.key,
    required this.session,
    required this.onSignedIn,
    required this.openWebsite,
    this.openRegistration,
    this.openRecovery,
    this.banner,
  });

  final ZolnitSessionController session;
  final Future<void> Function() onSignedIn;
  final VoidCallback openWebsite;
  final VoidCallback? openRegistration;
  final VoidCallback? openRecovery;
  final Widget? banner;

  @override
  State<ZolnitLoginPage> createState() => _ZolnitLoginPageState();
}

class _ZolnitLoginPageState extends State<ZolnitLoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _secondFactor = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _submitting = false;
  bool _passkeyAvailable = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPasskey());
  }

  Future<void> _loadPasskey() async {
    if (!await ZolnitPasskey.available() || !mounted) return;
    final available = await widget.session.api.appPasskeyAvailable();
    if (mounted && available) setState(() => _passkeyAvailable = true);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.clear();
    _password.dispose();
    _secondFactor.clear();
    _secondFactor.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() => _submit(
    () => widget.session.login(_email.text.trim(), _password.text),
    _password,
  );

  Future<void> _verify() => _submit(
    () => widget.session.verifyLoginSecondFactor(_secondFactor.text),
    _secondFactor,
  );

  Future<void> _passkey() => _submit(
    () => widget.session.loginWithPasskey(ZolnitPasskey.authorize),
    _password,
    validateForm: false,
  );

  Future<void> _submit(
    Future<void> Function() authenticate,
    TextEditingController secret, {
    bool validateForm = true,
  }) async {
    if (_submitting) return;
    if (validateForm && _form.currentState?.validate() != true) return;
    setState(() => _submitting = true);
    try {
      final login = authenticate();
      final generation = widget.session.accountGeneration;
      await login;
      if (mounted &&
          widget.session.authenticated &&
          widget.session.accountGeneration == generation) {
        await widget.onSignedIn();
      }
    } finally {
      if (mounted) {
        secret.clear();
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _restore() async {
    if (_submitting || widget.session.busy) return;
    setState(() => _submitting = true);
    try {
      await widget.session.restore();
      if (mounted && widget.session.authenticated) {
        await widget.onSignedIn();
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final session = widget.session;
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final busy = _submitting;
    final verifying = session.secondFactorRequired;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Row(
          children: [
            if (wide)
              const Expanded(
                key: ValueKey('zolnit-brand-panel'),
                child: ZolnitBrandRegion(),
              ),
            Expanded(
              child: SafeArea(
                minimum: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: skin.desktop ? 28 : 16,
                      vertical: skin.desktop ? 24 : 16,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ?widget.banner,
                          ZolnitAccessPanel(
                            padding: EdgeInsets.all(skin.desktop ? 30 : 20),
                            child: AutofillGroup(
                              key: ValueKey(verifying),
                              onDisposeAction: AutofillContextAction.cancel,
                              child: Form(
                                key: _form,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (!wide) ...[
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: ZolnitBrand(
                                          width: skin.desktop ? 227 : 180,
                                        ),
                                      ),
                                      const SizedBox(height: 28),
                                      Text(
                                        text.zolnitLoginEyebrow.toUpperCase(),
                                        style: AppTextStyle.caption2
                                            .of(context, emphasized: true)
                                            .copyWith(
                                              color: colors.accent,
                                              letterSpacing: 1.4,
                                            ),
                                      ),
                                      const SizedBox(height: 14),
                                    ],
                                    Text(
                                      verifying
                                          ? text.zolnitTwoStepVerification
                                          : text.zolnitWelcome,
                                      style:
                                          (skin.desktop
                                                  ? AppTextStyle.title1
                                                  : AppTextStyle.largeTitle)
                                              .of(context, emphasized: true),
                                    ),
                                    if (!verifying) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        text.zolnitLoginSubtitle,
                                        style: AppTextStyle.footnote
                                            .of(context)
                                            .copyWith(color: colors.muted),
                                      ),
                                    ],
                                    const SizedBox(height: 28),
                                    if (verifying)
                                      SecretTextFormField(
                                        key: const ValueKey(
                                          'zolnit-second-factor',
                                        ),
                                        controller: _secondFactor,
                                        enabled: !busy,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.oneTimeCode,
                                        ],
                                        decoration: InputDecoration(
                                          labelText:
                                              text.zolnitSecondFactorCode,
                                        ),
                                        validator: (value) {
                                          final length =
                                              value?.trim().length ?? 0;
                                          return length > 0 && length <= 32
                                              ? null
                                              : text.zolnitSecondFactorCode;
                                        },
                                        onFieldSubmitted: (_) => _verify(),
                                      )
                                    else ...[
                                      TextFormField(
                                        key: const ValueKey('zolnit-email'),
                                        controller: _email,
                                        enabled: !busy,
                                        autocorrect: false,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.username,
                                        ],
                                        onFieldSubmitted: (_) =>
                                            _passwordFocus.requestFocus(),
                                        decoration: InputDecoration(
                                          labelText: text.zolnitEmail,
                                        ),
                                        validator: (value) =>
                                            value?.trim().contains('@') == true
                                            ? null
                                            : text.zolnitEmailInvalid,
                                      ),
                                      const SizedBox(height: 16),
                                      SecretTextFormField(
                                        key: const ValueKey('zolnit-password'),
                                        controller: _password,
                                        focusNode: _passwordFocus,
                                        enabled: !busy,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.password,
                                        ],
                                        decoration: InputDecoration(
                                          labelText: text.password,
                                        ),
                                        validator: (value) =>
                                            (value?.length ?? 0) >= 8
                                            ? null
                                            : text.zolnitPasswordTooShort,
                                        onFieldSubmitted: (_) => _login(),
                                      ),
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerEnd,
                                        child: TextButton(
                                          onPressed:
                                              widget.openRecovery ??
                                              widget.openWebsite,
                                          child: Text(
                                            text.zolnitForgotPassword,
                                          ),
                                        ),
                                      ),
                                    ],
                                    ZolnitFailureMessage(
                                      code:
                                          !verifying &&
                                              session.failure ==
                                                  'unauthenticated' &&
                                              session.restoreState !=
                                                  ZolnitRestoreState.expired
                                          ? 'invalid_credentials'
                                          : session.failure,
                                      serverMessage: session.failureMessage,
                                    ),
                                    if (session.restoreState ==
                                        ZolnitRestoreState.offline)
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerEnd,
                                        child: TextButton(
                                          onPressed: busy ? null : _restore,
                                          child: Text(text.retry),
                                        ),
                                      ),
                                    const SizedBox(height: 16),
                                    FilledButton(
                                      key: const ValueKey('zolnit-sign-in'),
                                      onPressed: busy
                                          ? null
                                          : verifying
                                          ? _verify
                                          : _login,
                                      child: busy
                                          ? const SizedBox.square(
                                              dimension: 20,
                                              child: CommonCircleLoading(
                                                size: 20,
                                              ),
                                            )
                                          : Text(
                                              verifying
                                                  ? text.confirm
                                                  : text.zolnitSignIn,
                                            ),
                                    ),
                                    const SizedBox(height: 16),
                                    if (!verifying && _passkeyAvailable)
                                      OutlinedButton(
                                        key: const ValueKey('zolnit-passkey'),
                                        onPressed: busy ? null : _passkey,
                                        child: Text(
                                          text.zolnitSignInWithPasskey,
                                        ),
                                      ),
                                    if (verifying)
                                      TextButton(
                                        onPressed: busy
                                            ? null
                                            : () {
                                                _secondFactor.clear();
                                                setState(
                                                  session
                                                      .cancelLoginSecondFactor,
                                                );
                                              },
                                        child: Text(text.cancel),
                                      )
                                    else ...[
                                      Center(
                                        child: TextButton(
                                          onPressed:
                                              widget.openRegistration ??
                                              widget.openWebsite,
                                          child: Text(text.zolnitRegister),
                                        ),
                                      ),
                                      Text(
                                        text.zolnitRegistrationWebsiteHint,
                                        textAlign: TextAlign.center,
                                        style: AppTextStyle.caption1
                                            .of(context)
                                            .copyWith(color: colors.muted),
                                      ),
                                      TextButton(
                                        onPressed: widget.openWebsite,
                                        child: Text(text.zolnitWebsite),
                                      ),
                                    ],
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
              ),
            ),
          ],
        );
      },
    );
  }
}
