import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/features/auth/presentation/auth_error_message.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/auth/presentation/email_validation.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Page de connexion : adresse e-mail et mot de passe.
///
/// Les deux autres entrées (mot de passe oublié, connexion par SMS) sont
/// présentes mais désactivées tant que le backend n'a pas les routes : l'UI
/// dit « Bientôt disponible » au lieu d'effacer le lien, et il suffit d'activer
/// un repère pour que le même écran devienne opérationnel.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.passwordReset = false});

  /// Vrai juste après une réinitialisation : on le dit avant tout le reste,
  /// sinon l'utilisateur se demande si son nouveau mot de passe a été pris.
  final bool passwordReset;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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
        .login(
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

    ref.listen(authControllerProvider, (previous, next) {
      if (previous?.value == null && next.value != null) {
        context.go(AppRoutes.home);
      }
    });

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
                    const FadeSlideIn(child: AuthBrandHeader()),
                    if (widget.passwordReset) ...[
                      const SizedBox(height: 16),
                      AuthSuccessBanner(message: l10n.passwordResetDone),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      l10n.loginSubtitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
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
                      validator: (value) => value == null || value.isEmpty
                          ? l10n.fieldRequired
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: features.passwordReset
                          ? TextButton(
                              onPressed: () => context.push(
                                AppRoutes.forgotPasswordPath(
                                  email: _emailController.text.trim(),
                                ),
                              ),
                              child: Text(l10n.forgotPasswordLink),
                            )
                          : AuthDisabledAction(
                              label: l10n.forgotPasswordLink,
                              soonLabel: l10n.featureComingSoon,
                            ),
                    ),
                    if (authAsync.hasError) ...[
                      const SizedBox(height: 8),
                      AuthErrorBanner(
                        message: authErrorMessage(l10n, authAsync.error),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: authAsync.isLoading ? null : _submit,
                      child: authAsync.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.loginButton),
                    ),
                    const SizedBox(height: 20),
                    if (features.phoneOtp)
                      TextButton(
                        onPressed: () => context.push(
                          AppRoutes.phoneSignInPath(
                            phone: _emailController.text.trim(),
                          ),
                        ),
                        child: Text(l10n.phoneSignInTitle),
                      )
                    else
                      Align(
                        alignment: AlignmentDirectional.center,
                        child: AuthDisabledAction(
                          label: l10n.phoneSignInTitle,
                          soonLabel: l10n.featureComingSoon,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l10n.noAccount),
                        TextButton(
                          onPressed: () {
                            _clearServerError();
                            context.push(AppRoutes.register);
                          },
                          child: Text(l10n.registerLink),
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
