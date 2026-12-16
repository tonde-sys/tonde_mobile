import 'package:flutter/material.dart';
import 'package:tonde/features/dashboard/presentation/pages/notifications_tab.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Page Notifications, poussée depuis la cloche de l'accueil.
///
/// Elle reprend exactement l'écran existant — le même historique, les mêmes
/// actions — en page complète : la cloche rouvre le centre des notifications
/// sans remettre un onglet Notifications dans la barre basse, que l'onglet
/// Rendez-vous occupe (lot B).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabNotifications),
        centerTitle: true,
        actions: const [NotificationCenterActions()],
      ),
      // La barre d'application consomme la zone du haut (le Scaffold retire
      // cette marge du corps) ; le SafeArea garde la zone du bas, comme
      // l'onglet avant lui.
      body: const SafeArea(child: NotificationCenterBody()),
    );
  }
}
