import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/core/settings/settings_providers.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/tonde_chevron.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/dashboard/presentation/widgets/profile_widgets.dart';
import 'package:tonde/features/dashboard/presentation/widgets/settings_sheets.dart';
import 'package:tonde/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:tonde/features/tickets/presentation/controllers/home_widget_driver.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Onglet Plus : accès au profil, préférences d'affichage et déconnexion.
///
/// Aucune donnée personnelle n'est affichée ici : la tuile de compte montre
/// l'avatar et un libellé générique (« Mon profil »), et les informations
/// (nom, e-mail, téléphone, rôle, organisation) s'ouvrent au clic sur la page
/// profil. C'est aussi ce qui rend l'onglet présentable sur un téléphone
/// partagé.
class MoreTab extends ConsumerWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BrandHeader(
            titleRegion: Text(
              l10n.tabMore,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 16),
          // ---- Compte : le détail vit sur la page profil ----
          _AccountTile(onTap: () => context.push(AppRoutes.profile)),
          const SizedBox(height: 24),

          // ---- Préférences d'affichage ----
          ProfileSectionTitle(text: l10n.moreSettings),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: Text(l10n.moreNotifications),
                  subtitle: Text(l10n.moreNotificationsSubtitle),
                  value: ref.watch(notificationsEnabledProvider),
                  onChanged: (value) => ref
                      .read(notificationsEnabledProvider.notifier)
                      .select(value),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_outlined),
                  title: Text(l10n.moreCallSound),
                  subtitle: Text(l10n.moreCallSoundSubtitle),
                  value: ref.watch(callSoundEnabledProvider),
                  onChanged: (value) => ref
                      .read(callSoundEnabledProvider.notifier)
                      .select(value),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.translate,
                  title: l10n.moreLanguage,
                  value: _localeName(context, l10n),
                  onTap: () => showLanguageSheet(context),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.brightness_6_outlined,
                  title: l10n.moreAppearance,
                  value: _themeName(ref.watch(themeModeProvider), l10n),
                  onTap: () => showThemeSheet(context),
                ),
                const Divider(height: 1),
                // L'entrée n'apparaît que là où elle mène quelque part : sur
                // iOS il n'y a pas de widget d'écran d'accueil Android, et
                // certains lanceurs refusent l'épinglage depuis une
                // application. Un bouton qui explique ensuite qu'il ne peut
                // rien faire est pire que pas de bouton.
                if (ref.watch(homeWidgetPinSupportedProvider).value ?? false) ...[
                  const _WidgetTile(),
                  const Divider(height: 1),
                ],
                _MenuTile(
                  icon: Icons.info_outline,
                  title: l10n.aboutTitle,
                  onTap: () => showAboutApp(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ---- Informations légales (pages publiques du backend) ----
          // Les URL sont construites à partir de la base API réellement
          // utilisée : un build pointant vers le serveur de test ouvre les
          // pages de ce serveur, pas celles de la production.
          ProfileSectionTitle(text: l10n.legalSection),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _MenuTile(
                  icon: Icons.privacy_tip_outlined,
                  title: l10n.legalPrivacy,
                  onTap: () => _openLegal(context, ref, '/legal/privacy'),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.description_outlined,
                  title: l10n.legalTerms,
                  onTap: () => _openLegal(context, ref, '/legal/terms'),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.gavel_outlined,
                  title: l10n.legalNotice,
                  onTap: () => _openLegal(context, ref, '/legal/notice'),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.balance_outlined,
                  title: l10n.legalLicenses,
                  onTap: () => _openLegal(context, ref, '/legal/licenses'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ---- Déconnexion et suppression définitive du compte ----
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.logout, color: colorScheme.error),
                  title: Text(
                    l10n.logout,
                    style: TextStyle(color: colorScheme.error),
                  ),
                  onTap: () async {
                    await ref.read(authControllerProvider.notifier).logout();
                    if (context.mounted) {
                      context.go(AppRoutes.login);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined,
                      color: colorScheme.error),
                  title: Text(
                    l10n.deleteAccount,
                    style: TextStyle(color: colorScheme.error),
                  ),
                  onTap: () => _confirmDeleteAccount(context, ref),
                ),
              ],
            ),
          ),

          // ---- Version et mode de compilation ----
          //
          // « L'application met du temps à s'ouvrir » a deux causes très
          // différentes : un vrai problème de démarrage, ou un APK de debug
          // installé à la place de la release — un build debug n'est pas
          // compilé en AOT et démarre plusieurs fois plus lentement. Cette
          // ligne permet de trancher en trois secondes, sans adb ni fichier
          // à comparer.
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Center(
              child: Text(
                'TONDE $kAppVersion · ${kReleaseMode ? 'release' : 'debug'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Langue réellement appliquée : la préférence si elle existe, sinon celle
  /// résolue par le système pour cette locale.
  String _localeName(BuildContext context, AppLocalizations l10n) {
    const names = <String, String>{
      'fr': 'Français',
      'rn': 'Kirundi',
      'en': 'English',
    };
    final code = Localizations.localeOf(context).languageCode;
    return names[code] ?? code.toUpperCase();
  }

  String _themeName(ThemeMode mode, AppLocalizations l10n) {
    return switch (mode) {
      ThemeMode.system => l10n.themeSystem,
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
    };
  }

  /// Ouvre une page légale dans le navigateur du téléphone.
  ///
  /// `launchUrl` peut échouer sans exception sur un appareil sans navigateur :
  /// le retour booléen est donc vérifié, sinon l'utilisateur croit qu'un appui
  /// n'a rien fait.
  Future<void> _openLegal(
    BuildContext context,
    WidgetRef ref,
    String path,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final uri = ref.read(appConfigProvider).legalUri(path);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      opened = false;
    }
    if (!opened && context.mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.legalOpenError)),
      );
    }
  }

  /// Suppression du compte : confirmation explicite et mot de passe saisi
  /// dans la foulée, comme l'exige `DELETE /auth/me` côté serveur. Les
  /// comptes de l'application sont créés par e-mail et mot de passe : le
  /// chemin OTP du serveur (comptes inscrits par SMS) n'est pas proposé ici.
  ///
  /// La fermeture de session n'est faite qu'après une réponse réussie : en cas
  /// de mot de passe erroné ou de réseau coupé, le compte reste intact.
  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    // Le contrôleur vit dans l'État du dialogue : le disposer ici casserait
    // le dernier frame de la animation de fermeture, encore en train de
    // reconstruire le TextField.
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(l10n: l10n, ref: ref),
    );

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountSuccess)),
      );
      context.go(AppRoutes.login);
    }
  }

  /// Le serveur répond en français ; on traduit les codes connus plutôt que
  /// d'afficher brut un message d'erreur étranger à la langue de l'interface.
  static String _deleteErrorLabel(AppLocalizations l10n, Object error) {
    final code = error is ApiException ? error.code : null;
    return switch (code) {
      'INVALID_PASSWORD' || 'PASSWORD_REQUIRED' =>
        l10n.deleteAccountBadPassword,
      // Compte inscrit par SMS, sans mot de passe : l'application ne sait pas
      // demander de code, l'assistance s'en charge.
      'OTP_REQUIRED' || 'NO_PHONE_ASSOCIATED' => l10n.deleteAccountNeedsSupport,
      _ => l10n.deleteAccountError(
          error is AppException ? error.message : error.toString(),
        ),
    };
  }
}

/// Dialogue de confirmation de suppression de compte.
///
/// Widget avec État dédié plutôt que `StatefulBuilder` : le contrôleur texte
/// doit être libéré avec le State du dialogue, une fois l'animation de sortie
/// terminée, et non dès que `showDialog` rend la main.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.l10n, required this.ref});

  final AppLocalizations l10n;
  final WidgetRef ref;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _secretController = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _secretController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    // Pas de `trim` : un mot de passe peut commencer ou finir par un espace.
    final password = _secretController.text;
    if (password.isEmpty) {
      setState(() => _error = widget.l10n.deleteAccountBadPassword);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.ref
          .read(authControllerProvider.notifier)
          .deleteAccount(password: password);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = MoreTab._deleteErrorLabel(widget.l10n, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;

    return AlertDialog(
      title: Text(l10n.deleteAccountConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.deleteAccountConfirmBody),
            const SizedBox(height: 16),
            TextField(
              controller: _secretController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_busy) _confirm();
              },
              decoration: InputDecoration(
                labelText: l10n.deleteAccountSecret,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _busy ? null : _confirm,
          child: Text(l10n.deleteAccountConfirm),
        ),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Un seul nœud pour les lecteurs d'écran : le bouton « Mon profil ».
    return Card(
      margin: EdgeInsets.zero,
      child: Semantics(
        button: true,
        label: l10n.profileTitle,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const ProfileAvatar(radius: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.profileTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.moreAccountSubtitle,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrée qui propose d'épingler le widget d'écran d'accueil.
///
/// Le lanceur ouvre sa propre boîte de dialogue : on ne peut ni savoir à
/// l'avance si l'utilisateur acceptera, ni repeindre le widget depuis ici. Le
/// message se contente donc de dire ce qui vient de se passer.
class _WidgetTile extends ConsumerWidget {
  const _WidgetTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // État réel du lanceur, pas une préférence enregistrée : le client peut
    // retirer le widget à la main, et l'entrée doit alors redevenir utile.
    final placed = ref.watch(homeWidgetPlacedProvider).value ?? false;

    return _MenuTile(
      icon: Icons.widgets_outlined,
      title: l10n.moreHomeWidget,
      value: placed ? l10n.moreHomeWidgetAdded : l10n.moreHomeWidgetSubtitle,
      onTap: () async {
        // Capturé avant l'attente : après, le contexte peut avoir été démonté.
        final messenger = ScaffoldMessenger.of(context);
        if (placed) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.homeWidgetAlreadyPlaced)),
          );
          return;
        }
        final requested = await ref
            .read(homeWidgetBridgeProvider)
            .requestPin();
        // Le lanceur vient peut-être d'épingler : on relit l'état réel au lieu
        // de le supposer, sinon l'entrée continuerait à proposer un ajout fait.
        ref.invalidate(homeWidgetPlacedProvider);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              requested ? l10n.homeWidgetPinConfirm : l10n.homeWidgetPinUnsupported,
            ),
          ),
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String title;

  /// Valeur courante affichée sous le libellé (langue, thème).
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: Icon(icon, color: colorScheme.primary),
      title: Text(title),
      subtitle: value == null ? null : Text(value!),
      trailing: const TondeChevron(),
      onTap: onTap,
    );
  }
}
