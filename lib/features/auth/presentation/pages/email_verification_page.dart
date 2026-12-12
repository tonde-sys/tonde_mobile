import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Vérification de l'adresse e-mail après inscription.
///
/// Le backend n'a pas encore de route de vérification : l'écran est construit
/// et désactivé tant que `TONDE_FEATURE_EMAIL_VERIFICATION` est éteint.
/// Activer le repère le rend opérationnel.
class EmailVerificationPage extends ConsumerWidget {
  const EmailVerificationPage({super.key, required this.email});

  /// Adresse à vérifier, transmise par l'inscription.
  final String email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    void _confirm() {
      // La session est ouverte côté serveur depuis l'inscription ; la
      // confirmer adopte cette session, et le routeur observe la bascule
      // « non connecté → connecté » pour ramener à l'accueil.
      ref.read(authControllerProvider.notifier).completeVerification();
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.emailVerificationTitle)),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: EmailVerificationView(email: email, onVerified: _confirm),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contenu de vérification, réutilisé en page et à l'intérieur de l'inscription.
class EmailVerificationView extends ConsumerWidget {
  const EmailVerificationView({
    super.key,
    required this.email,
    required this.onVerified,
  });

  final String email;

  /// Appelé quand l'utilisateur confirme son adresse.
  final VoidCallback onVerified;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final features = ref.watch(authFeaturesProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.mark_email_read_outlined,
          size: 56,
          color: scheme.primary,
        ),
        const SizedBox(height: 20),
        Text(
          l10n.emailVerificationTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          features.emailVerification
              ? l10n.emailVerificationBody(email)
              : l10n.comingSoonEmailVerification,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 28),
        if (features.emailVerification)
          FilledButton(
            onPressed: onVerified,
            child: Text(l10n.emailVerificationCheck),
          )
        else
          AuthComingSoon(
            icon: Icons.mail_outline,
            message: l10n.featureComingSoon,
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => context.go(AppRoutes.login),
          child: Text(l10n.backToLogin),
        ),
      ],
    );
  }
}
