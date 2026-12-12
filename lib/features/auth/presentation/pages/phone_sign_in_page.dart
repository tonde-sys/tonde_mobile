import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/features/auth/domain/auth_service.dart';
import 'package:tonde/features/auth/presentation/auth_error_message.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Connexion par code SMS : numéro, code, session.
///
/// Le backend a les deux routes (`POST /auth/register/phone` et
/// `POST /auth/verify-otp`), mais elles ne sont actives que sur un VPS :
/// l'entrée est désactivée tant que le repère `TONDE_FEATURE_PHONE_OTP` est
/// éteint. L'écran est complet — activer le repère le rend opérationnel.
class PhoneSignInPage extends ConsumerStatefulWidget {
  const PhoneSignInPage({super.key, this.initialPhone});

  /// Numéro déjà saisi sur l'écran de connexion, pour ne pas le retaper.
  final String? initialPhone;

  @override
  ConsumerState<PhoneSignInPage> createState() => _PhoneSignInPageState();
}

class _PhoneSignInPageState extends ConsumerState<PhoneSignInPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneController = TextEditingController(
    text: widget.initialPhone ?? '',
  );
  late final TextEditingController _otpController = TextEditingController();

  bool _submitted = false;
  bool _sendingCode = false;
  Object? _error;

  /// Numéro à vérifier, une fois le code demandé.
  String? _phone;

  Timer? _resendTimer;
  int _resendSeconds = 0;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = _resendSeconds - 1;
      if (left <= 0) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds = left);
    });
  }

  Future<void> _sendCode() async {
    if (!_submitted) {
      setState(() => _submitted = true);
    }
    if (_sendingCode || !_formKey.currentState!.validate()) {
      return;
    }
    final phone = _phoneController.text.trim();
    setState(() {
      _sendingCode = true;
      _error = null;
      _phone = null;
    });
    try {
      await ref.read(authServiceProvider).requestPhoneOtp(phone: phone);
      if (mounted) {
        setState(() => _phone = phone);
        _startCountdown(60);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted) {
        setState(() => _sendingCode = false);
      }
    }
  }

  Future<void> _verify() async {
    final phone = _phone;
    if (phone == null) {
      return;
    }
    final code = _otpController.text.trim();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    // L'erreur n'est pas relancée : `phoneSignIn` la stocke dans l'état du
    // contrôleur, que l'écran observe pour l'afficher. La session ouverte,
    // c'est l'écouteur qui rammène l'utilisateur à l'accueil.
    await ref
        .read(authControllerProvider.notifier)
        .phoneSignIn(phone: phone, otp: code);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final features = ref.watch(authFeaturesProvider);
    final sentTo = _phone;
    final authAsync = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (previous, next) {
      // Session ouverte : l'utilisateur est connecté.
      if (previous?.value == null && next.value != null) {
        context.go(AppRoutes.home);
        return;
      }
      // Code trop souvent demandé : on lance le décompte du renvoi.
      if (next.error is PhoneRateLimitedException &&
          previous?.error is! PhoneRateLimitedException) {
        _startCountdown(
          (next.error as PhoneRateLimitedException).retryAfterSeconds ?? 30,
        );
      }
    });

    // La fonction est désactivée : l'écran existe, mais il dit qu'elle arrive
    // au lieu de laisser l'utilisateur taper dans le vide.
    if (!features.phoneOtp) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.phoneSignInTitle)),
        body: SafeArea(
          top: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const AuthBrandHeader(),
                    const SizedBox(height: 20),
                    AuthComingSoon(
                      icon: Icons.sms_outlined,
                      message: l10n.featureComingSoon,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.comingSoonPhoneOtp,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.login),
                      child: Text(l10n.backToLogin),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // `_error` porte les échecs d'envoi du code ; l'erreur de vérification
    // vit dans l'état du contrôleur, observé ici.
    final error = _error ?? authAsync.error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.phoneSignInTitle)),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                autovalidateMode: _submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthBrandHeader(),
                    const SizedBox(height: 20),
                    Text(
                      l10n.phoneSignInSubtitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      enabled: sentTo == null,
                      onFieldSubmitted: sentTo == null
                          ? (_) => _sendCode()
                          : null,
                      decoration: InputDecoration(
                        labelText: l10n.phoneLabel,
                        prefixIcon: const Icon(Icons.phone_iphone),
                      ),
                      validator: (value) {
                        final digits =
                            (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                        if (digits.isEmpty) {
                          return l10n.fieldRequired;
                        }
                        // Le serveur exige un numéro valide (7 à 15 chiffres).
                        if (digits.length < 7 || digits.length > 15) {
                          return l10n.phoneInvalid;
                        }
                        return null;
                      },
                    ),
                    if (sentTo != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        l10n.otpRequestedTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.otpRequestedBody(sentTo),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (sentTo != null) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _otpController,
                        key: const ValueKey('otp'),
                        textInputAction: TextInputAction.done,
                        maxLength: 6,
                        onFieldSubmitted: (_) => _verify(),
                        decoration: InputDecoration(
                          labelText: l10n.otpLabel,
                          prefixIcon: const Icon(Icons.lock_outlined),
                          counterText: '',
                        ),
                        validator: (value) {
                          final digits =
                              (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                          if (digits.isEmpty) {
                            return l10n.fieldRequired;
                          }
                          return digits.length == 6 ? null : l10n.otpLengthInvalid;
                        },
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      AuthErrorBanner(
                        message: error is PhoneRateLimitedException
                            ? l10n.otpRateLimited(_resendSeconds.toString())
                            : authErrorMessage(l10n, error),
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (sentTo == null)
                      FilledButton(
                        onPressed: _sendingCode ? null : _sendCode,
                        child: _sendingCode
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              )
                            : Text(l10n.sendOtpButton),
                      )
                    else
                      FilledButton(
                        onPressed: authAsync.isLoading ? null : _verify,
                        child: authAsync.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              )
                            : Text(l10n.otpVerifyButton),
                      ),
                    if (sentTo != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: _resendSeconds > 0
                              ? null
                              : _sendCode,
                          child: Text(
                            _resendSeconds > 0
                                ? l10n.otpResendIn(
                                    _resendSeconds.toString())
                                : l10n.otpResend,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.login),
                      child: Text(l10n.backToLogin),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
