import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/layout/app_breakpoints.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
import 'package:tonde/features/dashboard/presentation/pages/assistance_tab.dart';
import 'package:tonde/features/dashboard/presentation/pages/home_tab.dart';
import 'package:tonde/features/dashboard/presentation/pages/more_tab.dart';
import 'package:tonde/features/dashboard/presentation/pages/rendezvous_tab.dart';
import 'package:tonde/features/dashboard/presentation/pages/tickets_tab.dart';
import 'package:tonde/features/dashboard/presentation/widgets/offline_banner.dart';
import 'package:tonde/features/dashboard/presentation/widgets/tonde_navigation_bar.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Coquille du tableau de bord.
///
/// Barre basse sur téléphone, rail latéral dès 600 dp : sur une tablette ou un
/// téléphone en paysage, une barre basse à cinq onglets occupe une hauteur
/// utile pour rien, alors que la largeur, elle, est disponible.
class DashboardShell extends ConsumerStatefulWidget {
  const DashboardShell({super.key});

  @override
  ConsumerState<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends ConsumerState<DashboardShell> {
  void _select(int index) =>
      ref.read(dashboardTabProvider.notifier).select(index);

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(dashboardTabProvider);
    final l10n = AppLocalizations.of(context);
    final useRail = AppBreakpoints.of(context).usesRail;

    final destinations = <TondeNavigationDestination>[
      TondeNavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home),
        label: l10n.tabHome,
      ),
      TondeNavigationDestination(
        icon: const Icon(Icons.confirmation_number_outlined),
        selectedIcon: const Icon(Icons.confirmation_number),
        label: l10n.tabTickets,
      ),
      TondeNavigationDestination(
        // L'ancien onglet Notifications laisse place au lot B : l'usager
        // retrouve ici ses rendez-vous réservés, comme il retrouvait avant
        // ses alertes.
        icon: const Icon(Icons.calendar_month_outlined),
        selectedIcon: const Icon(Icons.calendar_month),
        label: l10n.tabRendezvous,
      ),
      TondeNavigationDestination(
        icon: const Icon(Icons.headset_mic_outlined),
        selectedIcon: const Icon(Icons.headset_mic),
        label: l10n.tabAssistance,
      ),
      TondeNavigationDestination(
        icon: const Icon(Icons.menu),
        selectedIcon: const Icon(Icons.menu),
        label: l10n.tabMore,
      ),
    ];

    final content = IndexedStack(
      index: currentIndex,
      children: [
        // L'IndexedStack garde tous les onglets vivants : on coupe le Ticker
        // de la sphère du hero dès que l'accueil n'est plus affiché.
        TickerMode(
          enabled: currentIndex == 0,
          child: HomeTab(onAssistance: () => _select(3)),
        ),
        const TicketsTab(),
        const RendezvousTab(),
        const AssistanceTab(),
        const MoreTab(),
      ],
    );

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final destination in destinations)
                  NavigationRailDestination(
                    icon: destination.icon,
                    selectedIcon: destination.selectedIcon,
                    label: Text(destination.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: content),
                  // Placé sous le contenu : discret, et hors de la zone du
                  // bandeau système haut des différents onglets.
                  const OfflineBanner(),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: content,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OfflineBanner(),
          TondeNavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: _select,
            destinations: destinations,
          ),
        ],
      ),
    );
  }
}
