import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/auth_service.dart';
import 'package:tonde/features/auth/presentation/auth_error_message.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/auth/presentation/password_reset_input.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Choix d'un nouveau mot de passe à partir du lien reçu par e-mail.
///
/// Deux entrées : le lien ouvert directement (jeton dans l'adresse, champ déjà
/// rempli) ou le lien copié depuis la messagerie et collé ici. Dans les deux
/// cas l'utilisateur ne voit qu'une chose à faire : choisir son mot de passe.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key, this.initialToken});

  /// Jeton présent dans l'adresse ouverte (`?token=…`), s'il y en a un.
  final String? initialToken;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tokenController = TextEditingController(
    text: widget.initialToken ?? '',
  );
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _submitted = false;
  bool _saving = false;
  Object? _error;

  /// Le lien a été reçu par l'adresse : inutile de montrer le champ.
  late final bool _tokenFromLink =
      extractResetToken(widget.initialToken) != null;

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && mounted) {
      setState(() => _tokenController.text = text.trim());
    }
  }

  Future<void> _submit() async {
    if (!_submitted) {
      setState(() => _submitted = true);
    }
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }
    final token = extractResetToken(_tokenController.text);
    if (token == null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authServiceProvider)
          .resetPassword(token: token, newPassword: _passwordController.text);
      if (mounted) {
        context.go(AppRoutes.loginAfterReset);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final features = ref.watch(authFeaturesProvider);
    final error = _error;
    final tokenRejected = error is InvalidResetTokenException;

    // Sans la route backend, aucun jeton ne peut être validé : l'écran dit
    // que la fonction arrive plutôt que de laisser un formulaire inutile.
    if (!features.passwordReset) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.resetPasswordTitle)),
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
                      icon: Icons.lock_reset_rounded,
                      message: l10n.featureComingSoon,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.comingSoonPasswordReset,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetPasswordTitle)),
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
                    Text(
                      _tokenFromLink
                          ? l10n.resetPasswordIntroFromLink
                          : l10n.resetPasswordIntro,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_tokenFromLink && !tokenRejected)
                      _LinkDetected(label: l10n.resetLinkDetected)
                    else
                      TextFormField(
                        key: const ValueKey('reset-token'),
                        controller: _tokenController,
                        minLines: 1,
                        maxLines: 3,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.resetTokenLabel,
                          prefixIcon: const Icon(Icons.link_rounded),
                          suffixIcon: IconButton(
                            tooltip: l10n.resetPasteLink,
                            icon: const Icon(Icons.content_paste_rounded),
                            onPressed: _paste,
                          ),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return l10n.fieldRequired;
                          }
                          return extractResetToken(value) == null
                              ? l10n.resetTokenInvalidFormat
                              : null;
                        },
                      ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('reset-password'),
                      controller: _passwordController,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: l10n.newPasswordLabel,
                        helperText: l10n.newPasswordHelper,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: l10n.passwordLabel,
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (value) => validateNewPassword(l10n, value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('reset-confirm'),
                      controller: _confirmController,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: l10n.confirmPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (value) {
                        if ((value ?? '').isEmpty) {
                          return l10n.fieldRequired;
                        }
                        return value == _passwordController.text
                            ? null
                            : l10n.passwordsDoNotMatch;
                      },
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      AuthErrorBanner(message: _errorMessage(l10n, error)),
                      if (tokenRejected || error is PasswordNotSetException)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: () => context.go(
                              tokenRejected
                                  ? AppRoutes.forgotPassword
                                  : AppRoutes.login,
                            ),
                            child: Text(
                              tokenRejected
                                  ? l10n.resetRequestNewLink
                                  : l10n.backToLogin,
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.resetPasswordSubmit),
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

  static String _errorMessage(AppLocalizations l10n, Object error) {
    return switch (error) {
      InvalidResetTokenException() => l10n.resetTokenExpired,
      PasswordNotSetException() => l10n.resetPasswordNotSet,
      _ => authErrorMessage(l10n, error),
    };
  }
}

class _LinkDetected extends StatelessWidget {
  const _LinkDetected({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(TondeRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_outlined, color: scheme.onPrimaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
