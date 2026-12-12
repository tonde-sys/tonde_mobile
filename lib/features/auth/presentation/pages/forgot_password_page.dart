import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/presentation/auth_error_message.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/auth/presentation/email_validation.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// « Mot de passe oublié » : demande d'un lien de réinitialisation.
///
/// Le serveur répond la même chose que l'adresse ait un compte ou non : l'écran
/// de confirmation est donc formulé au conditionnel (« si un compte existe… »)
/// et n'affirme jamais qu'un e-mail est parti. Il mène ensuite à la saisie du
/// lien reçu, sans obliger à quitter l'application.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail});

  /// Adresse déjà saisie sur l'écran de connexion, pour ne pas la retaper.
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail ?? '',
  );
  bool _submitted = false;
  bool _sending = false;
  Object? _error;

  /// Adresse à laquelle le lien a été demandé ; null tant que rien n'est parti.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_submitted) {
      setState(() => _submitted = true);
    }
    if (_sending || !_formKey.currentState!.validate()) {
      return;
    }
    final email = _emailController.text.trim();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).requestPasswordReset(email: email);
      if (mounted) {
        setState(() => _sentTo = email);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final features = ref.watch(authFeaturesProvider);

    // Le backend n'a pas encore la route : l'écran est construit, mais il
    // dit que la fonction arrive au lieu de laisser un formulaire inutile.
    if (!features.passwordReset) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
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

    final sentTo = _sentTo;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AnimatedSwitcher(
                duration: TondeMotion.medium,
                child: sentTo == null
                    ? _buildRequest(context, l10n)
                    : _SentView(
                        key: const ValueKey('sent'),
                        email: sentTo,
                        onResend: () => setState(() => _sentTo = null),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequest(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        key: const ValueKey('request'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.lock_reset_rounded,
            size: 56,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.forgotPasswordIntro,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _send(),
            decoration: InputDecoration(
              labelText: l10n.emailLabel,
              prefixIcon: const Icon(Icons.alternate_email),
            ),
            validator: (value) => validateEmail(l10n, value),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            AuthErrorBanner(message: authErrorMessage(l10n, _error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: _sending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.forgotPasswordSend),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.push(AppRoutes.resetPassword),
            child: Text(l10n.forgotPasswordHaveLink),
          ),
        ],
      ),
    );
  }
}

/// Confirmation neutre, puis les deux suites possibles.
class _SentView extends StatelessWidget {
  const _SentView({super.key, required this.email, required this.onResend});

  final String email;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            size: 64,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.forgotPasswordSentTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.forgotPasswordSentBody(email),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.resetPassword),
            icon: const Icon(Icons.link_rounded),
            label: Text(l10n.forgotPasswordHaveLink),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onResend,
            child: Text(l10n.forgotPasswordResend),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: Text(l10n.backToLogin),
          ),
        ],
      ),
    );
  }
}
