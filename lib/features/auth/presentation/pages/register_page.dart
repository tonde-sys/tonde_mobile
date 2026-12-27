import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/features/auth/presentation/auth_error_message.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/auth/presentation/pages/email_verification_page.dart';
import 'package:tonde/features/auth/presentation/email_validation.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Page d'inscription : crée un compte et connecte l'utilisateur.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  /// Vrai après la première tentative d'envoi.
  ///
  /// Avant, aucune erreur ne s'affiche pendant la saisie : signaler « e-mail
  /// invalide » dès la première lettre serait agressif. Après, la validation
  /// suit la frappe — l'erreur disparaît dès que le champ est corrigé, sans
  /// devoir renvoyer le formulaire pour le savoir.
  bool _submitted = false;

  /// Notifier conservé dans un champ : Riverpod 3 interdit tout `ref.read`
  /// dans `dispose()` (même avant `super.dispose()`).
  AuthNotifier? _authNotifier;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _authNotifier ??= ref.read(authControllerProvider.notifier);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(authControllerProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    final authNotifier = _authNotifier;
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
    // Nettoie l'erreur une fois la page fermée : au retour sur l'écran de
    // connexion, l'ancienne erreur d'inscription ne doit pas y réapparaître.
    if (authNotifier != null) {
      Future<void>.microtask(authNotifier.clearError);
    }
  }

  void _clearServerError() {
    ref.read(authControllerProvider.notifier).clearError();
  }

  void _submit() {
    if (!_submitted) {
      setState(() => _submitted = true);
    }
    if (!_formKey.currentState!.validate()) {
      _clearServerError();
      return;
    }
    ref
        .read(authControllerProvider.notifier)
        .register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final authAsync = ref.watch(authControllerProvider);
    final features = ref.watch(authFeaturesProvider);
    final pendingEmail = ref.watch(pendingVerificationProvider);

    ref.listen(authControllerProvider, (previous, next) {
      // Passage de « pas de session » à « session ouverte », et pas le simple
      // rechargement d'une session déjà restaurée : l'inscription est le seul
      // moment où l'utilisateur part de la connexion.
      if (!mounted) {
        return;
      }
      if (previous?.value == null && next.value != null) {
        // Quand la vérification est activée, la session ne s'ouvre pas avant
        // la confirmation : c'est `completeVerification` qui la ouvre, et le
        // routeur qui rammène à l'accueil. Rien à faire ici.
        if (!features.emailVerification) {
          context.go(AppRoutes.home);
        }
      }
    });

    // Vérification d'adresse activée : l'inscription a ouvert la session
    // côté serveur, l'écran montre la confirmation avant de la laisser passer.
    if (pendingEmail != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: EmailVerificationView(
                  email: pendingEmail,
                  onVerified: () => ref
                      .read(authControllerProvider.notifier)
                      .completeVerification(),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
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
                      l10n.registerTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.registerSubtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _nameController,
                      onChanged: (_) => _clearServerError(),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.nameLabel,
                        prefixIcon: const Icon(Icons.badge_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.fieldRequired
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      onChanged: (_) => _clearServerError(),
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: l10n.emailLabel,
                        prefixIcon: const Icon(Icons.alternate_email),
                      ),
                      validator: (value) => validateEmail(l10n, value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      onChanged: (_) => _clearServerError(),
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: l10n.passwordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: l10n.passwordLabel,
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return l10n.fieldRequired;
                        }
                        // Le serveur refuse en dessous de 8 caractères. Le dire
                        // ici évite un aller-retour qui n'apprendrait rien de
                        // plus à l'utilisateur.
                        if (value.length < 8) {
                          return l10n.passwordTooShort;
                        }
                        return null;
                      },
                    ),
                    // La vérification d'e-mail n'est pas encore activée : on le
                    // dit, au lieu de laisser l'utilisateur s'attendre à un
                    // e-mail qui ne partira pas.
                    if (!features.emailVerification) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.center,
                        child: Text(
                          l10n.registerVerificationNote,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                    if (authAsync.hasError) ...[
                      const SizedBox(height: 16),
                      AuthErrorBanner(
                        message: authErrorMessage(l10n, authAsync.error),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: authAsync.isLoading ? null : _submit,
                      child: authAsync.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.registerButton),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l10n.haveAccount),
                        TextButton(
                          onPressed: () {
                            _clearServerError();
                            context.push(AppRoutes.login);
                          },
                          child: Text(l10n.loginLink),
                        ),
                      ],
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
