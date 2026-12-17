# Registre des décisions et arbitrages

Ce fichier empêche les agents de transformer les incohérences des anciens documents en choix techniques silencieux.

## Décisions de travail retenues

| Sujet | Règle de travail | Justification |
|---|---|---|
| Framework | Flutter / Dart | Décision constante dans les documents TONDE |
| State management | Riverpod uniquement | Guide d'initialisation et fichier d'orientation IA; l'architecture système cite BLoC, et la roadmap mentionne « Bloc/Riverpod » |
| Navigation | GoRouter | Guide d'initialisation et orientation IA |
| HTTP | Dio | Guide d'initialisation et orientation IA |
| Langues initiales | Français, Kirundi (`rn`), Anglais (`en`) | Documents produit et guide d'initialisation |
| Couleurs UI | Bleu `#2563EB`, slate `#1E293B` | Rapport UI/UX stratégique |
| Source de vérité métier | Backend | Architecture système |
| Ticket actif | Un seul globalement par utilisateur | Décision métier confirmée dans le contexte projet; toute validation backend reste nécessaire |

## Arbitrages à ne pas inventer

### Stockage offline : Hive ou Drift/SQLite
- Le guide d'initialisation et la roadmap citent Hive.
- Le document d'architecture système justifie Drift/SQLite.
- Ces choix ne doivent pas coexister dans le même projet sans besoin démontré.
- Règle temporaire : ne pas ajouter de base locale métier avant d'avoir défini les données à conserver, les besoins transactionnels et le protocole de synchronisation. Les tokens restent dans `flutter_secure_storage`.
- Décision à prendre avec Vizane avant la première feature offline persistante.

### Architecture de couches : Clean Architecture/BLoC ou Feature-First/Riverpod
- Le document d'architecture système mentionne Clean Architecture avec BLoC.
- Le guide d'initialisation et le fichier d'orientation IA indiquent Feature-First et Riverpod.
- Règle de travail : Feature-First + séparation data/domain/presentation pragmatique + Riverpod. Ne pas introduire BLoC.

### Authentification et périmètre MVP
- Les documents détaillent OTP SMS, email, OAuth et PIN, mais la roadmap 90 jours décrit un mobile MVP centré sur prise de ticket, suivi, notifications et offline.
- Ne pas construire tous les fournisseurs d'authentification sans contrat backend et validation du parcours pilote.
- Commencer par les contrats d'auth réellement exposés par le backend et le parcours choisi par le produit.

### Contrats API et WebSocket
- Les documents historiques présentent des exemples et des endpoints, mais ils ne prouvent pas que le backend actuel les expose.
- Source autoritaire : OpenAPI et documentation du backend actuel, validées par l'équipe backend.
- En l'absence de contrat, créer une interface de domaine et marquer l'intégration comme bloquée. Ne pas fabriquer de JSON d'exemple en production.

### Format d'erreur API
- Les documents ne sont pas parfaitement cohérents sur `error` et `detail`.
- Utiliser le schéma réellement exposé par le backend actuel. Ne pas figer un parser sur une hypothèse.

### Configuration d'environnement via `--dart-define`
- Contexte : l'architecture impose une base URL par environnement fournie par configuration non secrète, alors qu'aucun contrat backend n'existait au moment du Lot 2.
- Options étudiées : fichier `.env` avec dépendance tierce ; `--dart-define` natif ; valeurs codées en dur (rejetée : URLs dans le dépôt).
- Décision : `--dart-define` natif (`TONDE_ENVIRONMENT`, `TONDE_API_BASE_URL`, `TONDE_HTTP_LOGGING`), aucune dépendance, aucune valeur dans le dépôt. URL `https` obligatoire, `http` uniquement vers `localhost`/`127.0.0.1`.
- Conséquences : les valeurs sont figées à la compilation ; changer d'environnement exige une recompilation, acceptable pour le MVP.
- Date : 2026-11-09. Approbateur : à valider par Vizane.

### Stockage des tokens
- Contexte : les exigences de sécurité imposent de minimiser la persistance des secrets et de traiter proprement expiration/révocation.
- Options étudiées : persister access + refresh tokens dans le stockage sécurisé ; access token en mémoire uniquement et refresh token dans `flutter_secure_storage` (retenue).
- Décision : l'access token vit uniquement en mémoire ; seul le refresh token est persisté, dans `flutter_secure_storage` sous la clé `refresh_token`. Après redémarrage, la session est récupérée via le refresh token (mécanisme single-flight à implémenter).
- Conséquences : aucun access token sur disque ; un redémarrage impose un refresh, et tout échec définitif efface la session et ramène à l'état non authentifié.
- Date : 2026-11-09. Approbateur : exigence de sécurité du commanditaire.

### Phase 2, premier lot : découverte des organisations sans contrat backend
- Contexte : le master prompt exige de choisir avec Vizane une seule feature verticale pour la Phase 2 et de n'entamer l'intégration qu'après réception du contrat backend. Aucun contrat n'est encore fourni.
- Options étudiées : découverte des organisations ; session/auth ; tickets ; attendre le contrat sans rien coder.
- Décision : feature unique retenue — découverte des organisations (choix Vizane du 2026-11-09). En l'absence de contrat : entité minimale `Organization` (id, name) fondée sur les invariants documentés, interface `OrganizationRepository`, implémentation `BlockedOrganizationRepository` qui lève `IntegrationBlockedException`, et provider d'injection. Aucun endpoint, payload ou champ non documenté n'est introduit.
- Conséquences : la présentation et l'implémentation Dio viendront après réception du contrat (OpenAPI/documentation validée) ; toute évolution de l'entité suivra ce contrat.
- Date : 2026-11-09. Approbateur : Vizane.

## Processus de modification
Toute nouvelle décision doit être ajoutée ici avec : contexte, options étudiées, décision, conséquences, date et approbateur. Les décisions touchant invariants métier, sécurité, stack ou contrats inter-apps exigent validation de Vizane.

### Phase 2, démo : données fictives en mémoire sans contrat backend
- Contexte : le master prompt interdit les faux écrans, faux utilisateurs et faux endpoints, et impose d'attendre le contrat backend. Vizane a explicitement demandé le 2026-11-09 de ne plus attendre : « go pour la phase 2. n'attend pas le backend, utilise le mock, les donnees fictives. c'est un demo que nous allons presenter ».
- Options étudiées : rester bloqué sans écran ; inventer des endpoints HTTP (rejetée : viole l'interdiction d'inventer un contrat) ; données fictives en mémoire derrière l'interface de repository existante (retenue).
- Décision : dérogation approuvée par Vizane pour la démo. `MockOrganizationRepository` retourne des organisations et agences fictives entièrement en mémoire, sans aucun endpoint, payload, statut ou événement inventé. L'intégration réelle (Dio) reste à écrire dès réception du contrat backend ; le remplacement se fera uniquement au niveau du provider, sans toucher domaine ni présentation. Noms d'établissements volontairement fictifs (aucune institution réelle citée). Traductions kirundi toujours provisoires.
- Conséquences : les écrans de découverte sont démontrables sur téléphone ; le risque de « faux écran fonctionnel » est contenu (aucune donnée présentée comme réelle, aucune logique de ticket inventée). Le mock devra être retiré avant toute connexion au backend réel.
- Date : 2026-11-09. Approbateur : Vizane.

### Phase 2, démo : extension du mock au parcours de ticket
- Contexte : dans la même dérogation démo (2026-11-09), Vizane a demandé d'afficher à droite de chaque agence uniquement le nombre de personnes ayant déjà pris un ticket, puis de permettre de cliquer une agence pour prendre un ticket : « le design reste le meme mais a cote droit de chaque agence tu dois montre seulement les nombres des personnes qui ont deja pris le ticket, puis la personne peut cliquer dans une agence pour aller prendre un ticket ».
- Options étudiées : ne rien faire en attendant le contrat backend (rejetée : démo à présenter) ; inventer un endpoint de file d'attente (rejetée : interdiction d'inventer un contrat) ; étendre le mock en mémoire existant au domaine ticket (retenue).
- Décision : le mock en mémoire est étendu au parcours ticket, toujours sans endpoint, payload ou statut inventé. `Agency.waitingCount` (compteur de file, fourni par le mock) est affiché en badge à droite de chaque agence ; `MockTicketService` attribue un numéro de ticket fictif et simule en mémoire l'invariant « un seul ticket actif par utilisateur » (`TicketAlreadyActiveException`). L'UI affiche alors un écran de conflit qui renvoie vers le ticket actif — elle ne décide jamais elle-même, elle présente l'état simulé. Le point de remplacement reste le provider uniquement ; ce mock sera retiré avant toute connexion au backend réel (Phase 3, contrat validé requis).
- Conséquences : le parcours complet (compteurs → prise de ticket → ticket actif → conflit) est démontrable sur téléphone ; aucune donnée n'est présentée comme réelle et aucun contrat backend n'est prétendu. Le nombre de personnes en file viendra du backend réel dès que son contrat sera disponible.
- Date : 2026-11-09. Approbateur : Vizane.

### Phase 2, démo : extension du mock à l'authentification et au tableau de bord
- Contexte : Vizane a demandé (2026-11-09) des pages de connexion et d'inscription puis un tableau de bord conforme à sa maquette après connexion : « TU peux creer la page de connexion et de s'inscrire. puis quand on va se connecter on arriver sur un tableau de bord qui est comme ca… voici l'exemple du nom utilisateurs a utiliser : kanani jospin, mots de passe : 12345 ». Il a également demandé de ne pas compiler ce lot (compilation par ses soins ensuite).
- Options étudiées : attendre le contrat d'authentification backend (rejetée : démo à présenter) ; inventer un endpoint de login (rejetée : interdiction d'inventer un contrat) ; étendre le mock en mémoire au domaine auth (retenue).
- Décision : `MockAuthService` simule en mémoire une session utilisateur avec les identifiants de démonstration `jospin kanani` / `12345` (donnés par Vizane, corrigés par lui le 2026-11-10 : il avait d'abord écrit `kanani jospin`) ; l'inscription accepte tout compte non pris et ouvre une session. Aucun endpoint, payload, jeton ou mécanisme de sécurité n'est prétendu : ce service est un faux à usage strictement démonstratif, derrière l'interface `AuthService` existante. La porte d'authentification est réalisée côté client par une redirection GoRouter (`redirect` lisant `authControllerProvider`) : elle ne constitue pas une sécurité réelle et sera remplacée par le flux backend dès réception de son contrat (Phase 3). Les règles de file (position, ETA…) restent au backend : l'UI du tableau de bord affiche uniquement l'état du ticket actif ; l'estimation de temps vient du mock (`Ticket.estimatedMinutes`), jamais d'un calcul dans un widget.
- Conséquences : parcours démontrable complet (connexion → tableau de bord à 5 onglets → déconnexion) ; les identifiants de démo ne doivent jamais être présentés comme un vrai système d'authentification ; le mock sera retiré avant toute connexion au backend réel.
- Date : 2026-11-09. Approbateur : Vizane (demande explicite, validée en session).

### Lot 13, démo : sphère ASCII animée dans le hero et menu « Plus » réduit
- Contexte : Vizane a demandé (2026-11-11) de retirer les entrées « Mon profil » et « À propos » de l'onglet Plus pour ne laisser que « Se déconnecter », et d'afficher dans le hero de l'accueil la sphère ASCII animée décrite par sa spécification (projection orthographique, tri par profondeur, couleur violet→cyan).
- Options étudiées : reprendre la spécification à l'identique (sphère 300×300, opacité 0.5) — rejetée sur mobile car elle couvre 90 % d'une carte de 328 px et rend le titre illisible ; adapter taille et opacité au contexte mobile (retenue).
- Décision : `AnimatedSphereWidget` implémente l'algorithme de la spécification (grille phi/theta pas 0.15, rotations Y puis X, projection orthographique, `radius = min(w,h) * 0.52`, tri Z croissant, interpolation de couleur et d'opacité selon la profondeur). Deux écarts assumés : la sphère est rendue en 200×200 à l'opacité 0.55 (au lieu de 300×300 / 0.5) pour rester une décoration de coin sur un écran de 360 px ; les `TextPainter` sont précalculés par couple (caractère, palier de profondeur) au lieu d'être créés à chaque image, le rendu restant identique. L'animation est coupée quand l'onglet Accueil n'est plus affiché (`TickerMode`) et peut être figée globalement pour les tests (`AnimatedSphereWidget.animationsEnabled`), sans quoi `pumpAndSettle` ne retombe jamais au repos.
- Écarts de la spécification signalés, non corrigés d'office : la liste de caractères annoncée « 19 » n'en contient que 18 (index borné à la longueur réelle) ; la prose annonce le violet à l'avant alors que la formule d'interpolation « exacte » place le cyan à l'avant — c'est la formule qui est implémentée.
- Conséquences : le hero est animé en démo ; la décoration reste purement visuelle et sans impact sur les invariants métier. Le coût de rendu (~880 caractères par image) devra être mesuré sur appareil d'entrée de gamme ; le pas de la grille (0.15 → 0.20) est le levier prévu par la spécification.
- Date : 2026-11-11. Approbateur : à valider par Vizane.

### Lot 14, démo : écran de suivi temps réel de la file

- Contexte : Vizane a demandé (2026-11-13) l'écran cœur de l'expérience TONDE — suivi live du ticket (numéro appelé, rang, ETA, QR code, badges de statut) avec WebSocket et repli HTTP. Le bouton « Voir ma position » ne faisait jusqu'ici que rouvrir la page de l'agence.
- Contrainte : aucun contrat backend n'existe. `docs/DECISIONS.md` interdit de figer un parser sur une hypothèse et de fabriquer des payloads de production.
- Options étudiées : (a) implémenter directement le WebSocket contre l'URL fournie — rejetée, l'écran serait vide et non testable en démo ; (b) écran purement fictif — rejetée, aucun moteur réutilisable ; (c) interface de domaine + deux implémentations interchangeables derrière un point de bascule unique (retenue).
- Décision : la feature `tracking` expose `QueueTrackingService` (flux froid, un abonnement = une connexion). Deux implémentations :
  - `MockQueueTrackingService`, active tant qu'aucune base URL n'est fournie : rejoue une file qui avance d'une place toutes les 3 s, conserve sa progression par numéro de ticket, produit un QR de démonstration explicitement marqué `sig=DEMO`.
  - `WebSocketQueueTrackingService`, active dès que `TONDE_API_BASE_URL` est renseignée : ouvre `wss://<api>/ws/queue/{ticket}`, et bascule automatiquement sur un polling `GET /queue/{ticket}` toutes les 30 s en cas de rupture, en retentant le WebSocket tous les 4 cycles. La source (`Direct` / `Mode secours`) est affichée à l'utilisateur.
- Écarts assumés par rapport à la demande initiale :
  - L'URL fournie était `ws://api.tonde.app/...` ; le schéma est **dérivé** de la configuration (`https` → `wss`), pour ne jamais transmettre de jeton en clair. Un `ws://` littéral en production serait un défaut de sécurité.
  - Le QR code n'est **jamais signé par le mobile** : il affiche la charge utile reçue du backend. En démo, `MockQueueTrackingService` fabrique un payload marqué `DEMO`, qui ne doit pas être accepté par un guichet.
  - Les chemins `/ws/queue/{ticket}` et `/queue/{ticket}` restent **provisoires** et isolés dans `WebSocketQueueTrackingService` : c'est le seul fichier à ajuster à réception du contrat.
- Conséquences : deux dépendances ajoutées (`web_socket_channel` 3.0.3, `qr_flutter` 4.1.0). `Ticket` devient un objet-valeur (`==`/`hashCode`) car il sert de clé de famille Riverpod. Le badge « Appelé » pulse ; comme la sphère du hero, son animation est figée dans `test/flutter_test_config.dart` pour que `pumpAndSettle` aboutisse.
- Date : 2026-11-13. Approbateur : à valider par Vizane.

### Lot 15, démo : stratégie hors ligne (cache local + bandeau)

- Contexte : Vizane a demandé (2026-11-13) que l'application ne montre **jamais** d'écran d'erreur réseau pour une action critique, affiche un indicateur discret quand le réseau manque, et conserve le ticket actif, l'historique et les agences en local pour une consultation sans 3G/4G.
- Contrainte : le backend n'existe toujours pas. `docs/DECISIONS.md` interdit d'inventer un contrat ; le cache doit donc être un décorateur autour des services actuels, remplaçable sans toucher à l'UI.
- Options étudiées :
  - `shared_preferences` — rejetée : stockage clé/valeur plat, inadapté à des documents structurés et sans lecture partielle.
  - Isar — rejetée : bibliothèque native + génération de code + poids de build pour trois documents de quelques centaines d'octets.
  - Hive avec des valeurs JSON encodées en chaînes — retenue : persistance disque réelle, aucun adaptateur généré, format inspectable, migration de schéma sans régénération.
- Décision :
  - `core/offline/local_cache.dart` expose `LocalCache` (écriture/lecture de documents JSON) avec deux implémentations : `HiveLocalCache` (une boîte `tonde_cache`) et `MemoryLocalCache` (tests et aperçus). `main()` ouvre le cache **avant** le premier écran et surcharge `localCacheProvider` ; si l'ouverture échoue, l'incident est remonté via `FlutterError.reportError` et l'application démarre sur le cache mémoire plutôt que de refuser de se lancer.
  - `CachedTicketService` et `CachedOrganizationRepository` enveloppent les services existants. Règle unique : le réseau fait foi **quand il répond**, le cache prend le relais sinon. Un ticket pris hors ligne est enregistré localement avec un numéro préfixé `L-` et le drapeau `pendingSync`, puis rejoué automatiquement au retour du réseau (`TicketNotifier` écoute `isOnlineProvider`).
  - Interface : bandeau fin au-dessus de la barre de navigation, en trois états (réseau absent / action en attente / rien). Volontairement ambre et non rouge : ce n'est pas une erreur, c'est un mode de fonctionnement.
- Écarts assumés par rapport à la demande :
  - **L'historique n'est pas mis en cache** : l'application n'a encore aucun modèle d'historique ni écran associé. Cacher une liste que personne ne lit aurait été du code mort ; le point reste ouvert et sera traité avec le contrat backend.
  - **Un ticket pris hors ligne n'est pas un vrai ticket** : il porte un numéro `L-` local qui ne doit jamais être présenté au guichet, et son suivi temps réel est remplacé par un écran d'attente de synchronisation (ouvrir le WebSocket sur un numéro inconnu du serveur produirait précisément l'erreur réseau que l'exigence interdit).
  - **La connectivité est optimiste au démarrage** : tant que la première mesure n'est pas arrivée, l'application se considère en ligne. L'inverse afficherait un bandeau hors ligne pendant la restauration de session, pour un réseau simplement pas encore testé.
  - **Le mock de tickets simule désormais un serveur qui se souvient.** Il conservait son ticket en mémoire : au redémarrage avec réseau, il répondait « aucun ticket actif », le mobile effaçait donc son cache, et le ticket disparaissait. `MockTicketService` accepte maintenant un `LocalCache` et persiste son état sous une clé distincte (`mock.activeTicket`) de celle du cache d'affichage (`ticket.active`) : les deux couches restent séparées, comme le seront le backend et le cache réel.
  - **La session de démonstration est désormais persistée.** Le mock d'authentification conservait la session en mémoire uniquement (décision du 2026-11-09) : après une relance, l'utilisateur retombait sur l'écran de connexion et ne pouvait plus voir son ticket, ce qui vidait l'exigence hors ligne de son sens. `MockAuthService` accepte maintenant un `LocalCache` et restaure le profil sous la clé `session.user` ; la déconnexion efface cette clé. Sans cache injecté (tests, aperçus), le comportement en mémoire est inchangé. Le flux backend réel gardera son propre mécanisme (refresh token dans `flutter_secure_storage`), qui n'est pas modifié.
  - **Le cache n'est pas chiffré.** Il ne contient ni jeton ni mot de passe (ils restent dans `flutter_secure_storage`), seulement le ticket actif et le catalogue des agences. À revoir si le backend renvoie des champs sensibles.
- Conséquences : deux dépendances ajoutées (`hive` 2.2.3, `hive_flutter` 1.1.0). `Ticket` porte `pendingSync`, qui entre dans l'égalité par valeur : un ticket en attente et sa version confirmée sont deux objets distincts, donc deux abonnements de suivi distincts — c'est voulu. Une entrée de cache illisible est traitée comme absente, jamais comme une erreur bloquante.
- Date : 2026-11-13. Approbateur : à valider par Vizane.

### Lot 16, démo : page profil accessible et préférences d'affichage

- Contexte : depuis le Lot 13, l'onglet Plus ne contenait plus que « Se déconnecter » et les informations du compte n'étaient plus atteignables. Vizane a demandé (2026-11-13) de rendre le profil accessible et d'ajouter le choix de la langue et du thème pour la démo.
- Contrainte : le kirundi (`rn`) n'est couvert ni par `GlobalMaterialLocalizations` ni par `GlobalCupertinoLocalizations`. Choisir cette langue sans délégué dédié fait lever une exception à la première feuille modale ou boîte de dialogue.
- Options étudiées :
  - garder les informations du compte dans l'onglet Plus — rejetée : l'onglet doit rester un menu de réglages, pas une fiche ;
  - écrire un jeu complet de libellés Material en kirundi — rejetée : des centaines de chaînes hors périmètre, sans relecteur linguistique ;
  - réutiliser les libellés Material/Cupertino français pour `rn` — retenue : le français est langue d'administration au Burundi, et les textes métier de l'application restent en kirundi ;
  - persister les préférences côté serveur — rejetée : ce sont des préférences d'appareil, elles doivent s'appliquer sans réseau et avant toute session.
- Décision :
  - `MoreTab` devient un menu : tuile de compte réduite à l'icône de l'utilisateur (aucun nom, aucun `@username` affiché), section « Préférences » (langue, apparence, à propos), puis déconnexion. Un clic sur l'icône ouvre `/profil`, qui porte toutes les informations (nom, `@username`, e-mail, téléphone, rôle, organisation). L'onglet Plus ne montre donc aucune donnée personnelle, ce qui le rend présentable sur un téléphone partagé ; la tuile reste annoncée « Mon profil » aux lecteurs d'écran via `Semantics`.
  - `core/settings/settings_providers.dart` : `themeModeProvider` et `localeProvider`, persistés dans le cache local (`settings.theme`, `settings.locale`) et non dans le stockage sécurisé — ce ne sont pas des secrets. La restauration est asynchrone : le premier rendu part du thème et de la langue du système, puis la préférence s'applique. `locale == null` signifie « suivre le téléphone ».
  - `settings_sheets.dart` : feuilles modales de choix (langue, thème) et fenêtre « À propos ». Les langues sont nommées dans leur propre langue (endonymes) pour rester reconnaissables quelle que soit la langue courante. La feuille de langue propose « Système » en plus de fr/rn/en : sans cette entrée, un choix explicite serait définitif.
  - `app/l10n/kirundi_localizations.dart` : deux délégués qui délèguent aux implémentations françaises pour `rn`.
- Écarts assumés :
  - « À propos » est une boîte de dialogue Material (`showAboutDialog`), pas une page : elle donne version, description et accès aux licences, sans nouvel écran à maintenir.
  - Le libellé de la langue affiché dans le menu est celui réellement appliqué (préférence ou résolution système), pas la valeur brute du provider.
  - La préférence de langue ne modifie pas `supportedLocales` : fr, rn et en restent les seules langues de l'application.
- Conséquences : aucune dépendance ajoutée (`flutter_localizations` était déjà déclarée). Le kirundi hérite des libellés Material/Cupertino français, ce qui est visible dans les feuilles et dialogues ; à remplacer par une traduction kirundi dédiée si un relecteur est disponible. Les tests couvrent la navigation vers le profil, le changement de langue (y compris retour au système), le changement de thème et la restauration après redémarrage. Défaut d'affichage connu : sur une largeur de 360 dp, le libellé « Notifications » de la barre de navigation passe sur deux lignes.
- Date : 2026-11-13. Approbateur : à valider par Vizane.

### Lot UX-D2a : local d'abord (« comme WhatsApp ») et détail du ticket = pass

- Contexte : demande produit du 2026-12-06. Deux priorités affichées : **latence perçue sous 100 ms** et **accès total sans connexion**, sur le modèle de WhatsApp — l'application garde en permanence l'état courant sur le téléphone et s'affiche depuis cette copie ; « le local et le serveur, c'est la même chose ». Constat : `CachedTicketService.activeTicket()` interrogeait le réseau **avant** le cache dès que le téléphone se disait en ligne (règle du Lot 15) — sur une 3G lente, l'accueil, le pass et le détail attendaient le serveur. Le flux temps réel n'était pas persisté : seul le statut l'était, position/ETA/guichet repartaient de la valeur de la prise de ticket à chaque réouverture.
- Options étudiées :
  - garder « réseau d'abord » avec un délai court — rejetée : le délai minimal reste celui du réseau, jamais 100 ms ;
  - local d'abord, confirmation serveur en arrière-plan (stale-while-revalidate) — retenue ;
  - base locale complète synchronisée (type Drift/Isar) — rejetée pour ce lot : le cache Hive JSON couvre le ticket actif ; à reconsidérer pour l'historique.
- Décision (remplace la règle « le réseau fait foi quand il répond, le cache prend le relais sinon » du Lot 15) :
  - `TicketNotifier.build()` sert `CachedTicketService.cachedActiveTicket()` (disque seul), puis lance `_revalidate` en arrière-plan. La réponse serveur remplace la copie si elle diffère (égalité par valeur de `Ticket`) et si aucune écriture plus récente — action du client, statut reçu en direct — n'est arrivée entre-temps (`_generation`).
  - `refreshFromServer()` attend explicitement le serveur pour les gestes qui en ont besoin : glisser pour rafraîchir, ouverture depuis une notification push.
  - Le serveur reste l'arbitre des **transitions** (appel, absence, clôture), mais un champ qu'il omet n'efface jamais une valeur locale connue : nom d'établissement/agence/service, heure de prise, QR, guichet (`_withLocalDetails`, `_withChoice` à la création). Un ticket différent (pris depuis un autre appareil) remplace la copie tel quel.
  - Chaque message du flux temps réel est écrit localement (`rememberLocally`) sans republier l'état Riverpod : la réouverture, même hors ligne, montre la dernière position connue.
  - Le pass n'ouvre plus de flux pour un ticket `pendingSync` : il s'affiche entièrement depuis le ticket local.
  - L'ancien écran « Détails du ticket » est supprimé ; la route `/queue-tracking` affiche le même `TicketPass` en variante `details` (flèche de retour sans logo/nom/slogan, sans bouton « Voir les détails », avec numéro appelé, guichets en pause, heure de mise à jour et tirer-pour-rafraîchir).
- Écarts assumés : au premier lancement après connexion (cache vide), l'accueil affiche « aucun ticket » le temps de la réponse serveur ; si un ticket existe côté serveur, il apparaît dès la réponse. Les services sans cache (démo, tests) gardent le chemin direct.
- Tests : `test/features/tickets/local_first_test.dart`, `ticket_pass_test.dart` (variantes), `offline_test.dart` (reprise au démarrage en deux temps), `queue_tracking_test.dart` (écran de détail).
- Date : 2026-12-06. Approbateur : demande du porteur produit.

### Lots UX-D1 à D6 : mouvement, accueil, clôture, scan papier, finitions

- Contexte : programme d'amélioration UX de `docs/UX-DESIGN.md`, mené en autonomie à la demande du porteur produit (2026-12-08 : « occupe-toi de tout »). Priorités inchangées : latence perçue sous 100 ms, fonctionnement sans réseau, honnêteté des informations affichées.
- Décisions :
  - **Mouvement (D1)** : `TondeMotion` borne toutes les durées à 220 ms ; transition de page maison (fondu + 3 %, 200/160 ms) à la place des ~450 ms Android ; entrée en cascade `FadeSlideIn` (M8), valeurs qui glissent `TondeValueSwitcher` (M3), appui `PressScale` (M2). Tout est désactivé quand le système demande de réduire les animations. Squelettes à la place des roues de chargement.
  - **Pass (D2)** : trois variantes d'un même `TicketPass` (`issued`, `tab`, `details`). « Passage prévu vers HH:mm » arrondi aux 5 minutes supérieures, seulement depuis le flux en direct ; QR plein écran sur fond blanc avec Hero. Retour Android : un `BackButtonDispatcher` enfant prioritaire pendant l'écran d'appel.
  - **Accueil (D4)** : `LastVisit` (`ticket.last_visit`) écrit à chaque ticket, sans expiration, survit à l'annulation ; carte « Comme la dernière fois » vers la confirmation du service (2 touchers au lieu de 5).
  - **Clôture (D5)** : coche animée et « Donner mon avis » après un passage servi. Le bilan d'attente n'est **pas** affiché : sans `called_at` / `served_at` dans `TicketResponse`, il serait inventé.
  - **Scan papier (D6, D-a niveau 1)** : dépendance `mobile_scanner` ^7.5.0 (CameraX/ML Kit, AVFoundation) ; lecture via `GET /tickets/qr/{qr_token}`, route publique appelée sans jeton. Le jeton est extrait du QR (UUID nu, ou adresse `…/qr/<jeton>` / `?token=`) ; tout autre contenu est refusé localement. Pas de relance automatique Riverpod (un ticket introuvable le reste). Le ticket scanné n'est **pas** stocké comme ticket actif : il n'appartient pas au compte. Mode démo : `MockTicketLookupService`, stable par jeton.
  - **Finitions (D6)** : dialogue d'annulation unique avec la place perdue ; en-tête de marque et bandeau d'erreur accessible sur connexion/inscription.
- Écarts assumés : `pubspec.lock` reçoit l'entrée `mobile_scanner` sans empreinte (le bac à sable n'atteint pas pub.dev) ; `flutter pub get` la complète. iOS : `NSCameraUsageDescription` ajoutée ; Android : la permission caméra vient du manifeste du plugin.
- Pistes backend : `called_at` / `served_at` (bilan d'attente), `present_before` dans `get_ws_snapshot` (compte à rebours après redémarrage), route de rattachement d'un ticket papier au compte (scan niveau 2).
- Tests : `last_visit_test.dart`, `hero_action_test.dart`, `ticket_pass_test.dart`, `eta_countdown_test.dart`, `scan_test.dart`, `dashboard_test.dart` (dialogue unique).
- Date : 2026-12-08. Approbateur : porteur produit (délégation explicite).

### Contrat backend du programme UX : échéance d'appel et bilan de passage

- Contexte : 2026-12-08, le porteur produit autorise la modification du backend pour lever les limites qui en dépendaient. Constat à la lecture du dépôt `tonde-backend` : `TicketResponse` exposait déjà `called_at` / `served_at` / `done_at` (le mobile les ignorait) ; il manquait l'échéance de présentation et ces heures dans le snapshot WebSocket. Le scan niveau 2 (rattachement d'un ticket papier) **n'est pas réalisable proprement** : le backend n'émet aucun ticket papier — chaque ticket appartient à un compte (`user_id` NOT NULL). Un « rattachement » reviendrait à prendre le ticket de quelqu'un d'autre ; écarté.
- Décision backend (patch `docs/backend-patches/0001-echeance-presentation-et-horodatages.patch`, testé localement : 7 nouveaux tests, suite complète verte hors 6 tests de limiteur QAPE qui exigent un vrai Redis) :
  - `present_before = dernière annonce + ABSENT_TIMEOUT_SECONDS`, la dernière annonce étant `grace_expires_at − GRACE_PERIOD_SECONDS` (posée par l'appel ET la relance), repli sur `called_at` ; None hors CALLED. Exposé dans `TicketResponse`, `get_ws_snapshot` et le scan public.
  - Snapshot WebSocket et `ticket_done` : `created_at`, `called_at`, `served_at`, `done_at` en ISO UTC explicite.
  - `rebuild_deadlines` reprogramme depuis la même ancre (corrige un délai raccourci pour un client relancé après une perte de Redis).
- Décision mobile : `Ticket.calledAt/servedAt/doneAt` (+ `waitDuration`, `counterDuration`, nulles si une borne manque ou si l'ordre est incohérent), persistés dans le cache ; `QueueSnapshot` lit `present_before` et les horodatages, une date sans fuseau est lue en UTC ; `your_turn` et `ticket_done` reçus en direct datent l'appel et la fin quand le serveur ne le fait pas. Rétrocompatible : sans le patch, rien ne régresse.
- Livraison : la session n'ayant pas les droits d'écriture sur `tonde-backend` (403), le patch a été appliqué par le mainteneur (`git am`) et poussé sur `main` le 2026-12-08 — commit `9af4d39`, CI backend verte (run 48052022821). Le fichier du patch reste dans `docs/backend-patches/` comme trace.
- Date : 2026-12-08. Approbateur : porteur produit.


### Lot UX-D7 : « Mes passages », absence lisible, transferts et annulations système

- Contexte : derniers points ouverts de l'audit (`docs/UX-DESIGN.md` §2 étapes 6 et 8, §5, décision D-d). Le porteur produit applique lui-même les correctifs backend (`git am`), la session n'ayant pas les droits d'écriture sur `tonde-backend`.
- Décision backend (patch `docs/backend-patches/0002-historique-reprise-expiration.patch`, sur `9af4d39` ; 5 nouveaux tests, suite complète : 853 réussis, seuls échouent les 6 tests du limiteur QAPE qui exigent un vrai Redis) :
  - `GET /tickets/history` remplit les noms d'organisation, d'agence et de service en **une** requête pour toute la page (pas de N+1) ;
  - `TicketResponse.recovery_allowed` (ticket ABSENT seulement) et `missed_limit` ; mêmes valeurs dans le snapshot WebSocket (avec `recovery_expires_at`, `missed_count`) et dans `ticket_absent` ;
  - `ticket_expired` ajouté aux événements personnels : publié depuis longtemps, il n'était jamais routé vers le client.
- Décision mobile :
  - **D-d tranchée : historique dans l'onglet Tickets.** `VisitHistoryRepository` (`ticket.history`, 50 passages) : journal local écrit à la clôture constatée et à l'annulation, fusionné avec `/tickets/history` (le serveur fait foi sur le statut et les heures, la copie locale comble les noms). Affiché sous l'invitation à prendre un ticket : numéro, service, agence, date, attente réelle, moyenne si au moins deux passages servis datés.
  - **Absence** : `AbsentRecoveryNotice` (accueil et pass) — heure limite, temps restant à la seconde, « dernière chance » quand une absence de plus atteindrait le plafond, et retour refusé si le serveur le dit (le bouton « Reprendre » disparaît, l'annulation reste). Rien n'est déduit côté mobile : sans `recovery_allowed` / `missed_limit` (serveur antérieur), seul l'ancien message s'affiche.
  - **Transfert, annulation système, priorité** : `ticket_transferred`, `ticket_expired`, `priority_updated` déclenchent une relecture immédiate du ticket. Un numéro différent annoncé pour le même ticket relit le ticket actif (une fois par numéro) : le pass bascule sur le nouveau numéro et le nouveau service. `QueueSnapshot.cancelled` distingue une annulation d'un service rendu — un ticket annulé par le système ne s'affiche plus « Merci ».
- Tests : `test/features/tickets/visit_history_test.dart`, `test/features/tickets/absence_recovery_test.dart`.
- Date : 2026-12-08. Approbateur : porteur produit (délégation explicite).

### Lot UX-D8 : messages de l'agence, tickets papier rattachables, mot de passe oublié

- Contexte : 2026-12-08, le porteur produit demande les trois points laissés hors de D7. Correction d'une erreur du rapport D7 : les routes `POST /auth/forgot-password` et `POST /auth/reset-password` **existaient déjà** dans le backend ; seul l'écran mobile manquait.
- Décision backend (patch `docs/backend-patches/0003-messages-agence-et-tickets-papier.patch`, sur `a0242c9`, migration `025_paper_tickets` ; 14 nouveaux tests ; suite complète sur PostgreSQL : 872 réussis, 37 ignorés ; `git am` vérifié, arbre identique) :
  - **Messages d'agence** : `POST/GET/DELETE /organizations/{org}/branches/{branch}/broadcast` (superviseur et plus, 10/min). Un message par agence (Redis, `ttl_minutes` 5–720), niveaux `info|warning|urgent`, 280 caractères. Diffusé en direct (`broadcast_message`, `message: null` au retrait), joint au snapshot WebSocket et — pour le client propriétaire — à `GET /tickets/{id}` et `GET /tickets/active` (`agency_message`), afin que le repli HTTP le voie aussi. Audit `BROADCAST_SENT`.
  - **Tickets papier** : `POST /tickets/paper` (agent et plus) émet un ticket sans propriétaire (`user_id` NULL, `source = "paper"`), même file et même numérotation. `POST /tickets/claim {qr_token}` (10/min) le rattache au compte : 409 `TICKET_NOT_CLAIMABLE` (ticket d'application, déjà rattaché ou clos), 409 `TICKET_ALREADY_ACTIVE`, 404 `TICKET_NOT_FOUND` ; rejouer pour le même compte renvoie le ticket. `GET /tickets/qr/{token}` ajoute `source` et `claimable`. Un ticket d'application n'est **jamais** rattachable : la réserve de la décision précédente (« prendre le ticket de quelqu'un d'autre ») est levée parce que seul un papier sans propriétaire l'est.
- Décision mobile :
  - **Mot de passe oublié** : lien sur la connexion (l'adresse saisie est reprise), demande avec confirmation **neutre** (jamais « e-mail envoyé »), puis saisie du lien reçu — le lien entier ou le jeton seul est accepté (`extractResetToken`), bouton « coller ». Nouveau mot de passe contrôlé comme le serveur (8 caractères, 72 octets) avec confirmation. `INVALID_RESET_TOKEN` propose un nouveau lien, `PASSWORD_NOT_SET` explique la connexion par SMS. Succès : retour à la connexion avec un bandeau. Routes `/mot-de-passe-oublie`, `/reinitialiser-mot-de-passe` et `/reset-password` (chemin du lien serveur, prêt pour les App Links) ouvertes sans session.
  - **Messages d'agence** : `AgencyMessage` gardé **avec le ticket** dans le cache (lecture instantanée, hors ligne compris), mis à jour par le flux (`broadcast_message`, snapshot, polling). Le flux n'efface la copie locale que s'il a dit « aucun message » (`agencyMessageKnown`). Bandeau coloré selon le niveau, sur le pass et au-dessus de la carte d'accueil ; il disparaît seul à `expires_at`.
  - **Ticket papier** : le scan lit `source` / `claimable`. Un papier libre affiche « Ajouter à mon compte » ; après succès, le ticket devient le ticket actif (suivi, alertes) et le pass porte « Ticket papier ». Le rattachement exige le réseau (décision serveur, jamais en attente locale). Ticket déjà suivi : son numéro et « Ouvrir mon ticket ». Son propre QR scanné : « C'est votre ticket ». Démo sans serveur : un QR commençant par `paper` est un papier libre.
- Tests : `test/features/auth/password_reset_test.dart`, `test/features/tracking/agency_message_test.dart`, `test/features/scan/scan_test.dart` (rattachement), `test/features/api_contract_test.dart` (contrats des trois routes).
- Date : 2026-12-08. Approbateur : porteur produit (délégation explicite).
- Côté web et poste agent (dépôts sans droit d'écriture pour l'agent : livrés en correctifs `git am`) :
  - **tonde-web** (`docs/web-patches/0001-mot-de-passe-et-message-agence.patch`, base `bf42af5`) : `/forgot-password` (réponse neutre), `/reset-password?token=…` — la page ouverte par le lien de l'e-mail serveur, avec les mêmes refus expliqués que le mobile —, le lien « Mot de passe oublié ? » de `/login` y mène ; `/broadcast` (menu « Message salle ») pour diffuser, remplacer ou retirer le message d'une agence (importance, durée, aperçu téléphone) ; `/tv` affiche le message en bandeau prioritaire et respecte l'échéance. Sans serveur joignable, relais de démonstration vers l'écran `/tv` du même navigateur.
  - **tonde-desktop** (`docs/desktop-patches/0001-ticket-papier-accueil.patch`, base `286d125`) : bouton « Ticket papier » du guichet → `POST /tickets/paper`, QR généré localement (jeton seul, lu par `extractQrToken`), impression 80 mm pour imprimante thermique. Hors ligne, l'émission est bloquée : le numéro doit venir du serveur pour garder l'ordre de la file.

### Lot B (RDV & créneaux) : refonte des écrans visiteur et enrichissement

- Contexte : PR #16 (`refactor(lot-b): refonte UI/UX écrans RDV/créneaux + captures`) livrait l'ossature des écrans ; la CI y échouait sur le garde-fou « aucune couleur recopiée dans `lib/features` » (`new_booking_page.dart`, `rdv_ui.dart`). Le porteur produit demande en plus : écrans réellement enrichis (textes, fonctionnalités), captures à jour, et le respect de la distinction **RDV (bookings)** / **créneaux (slots)**.
- Décision mobile :
  - **Couleurs d'état** : `RdvStatus.color` passe par `TondeColors` (`completed → success`, `pending → warning`, `cancelled → danger`, `absent → absent`) ; `confirmed` reste `scheme.primary`. Plus aucun `Color(0x…)` dans `lib/features/rdv`.
  - **Détail d'un rendez-vous** : section « Quand » (`RdvInfoLine`) — horaire, durée en minutes, visiteur, rappel envoyé, annulation, création — puis bouton d'annulation pleine largeur, ou bandeau de fin (`rdvClosedNotice` / `rdvUpcomingNotice`) quand le rendez-vous est clos. L'annulation passe par une **confirmation** (`CupertinoAlertDialog`) avant l'appel au service, avec snackbar d'échec et retour arrière.
  - **Nouvelle réservation** : la carte de créneau porte sa **durée** (`rdvDuration` + `rdvMinutesUnit`) et distingue trois états — ouvert (accent `TondeColors.success`), complet (`rdvSlotFull`), fermé (`rdvSlotClosed`) ; le bouton devient un `FilledButton.icon` pleine largeur, avec spinner pendant `isBooking`. Le libellé de jour dit « Aujourd'hui » / « Demain ». Les états de chargement des services et des créneaux sont des **squelettes** (`Skeleton` + `SkeletonBox`) et l'état vide des créneaux s'explique (`rdvNoSlotsHint`).
  - **Accusé de réservation** : `RdvSuccessMark` (coche animée `easeOutBack`, puis titre, corps rappelant l'horaire du créneau, bouton OK). Il remplace l'`AlertDialog` Material à icône hexadécimale.
  - **Onglet Rendez-vous** : sections étiquetées `RdvSectionLabel` (majuscules), squelette de chargement, tuile enrichie (jour + heure, visiteur), annulation **avec confirmation** puisque le balayage est un geste rapide. Le `RdvStatusBadge` anime son changement via `TondeValueSwitcher` (largeur minimale fixe pour ne pas sauter) et `RdvTapCard` donne un retour d'appui (`PressScale`).
  - **L10n** : 18 nouvelles clés (`rdvDuration`, `rdvMinutesUnit`, `rdvCreatedOn`, `rdvReminderSent`, `rdvCancelledOn`, `rdvSlotClosed`, `rdvVisitor`, `rdvSectionWhen`, `rdvToday`, `rdvTomorrow`, `rdvNoSlotsHint`, `rdvCancelConfirmBody/Yes/No`, `rdvCancelled`, `rdvCancelFailed`, `rdvClosedNotice`, `rdvUpcomingNotice`) ajoutées à la main dans les 3 `.arb` et les 4 fichiers générés (`gen-l10n` indisponible dans le bac à sable).
- Tests : `test/features/rdv/rdv_ui_test.dart` (nouveau), `new_booking_page_test.dart` et `booking_detail_page_test.dart` mis à jour. Les goldens `screenshots/rdv_screens_test.dart` doivent être régénérés (`flutter test screenshots --update-goldens`) : le détail, la liste et les cartes de créneau ont changé de forme.
- Hors périmètre : les **tâches 8 et 9** de `docs/LOT-B-WEB-ARCHITECTURE.md` (web admin créneaux + réservations) vivent dans `tonde-web` / le backend — pas dans ce dépôt mobile.
- Date : 2026-12-16. Approbateur : porteur produit.

### Lot B V2 (complément) : calendrier de date, horloge injectée, créneaux triés

- Contexte : le brief V2 demande un calendrier de sélection de date (mois,
  jours disponibles, jours fermés et passés, légende), des créneaux publiés
  triés et un parcours continu calendrier → créneaux → récapitulatif →
  confirmation. Le sélecteur `CupertinoDatePicker` ne montrait ni le mois ni
  les jours sans créneau.
- Décision mobile :
  - **Calendrier mensuel** (`booking_calendar_page.dart`) : grille lundi →
    dimanche, pastille sur les jours publiant un créneau, jours passés et mois
    écoulés verrouillés, navigation de mois, squelette, erreur réseau, mois
    vide, légende, récap agence + service. La disponibilité par mois n'étant
    pas exposée par le backend, elle est déclarée « non communiquée »
    (`availableDates` → `null`) : aucun jour n'est grisé et la légende le dit.
  - **Horloge injectée** (`rdvClockProvider`) : le calendrier, le champ de
    date et le récapitulatif lisent le temps via un provider plutôt que
    `DateTime.now()`, pour des captures et des tests déterministes.
  - **Créneaux** : tri horaire garanti côté client (le contrat ne le promet
    pas), contexte agence / service / date en toutes lettres au-dessus de la
    liste, « Continuer » actif seulement sur un créneau réservable.
  - **Formats** : `RdvFormats` gagne `month` et `weekdayShort` ; plus aucun
    `DateFormat` construit directement dans les pages.
- Date : 2026-12-17. Approbateur : porteur produit.

### Lot B V2 : parcours de réservation en six étapes, formats localisés

- Contexte : le brief `BRIEF_ARENA_REDESIGN_RDV_CRENEAUX_V2.md` demande un parcours complet agence → service → date → créneau → récapitulatif → confirmation, des états vides/erreurs/indisponibilité maîtrisés, des dates et heures localisées en français (24 h), et des goldens déterministes inspectés visuellement. La PR #19 livrait l'ossature ; ce complément ferme le parcours.
- Décision mobile :
  - **Récapitulatif explicite** : choisir un créneau ne fait que l'activer ; le bouton « Continuer » ouvre le récapitulatif, qui reprend agence, adresse, service, date, horaire et durée avant la confirmation. La réservation n'est créée qu'au dernier geste.
  - **Formats localisés** : `RdvFormats` (`rdv_ui.dart`) concentre `HH:mm`, `EEEE d MMMM`, `d MMM`, `EEEE d MMMM, HH:mm` et `d MMMM yyyy`, avec la locale passée en paramètre — plus aucun `DateFormat` dispersé dans les pages. `intl` n'ayant pas de symboles pour le Kirundi (`rn`), une locale sans symboles retombe sur la locale d'`intl` par défaut au lieu de propager `ArgumentError` ; les symboles sont initialisés une fois au premier format.
  - **Erreur réseau des créneaux** : un échec de chargement survenu après coup s'affiche dans l'étape (`_SlotErrorHint`) plutôt que de laisser une liste vide.
  - **Accusé adapté au statut** : un rendez-vous `pending` affiche « Demande envoyée » et non « Réservation confirmée ».
  - **L10n** : 23 clés ajoutées (`rdvStepDate`, `rdvChooseDateHint`, `rdvContinue`, `rdvChooseSlotHint`, `rdvSummaryDate`, `rdvSummaryAddress`, `rdvBack`, `rdvConfirmTitle`, `rdvConfirmSummary`, `rdvConfirmBook`, `rdvHistoryTab`, `rdvUpcomingTab`, `rdvEmptyHistoryTitle`, `rdvEmptyHistoryMessage`, `rdvErrorTitle`, `rdvSlotDuration`, `rdvSummaryAgency`, `rdvSummaryService`, `rdvSummarySlot`, `rdvErrorHint`, `rdvEmptyHistoryAction`, `rdvBookingPendingTitle`, `rdvBookingPendingBody`), 4 retirées (`rdvUpcoming`, `rdvPast`, `rdvBook`, `rdvViewBookings`) — 574 clés par locale, écrites à la main au format exact de `gen-l10n` (le bac à sable n'a pas le SDK Flutter).
  - **Tests** : 17 goldens déterministes (horloge figée, fixtures de remplacement) dans `screenshots/rdv_screens_test.dart` ; les tests widgets défilent jusqu'aux étapes sous la ligne de flottaison (`ListView` paresseuse) et passent par « Continuer ».
- Date : 2026-12-16. Approbateur : porteur produit.
