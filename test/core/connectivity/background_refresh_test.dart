import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/core/connectivity/background_refresh.dart';
import 'package:tonde/core/connectivity/connectivity_provider.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';

import '../../helpers/fakes.dart';

class _CountingTicketService extends FakeTicketService {
  _CountingTicketService() : super();

  int activeCalls = 0;

  @override
  Future<Ticket?> activeTicket() async {
    activeCalls++;
    return super.activeTicket();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StreamController<List<ConnectivityResult>> network;
  late _CountingTicketService tickets;
  late bool reachable;
  late ProviderContainer container;

  ProviderContainer buildContainer() {
    network = StreamController<List<ConnectivityResult>>.broadcast();
    tickets = _CountingTicketService();
    reachable = false;
    final built = ProviderContainer(
      overrides: [
        connectivityProvider.overrideWith((ref) => network.stream),
        ticketServiceProvider.overrideWithValue(tickets),
        backendProbeProvider.overrideWithValue(
          ({required Duration timeout}) async => reachable,
        ),
      ],
    );
    // Riverpod 3 libère un provider dès qu'il n'a plus d'auditeur : sans cet
    // écoute, le contrôleur serait détruit juste après le `read`.
    built.listen(backgroundRefreshProvider, (_, _) {});
    built.listen(activeTicketProvider, (_, _) {});
    return built;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 10));

  setUp(() async {
    container = buildContainer();
    // Laisse le temps au StreamProvider de s'abonner au contrôleur.
    await settle();
  });

  tearDown(() {
    network.close();
    container.dispose();
  });

  test('relit le ticket quand le backend redevient joignable', () async {
    // Coupure : l'écran garde le ticket local, sans le présenter comme frais.
    network.add(const [ConnectivityResult.none]);
    await settle();
    expect(container.read(activeTicketProvider).value, isNull);
    expect(tickets.activeCalls, 1);
    expect(container.read(backendReachableProvider), isFalse);

    // Le réseau revient et le serveur répond : on doit relire l'état serveur.
    reachable = true;
    network.add(const [ConnectivityResult.wifi]);
    await settle();

    expect(
      container.read(connectivityProvider).value,
      const [ConnectivityResult.wifi],
    );
    expect(container.read(backendReachableProvider), isTrue);
    expect(container.read(lastBackgroundRefreshProvider), isNotNull);
    // L'invalidation est asynchrone sous charge (les autres tests du suite
    // tournent dans le même isolat) : on relit explicitement pour mesurer le
    // nombre d'appels serveur, sans dépendre d'un délai de 10 ms.
    container.read(activeTicketProvider);
    expect(tickets.activeCalls, greaterThan(1));
  });

  test('ne relit rien tant que le serveur ne répond pas', () async {
    network.add(const [ConnectivityResult.none]);
    await settle();
    container.read(activeTicketProvider);
    await settle();
    expect(tickets.activeCalls, 1);

    // Le téléphone annonce du WiFi, mais le routeur n'a toujours pas internet.
    reachable = false;
    network.add(const [ConnectivityResult.wifi]);
    await settle();

    expect(container.read(backendReachableProvider), isFalse);
    expect(tickets.activeCalls, 1);
    expect(container.read(lastBackgroundRefreshProvider), isNull);
  });

  test('récupère même sans changement annoncé du réseau', () async {
    // Le routeur peut revenir alors que l'interface est restée « WiFi » :
    // aucun événement connectivity_plus n'est émis dans ce cas.
    network.add(const [ConnectivityResult.none]);
    await settle();
    container.read(activeTicketProvider);
    await settle();

    // Le réseau est annoncé, mais la sonde échoue encore.
    reachable = false;
    network.add(const [ConnectivityResult.wifi]);
    await settle();
    expect(tickets.activeCalls, 1);

    final controller = container.read(backgroundRefreshControllerProvider);
    reachable = true;
    await controller.check();

    expect(container.read(backendReachableProvider), isTrue);
    expect(container.read(lastBackgroundRefreshProvider), isNotNull);
    container.read(activeTicketProvider);
    expect(tickets.activeCalls, greaterThan(1));
  });

  test('deux événements rapprochés ne déclenchent qu une relecture', () async {
    network.add(const [ConnectivityResult.none]);
    await settle();
    container.read(activeTicketProvider);
    await settle();
    expect(tickets.activeCalls, 1);

    reachable = true;
    network.add(const [ConnectivityResult.wifi]);
    network.add(const [ConnectivityResult.mobile]);
    await settle();

    expect(tickets.activeCalls, 2);
  });
}
