# TONDE Mobile — Audit UX et direction design

**Date :** 2026-12-06 · **Statut :** proposition à valider (Vizane) avant implémentation
**Périmètre :** parcours complet de l'usager — ouverture → prise → suivi → annulation → absent → appelé → servi
**Sources :** code `lib/`, captures `screenshots/`, `docs/` du dépôt, README du backend public [`tonde-sys/tonde-backend`](https://github.com/tonde-sys/tonde-backend)

> Règle respectée : aucun écran, donnée ou événement inventé. Chaque manque signalé cite le fichier observé
> ou l'événement **existant côté backend** non exploité côté mobile.

---

## 1. Verdict global

Le socle est **solide et honnête** : statuts pilotés par le serveur, cache marqué comme tel, texte trilingue,
erreurs traduites, haptique et sonnerie déjà en place. Ce qui manque n'est pas du fondationnel, c'est
**l'émotion et la clarté dans les moments critiques** :

| Ce qui rend déjà fier | Ce qui freine l'usage |
|---|---|
| La carte-ticket « pass de bord d'embarquement » (perforation, QR, chiffres tabulaires) | Le moment « C'est votre tour » = un bandeau rouge dans un défilé, sans compte à rebours de présentation |
| L'honnêteté hors-ligne (pastille « Direct / Mode secours », chip de synchronisation) | `your_turn.timeout_seconds` et `absent_warning` envoyés par le backend **ne sont pas lus** |
| La distinction servi/expiré dans les textes (voir `home_tab.dart` `_NoTicketCard`) | Aucune progression visuelle de la file : juste un nombre (« Position : 13 ») |
| Kirundi disponible dès le départ | Promesse non tenue : l'onboarding annonce le scan de ticket papier, **aucun scanner n'existe** |
| Compte à rebours ETA vivant (`eta_countdown.dart`) | Chargements = ronds tournants centrés partout (pas de skeletons), transitions de pages par défaut |

---

## 2. Le parcours, écran par écran

### Étape 0 — Ouverture (splash → onboarding → connexion)

**Observé :** `bootstrap.dart` résout la session avant montage (3 états), splash natif + logo, onboarding
3 écrans à illustrations vectorielles (`onboarding_page.dart`), puis `login_page.dart`.

**✅ Points forts :** pas d'écran de connexion pour une session valide ; onboarding léger sans permission
précoce ; « Passer » disponible.

**⚠️ Frictions :**
1. **Promesse non tenue** — `onboardingTitle3` : « Déjà un ticket papier ? Scannez-le. » et la doc du
   fichier promet une demande de caméra « au moment du scan ». **Aucun scanner, aucune dépendance de scan,
   aucun écran** dans le dépôt. Le backend a prévu la validation QR (lot V1.5-01) mais pas encore l'import
   de ticket papier. L'utilisateur découvrira une porte fermée.
2. **Login froid** — formulaire centré standard, aucune identité visuelle (dégradé, illustration),
   et l'erreur « Ce champ est obligatoire » reste affichée après saisie : `autovalidateMode` n'est pas
   réglé (`login_page.dart`) — visible sur `screenshots/device_step2.png` (mot de passe rempli + erreur).
3. Pas de « mot de passe oublié » — à ne pas inventer : le backend documente OTP SMS mais aucun endpoint
   de reset n'est confirmé. **Décision à prendre** (voir §6).

**🎯 Propositions :**
- Slide 3 : soit retirer la promesse, soit reformuler « Bientôt : synchronisez votre ticket papier »
  (choix §6).
- `autovalidateMode: AutovalidateMode.onUserInteraction` sur le formulaire.
- Login : même dégradé de marque que l'accueil + tagline, pour que la première impression soit TONDE
  et pas un formulaire générique.

---

### Étape 1 — Accueil (`home_tab.dart`)

**Observé :** en-tête (logo, tagline, cloche avec pastille, avatar) → bannière hero dégradée avec
sphère ASCII + CTA dynamique selon l'état du ticket → carte-pass (si ticket) ou carte « Aucun ticket » →
« Mes organisations » → bannière aide → tagline.

**✅ Points forts :** le CTA suit l'état réel (prendre / voir la position / reprendre) — c'est exactement
le bon réflexe ; la carte-pass écoute le flux temps réel (position et ETA bougent sans recharger) ;
retour haptique discret à chaque place gagnée, vibration franche à l'appel (`ticket_pass_card.dart:71-84`).

**⚠️ Frictions :**
1. **Copie hors-cible** — `heroTitle` : « Gérez votre file d'attente facilement ». L'usager citoyen ne
   *gère* pas une file (c'est le vocabulaire du superviseur d'agence, cf. `PRODUCT_CONTEXT.md` : le mobile
   est l'interface **citoyenne**).
2. **Pastille de notifications doublée** — la cloche de l'en-tête et l'onglet Notifications portent le
   même compteur (`home_tab.dart:167`, `dashboard_shell.dart:152`). Le plan de dev (§1.1) avait signalé
   le CTA dupliqué ; la pastille, elle, est encore là.
3. **Tagline affichée deux fois** sur le même écran (`home_tab.dart:104` et `:156`).
4. **Chargements** : `CircularProgressIndicator` centré — sur 3G visée < 2 s, un skeleton de la carte-pass
   donne l'impression d'être plus rapide.
5. Le hero n'a **aucune animation d'entrée** : la sphère tourne, mais le contenu apparaît d'un bloc.

**🎯 Propositions :**
- `heroTitle` → « Prenez votre ticket, suivez votre tour » (et déclinaisons RN/EN).
- Supprimer la pastille de la cloche (l'onglet suffit) **ou** l'inverse — un seul endroit.
- Skeletons pour la carte-pass et la liste d'organisations.
- Apparition en cascade légère du hero (fade + 8 dp, 250 ms, easeOutCubic).

---

### Étape 2 — Découverte (organisation → agence → service)

**Observé :** `organizations_page.dart` (recherche + cartes), `organization_detail_page.dart` (agences
avec badge d'ouverture + nombre en file), `agency_services_page.dart` (services avec nombre en file).

**✅ Points forts :** badge d'ouverture vivant (`agency_opening_badge.dart`) ; nombre de personnes en
file affiché aux bons endroits ; grille adaptative ; états vide/erreur corrects.

**⚠️ Frictions :**
1. **5 taps pour un ticket** : hero → organisation → agence → service → « Prendre un ticket ».
   L'objectif produit est « moins de trois actions » (`PRODUCT_CONTEXT.md`). Rien ne mémorise la dernière
   agence utilisée pour un raccourci.
2. Les cartes organisations n'affichent que l'icône de type + nom : très vide en bas d'écran
   (`screenshots/phone_home.png`) — aucune info utile (agences, ouverture) pour arbitrer.
3. Toujours le même `CircularProgressIndicator` centré pour chaque niveau.

**🎯 Propositions :**
- Carte « Reprendre chez *Agence X* » sur l'accueil quand un ticket a déjà été pris (raccourci 1 tap →
  confirmation → 2-3 taps au total). Donnée locale déjà disponible (`local_cache`).
- Carte organisation : ajouter « N agences · ouverte/fermée » (données déjà chargées).
- Skeletons de liste.

---

### Étape 3 — Prise de ticket (`ticket_page.dart`)

**Observé :** vue de confirmation (carte agence + service + nombre en file + bouton plein largeur),
vue succès (coche, gros numéro, position, note, invite widget Android, retour), vue conflit
(« Vous avez déjà un ticket actif » → voir mon ticket).

**✅ Points forts :** parcours linéaire porté par l'URL (le retour arrière ne perd jamais le choix) ;
conflit transformé en redirection plutôt qu'en impasse ; permission de notification demandée **au bon
moment** (à la prise, pas à l'appel) — `ticket_page.dart:130-136`.

**⚠️ Frictions :**
1. **Le moment de fierté est plat** : la prise du ticket est l'acte central du produit, et l'écran
   succès est statique (coche déjà là, numéro déjà là). Ni haptique de confirmation, ni micro-animation.
2. **Mauvaise action principale** : le bouton plein de l'écran succès est « Retour au tableau de bord »
   (`ticket_page.dart:506-508`) — alors que l'intention réelle est **« Suivre mon ticket »**.
3. L'écran de prise laisse un vide important sous le bouton (`screenshots/device_step2.png`).

**🎯 Propositions :**
- Succès : animation de la coche (tracé du trait ~400 ms) + numéro qui se pose (scale 0.92 → 1) +
  `HapticFeedback.mediumImpact()` une seule fois.
- Bouton primaire → « Suivre mon ticket » ; « Retour à l'accueil » en secondaire.
- Remplir le vide : prochaine étape explicite (« Nous vous alertons dès que votre tour approche » +
  état de la permission de notification).

---

### Étape 4 — Suivi (`queue_tracking_page.dart`)

**Observé :** feuille ticket unique (badge de statut + pastille de source, organisation, numéro + QR
vignette, ligne de compte à rebours ETA, guichet en pause, sections file/institution séparées par des
perforations), bandeau « C'est votre tour » si appelé, boutons : reprise (si absent), **Actualiser
(en plein)**, Notifications (feuille d'événements), Annuler (rouge), mention « Mis à jour à HH:mm ».

**✅ Points forts :** la métaphore du ticket papier est la meilleure idée du design actuel ; la pastille
« Direct / Mode secours » rend le temps réel honnête ; ETA en compte à rebours calé sur l'heure de calcul
serveur (`eta_countdown.dart`) ; « 0 min » n'est jamais affiché ; guichet en pause annoncé avec l'heure.

**⚠️ Frictions :**
1. **Hiérarchie inversée** : le bouton principal (Filled) est « Actualiser le suivi »
   (`queue_tracking_page.dart:219-223`) alors que le `RefreshIndicator` du défilé fait déjà ce travail.
   Dans une app temps réel, la mise à jour manuelle ne doit pas être l'action la plus visible.
2. **QR en vignette de 68 px** — au guichet, l'agent doit scanner : il faut un QR **plein écran,
   luminosité max**. La chaîne `detailsQrTitle` (« Pass de validation ») existe dans les traductions
   mais **n'est liée à aucun écran** : le vueplein écran n'a jamais été construit.
3. **Aucune progression** : « Position dans la file : 13 » et « 12 personnes devant vous » sont deux
   nombres, pas une avancée. `snapshot.totalInQueue` existe (`queue_snapshot.dart`) et n'est pas
   exploité sur cet écran (seul le widget d'accueil l'utilise).
4. **Pas d'heure absolue** : pour une attente longue, « vers 14:35 » rassure plus qu'un `mm:ss`.
   Calcul présentationnel autorisé (ETA serveur + heure de calcul), aucune règle métier réimplémentée.
5. Feuille « Notifications » : les « événements » sont **dérivés de l'instantané courant**
   (`_NotificationsSheet`), donc l'historique est quasi vide la plupart du temps — à ne pas présenter
   comme un historique.

**🎯 Propositions :**
- Hiérarchie : **QR plein écran** en action primaire (quand un QR existe), « Annuler » en texte rouge
  (déjà), « Actualiser » en `TextButton`/icône secondaire.
- Barre de progression de file : « 13e sur 40 » avec barre + animation de la barre à chaque `queue_update`.
- Ligne d'ETA : compte à rebours **et** « vers HH:mm ».
- Bandeau « C'est votre tour » : y accrocher le compte à rebours de présentation (voir étape 5).

---

### Étape 5 — Appelé : le moment critique

**Observé côté mobile :** `your_turn` → statut `called` + `counter_name`
(`websocket_queue_tracking_service.dart:212-216`) ; bandeau rouge dans le suivi ; badge qui pulse ;
sonnerie 3 fois + vibration (`call_alert_controller.dart`), coupées à l'interaction ; notification push
externe via FCM.

**Observé côté backend (README) :** l'événement `your_turn` porte **`timeout_seconds`** (fenêtre pour se
présenter) et il existe un événement **`absent_warning`** (avant le passage automatique en absent).

**⚠️ Frictions — les deux champs ne sont lus nulle part dans `lib/` :**
1. `timeout_seconds` ignoré → l'utilisateur appelé **ne sait pas combien de temps il a**. C'est la
   donnée la plus stressante du parcours, elle existe, elle n'est pas affichée.
2. `absent_warning` ignoré → aucun avertissement **avant** de passer en absent ; l'utilisateur découvre
   l'absent après coup.
3. Pas de prise de la main : si l'utilisateur est sur un autre onglet (IndexedStack vivant), rien ne
   l'ammène au guichet que par le son — pas d'overlay, pas d'ouverture forcée du suivi.

**🎯 Proposition — le « takeover d'appel » (lot prioritaire) :**
- Overlay plein écran (ou dialog non dissipable) au moment de `your_turn` : guichet, compte à rebours
  `timeout_seconds`, QR **plein écran luminosité max**, bouton « Je suis au guichet » (ferme) et
  « Voir mon ticket ».
- Bandeau `absent_warning` dans le suivi + notification locale : « Présentez-vous avant HH:MM, votre
  ticket passe en absent dans X min ».
- Ce moment est celui dont l'utilisateur se souvient — c'est là que « fier d'utiliser » se joue.

---

### Étape 6 — Absent et reprise

**Observé :** `_AbsentNotice` sur l'accueil avec l'heure limite (`home_tab.dart`), bouton « Reprendre »
sur accueil, suivi et onglet Tickets ; copie expliquant la perte de priorité (l10n) ; backend :
`POST /tickets/{id}/return`, fenêtre 30 min, plafond 2 absences.

**✅ Points forts :** l'échéance est affichée et convertie en heure locale (le commentaire cite le piège
UTC+2) ; la reprise est proposée partout où on découvre l'absent.

**⚠️ Frictions :**
1. Pas de **compte à rebours vivant** de la fenêtre de reprise : une heure écrite est passive, une fenêtre
   qui se referme doit battre.
2. Le plafond d'absences (règle backend) n'est jamais expliqué — l'utilisateur ne connaît pas les enjeux
   avant de s'éloigner.
3. `absent_warning` non exploité (voir étape 5) : on prévient après, jamais avant.

**🎯 Propositions :** compte à rebours `recoveryExpiresAt` en direct ; rappel « il vous reste 2 reprises
cette semaine » si le backend l'expose (à confirmer dans le contrat) ; bandeau absent avec une seule
action dominante : « Reprendre mon ticket ».

---

### Étape 7 — Annulation

**Observé :** dialogue unique (`cancel_ticket_dialog.dart`) partout : « Conserver mon ticket » /
« Oui, annuler » (rouge), corps explicite : « Votre place sera libérée immédiatement. Cette action est
définitive ». Après : snackbar + retour à l'accueil.

**✅ Points forts :** un seul dialogue pour trois écrans (pas de formulations divergentes) ; la conséquence
est dite avant l'acte ; le conserve est le bouton neutre, l'annuler est rougi.

**⚠️ Frictions mineures :** pas de mention de la place perdue (« vous étiez 13e ») dans le dialogue —
le nombre rend la perte concrète ; aucun retour visuel sur l'accueil (la carte « Aucun ticket » apparaît
sans transition).

**🎯 Proposition :** corps du dialogue → « Le ticket {number} (position {position}) sera retiré de la
file. » + transition en fondu de la carte-pass vers la carte vide.

---

### Étape 8 — Servi / terminé

**Observé :** `_NoTicketCard` distingue **servi** (« Votre passage est terminé ») et **expiré** — le
travail de vocabulaire est déjà fait et bon ; onglet Tickets idem ; backend : `GET /tickets/history`,
événement `ticket_done`.

**⚠️ Frictions :**
1. **Aucune clôture émotionnelle** : le ticket disparaît, on retombe sur l'état vide. Pas de « Merci »,
   pas de bilan (« vous avez attendu 22 min »), pas de passage à l'action suivant.
2. **Le feedback existe mais jamais déclenché au bon moment** : le formulaire à étoiles
   (`feedback_form_page.dart`) est enfoui dans Assistance — or `ticket_done` est l'instant idéal.
3. **Pas d'historique** : `GET /tickets/history` est documenté côté backend, le mobile ne garde que le
   dernier ticket clos (1 jour). L'utilisateur qui veut « mon ticket de mardi » n'y accède pas.

**🎯 propositions :**
- Au `ticket_done` (app ouverte) : mini-écran/bandeau « Service terminé — vous avez attendu X min »
  + « Évaluer ce passage » (ouvre le formulaire existant) + « Prendre un autre ticket ».
- Historique : écran simple derrière l'onglet Tickets (contrat backend à confirmer — voir §6).

---

## 3. Design system : dette et cible

### 3.1 Couleurs — le problème n°1 de cohérence

`AppColors` ne contient que `primary #2563EB` et `secondary #1E293B`. Les couleurs **sémantiques de
statut** sont recopiées en dur dans **au moins 12 fichiers** :

| Statut | Valeur utilisée | Où |
|---|---|---|
| En attente | `#BA7517` | `queue_status_badge.dart`, `_SourcePill` |
| Appelé | `#E24B4A` | `queue_status_badge.dart`, `_CalledBanner` (recopié) |
| En cours | `#1D9E75` | badge… **mais `Colors.green` brut dans `tickets_tab.dart:96`** |
| Absent | `#D4537E` | badge + `tickets_tab.dart` |
| Terminé | `#6B7280` | badge + feedback + assistance |
| Hors-ligne / sync | `#FFD98A` / `#7A4E00` / `#3A2E12` | `offline_banner`, `pending_sync_chip`, `ticket_page`, `queue_tracking_page` |

Deux verts différents pour « en cours » (badge vs onglet) : signe visible de la dérive.

**Cible :** un `TondeColors` (ThemeExtension) avec les jetons sémantiques — `waiting`, `called`,
`serving`, `absent`, `done`, `offline`, `pendingSync` — en variantes clair/sombre, plus une table de
correspondance unique. Aucun `Color(0xFF…)` ni `Colors.green` dans `lib/features/`.

### 3.2 Typographie

- `fontFamilyFallback: ['Inter', 'Roboto']` dans `app_theme.dart` **alors qu'aucune police n'est bundlée**
  (`pubspec.yaml` sans section `fonts`) : Inter n'est jamais chargé, on tombe sur Roboto. Soit bundler
  Inter (libre, OFL), soit assumer Roboto et retirer le leurre.
- Chiffres : `fontFamily: 'monospace'` + `FontFeature.tabularFigures()` — fonctionne, à documenter comme
  style « numéro de ticket » réutilisable (au lieu d'être recopié 4 fois).

### 3.3 Formes, élévation, transitions

- Rayons disparates sans échelle : 24 (hero, pass), 20, 16, 12, 10, 999. **Échelle à définir** (ex. 8/12/16/24/pill).
- Aucun `pageTransitionsTheme` ni `CustomTransitionPage` : GoRouter utilise la transition plateforme
  par défaut. **Motion language absent** (voir §4).
- Thème : `ColorScheme.fromSeed` seul — pas de `textTheme` sur mesure, pas de style de bouton maison.

### 3.4 Chargements et vides

- `CircularProgressIndicator` centré partout (≥ 15 occurrences). États vides corrects mais tous
  « icône + titre + corps + bouton » : homogènes, donc un peu froids.

---

### 3.5 Direction visuelle v1.1 — « sobre, façon Apple » (fait)

Refonte appliquée en v1.1.0, presque entièrement par le thème
(`lib/app/theme/app_theme.dart`) pour que les 60 cartes et tous les écrans
suivent sans retouche locale :

- **Police Inter embarquée** (`assets/fonts/`, licence OFL) ; grands titres en
  Inter Display, corps sans interlettrage, graisses 400/500/600/700 seulement.
- **Un bleu, des gris** : fond de page `#F2F2F7` / noir, cartes blanches /
  `#1C1C1E`, aucune teinte lavande (schéma « fidelity » puis surfaces
  remplacées). Dégradé de marque bleu → bleu nuit
  (`TondeColors.brandGradient`), identique en clair et en sombre.
- **Composants plats** : cartes sans ombre ni contour, champs gris pleins à
  coins 14, boutons 50 dp, feuilles et dialogues arrondis, snackbars flottants.
- **Barre d'onglets iOS** : filet supérieur, onglet actif en bleu, sans pastille.
- Chevrons gris (`TondeChevron`), pas de glyphes typographiques fragiles
  (flèches), pas de police `monospace` pour les numéros.

Vérification visuelle : workflow `design-screenshots.yml` (19 captures
publiées sur `refs/design-shots/<branche>`).

## 4. Motion design — plan d'animations

**Principe :** une motion language unique — `easeOutCubic`, 180-320 ms, jamais plus de 400 ms,
toujours respecter `MediaQuery.disableAnimations` (accessibilité), garder les animations **peu coûteuses**
(appareils d'entrée de gamme : pas de blur, pas de particules lourdes — la sphère ASCII est déjà le
poste de coût n°1, cf. `DECISIONS.md` lot 13).

| # | Moment | Animation | Fichier cible | Coût |
|---|---|---|---|---|
| M1 | Transition d'écran | Shared-axis horizontal (avant/arrière) | `app_router.dart` (`pageBuilder`) | négligeable |
| M2 | Numéro de ticket qui change | Roll vertical du chiffre (AnimatedSwitcher existant → slide) | `ticket_pass_card.dart` | faible |
| M3 | Place gagnée | Barre de progression + number roll (haptique déjà là) | nouveau widget progression | faible |
| M4 | Prise de ticket (succès) | Tracé de la coche + scale du numéro + 1 haptic | `ticket_page.dart` `_SuccessView` | faible |
| M5 | **Appel au guichet** | Overlay plein écran : respiration du bandeau + compte à rebours + QR plein écran | nouveau `call_takeover.dart` | moyen, 1 écran |
| M6 | Ticket servi | Bandeau « Merci » + bilan d'attente | `home_tab.dart` / watcher | faible |
| M7 | Chargement | Skeletons (shimmer discret) au lieu des ronds | partout où `when(loading:)` | faible |
| M8 | Entrée hero / listes | Fade + 8 dp en cascade, 250 ms | `home_tab.dart`, listes | faible |

**À ne pas faire :** confettis, particules, transitions ≥ 400 ms, animation permanente hors statut
« appelé » (le badge pulse déjà uniquement dans ce cas — bon réflexe à conserver).

---

## 5. Contrat backend sous-exploité (opportunités immédiates)

Événements et données **déjà documentés côté backend**, sans usage dans `lib/` :

| Élément backend | Usage actuel mobile | Gain UX |
|---|---|---|
| `your_turn.timeout_seconds` | ignoré | Compte à rebours de présentation dans le takeover |
| `absent_warning` | ignoré | Prévenir **avant** l'absent |
| `ticket_transferred` | ignoré (statut retombe en « en attente » sans explication) | « Vous avez été transféré — nouveau numéro » |
| `broadcast_message` | ignoré | Messages de l'institution en salle d'attente |
| `priority_updated` | ignoré | Statut d'une demande de priorité (si le produit le veut) |
| `GET /tickets/history` | absent | Onglet Tickets → historique |
| `estimated_wait_minutes: null` | géré ✓ (« Estimation en cours ») | — |
| `paused_counters` | géré ✓ | — |
| ETA AWTE (`eta_calculated_at`) | géré ✓ (compte à rebours) | ajouter l'heure absolue « vers HH:mm » |

Les champs mobiles correspondants existent déjà côté parsing (`queue_snapshot.dart`) : le coût est
principalement de l'affichage, pas du contrat.

---

## 6. Décisions manquantes (à trancher avant implémentation)

| # | Question | Options | Recommandation | Statut (2026-12-06) |
|---|---|---|---|---|
| D-a | Slide onboarding « Scannez-le » | (1) retirer · (2) reformuler « bientôt » · (3) construire le scan (contrat backend absent) | **(2)** : honnête, zéro dépendance | **Tranchée : (3) construire le scan** — constat contractuel ci-dessous |
| D-b | Takeover d'appel plein écran | (1) overlay non dissipable · (2) améliorer le bandeau seul | **(1)** : le moment critique mérite l'exception | **Tranchée : (1) takeover plein écran** (lot D3) |
| D-c | Police Inter | (1) bundler · (2) assumer Roboto | (2) pour l'instant — zéro poids ajout, retirer le leurre | À trancher |
| D-d | Historique de tickets | (1) écran derrière l'onglet Tickets · (2) différer | (1) après confirmation du contrat `GET /tickets/history` | **Tranchée : (1)** — « Mes passages », lot D7 |
| D-e | Raccourci dernière agence sur l'accueil | (1) oui · (2) non | (1) : objectif « 3 taps » de `PRODUCT_CONTEXT.md` | À trancher |
| D-f | Feedback post-service | (1) déclencher à `ticket_done` · (2) laisser dans Assistance | (1) : le formulaire existe déjà | À trancher |
| D-g | « Mot de passe oublié » | (1) attendre contrat OTP/reset · (2) rien | (2) tant que le backend ne confirme pas l'endpoint | À trancher |

### Constat contractuel sur le scan (D-a)

Le backend expose `GET /tickets/qr/{qr_token}` (route publique) : elle valide un QR de
ticket et renvoie un **état non sensible** — numéro, statut, position, ETA, service,
agence, guichet — sans authentification, avec expiration `QR_TICKET_TTL_HOURS`.
En revanche **aucun endpoint ne permet de rattacher (claim) un ticket scanné au compte
de l'utilisateur** : le ticket scanné ne devient pas « mon ticket » (pas de suivi
WebSocket, pas de notification, pas d'annulation depuis le mobile).

Conséquence pour le lot D6 : le scan peut être construit dès maintenant en deux
niveaux, sans rien inventer :
1. **Scanneur → vue d'état** (aujourd'hui, contrat réel) : le QR affiche l'état du
   ticket scanné — utile pour un proche, ou pour vérifier un ticket imprimé ;
2. **Rattachement au compte** : bloqué tant que le backend n'expose pas de
   `POST /tickets/{id}/claim` (ou équivalent) — à proposer côté backend, jamais
   inventé côté mobile (`AGENTS.md` §2).

---

## 7. Lots proposés (ordre d'implémentation)

Chaque lot est petit, testable, réversible — conformément à `AGENTS.md` §1.

| Lot | Contenu | Fichiers principaux | Dépend de |
|---|---|---|---|
| **D0 — Design tokens** | `TondeColors` sémantique, échelle de rayons, styles de bouton, suppression des `Color(0xFF…)` recopiés | `app/theme/*`, ~12 fichiers features | — |
| **D1 — Motion de base** | Transitions GoRouter, skeletons, animations M2/M4/M8, `autovalidateMode` login | `app_router.dart`, `home_tab.dart`, `ticket_page.dart`, `login_page.dart` | — |
| **D2 — Suivi clarifié** | Progression de file (barre + `totalInQueue`), ETA « vers HH:mm », hiérarchie des boutons, QR plein écran (`detailsQrTitle`) | `queue_tracking_page.dart`, nouveau widget | D0 |
| **D3 — Takeover d'appel** | Overlay `your_turn` + `timeout_seconds`, bandeau `absent_warning`, haptique | nouveau `call_takeover.dart`, `websocket_queue_tracking_service.dart`, `queue_snapshot.dart` | D0, décision D-b |
| **D4 — Accueil & découverte** | Copie citoyenne, suppression doublons (cloche/tagline), raccourci dernière agence, skeletons listes | `home_tab.dart`, `app_fr.arb` + `rn` + `en`, `gen-l10n` | D0 |
| **D5 — Clôture & fierté** | Bandeau « service terminé » + feedback déclenché, bilan d'attente | `ticket_notification_watcher.dart`, `home_tab.dart` | D0, décision D-f |
| **D6 — Polissage** | Onboarding (D-a), login (erreur + identité), annulation enrichie | `onboarding_page.dart`, `login_page.dart`, `cancel_ticket_dialog.dart` | décisions D-a |

### Avancement

- **D0 — livré (2026-12-06)** : `lib/app/theme/tonde_colors.dart` (jetons
  d'état : `success`/`warning`/`danger`/`absent`/`neutral`/`star` + paires
  clair/sombre `pending*`, `open*`, `closed*`) et `lib/app/theme/tonde_radius.dart`
  (échelle `sm`→`pill`). Les 11 fichiers qui recopiaient les couleurs lisent
  désormais les jetons ; `QueueStatusBadge.colorFor` puise dans `TondeColors`.
  Garde-fou : `test/app/theme/tonde_colors_test.dart` échoue si un littéral
  `Color(0x…)` ou une couleur d'état Material réapparaît dans `lib/features`.
  Reste au lot : styles de bouton (thème) et adoption de `TondeRadius` hors des
  fichiers déjà touchés.
- **D3 — livré (2026-12-06)** : écran plein « C'est votre tour »
  (`lib/features/tracking/presentation/widgets/call_takeover.dart`), posé dans
  le `builder` de `TondeApp` au-dessus du routeur — il recouvre n'importe quelle
  page. Non dissipable (D-b) : il se ferme seul quand le ticket quitte `called`.
  Numéro en très grand, guichet, QR 196 px, compte à rebours de présentation,
  bandeau `absent_warning` (clés existantes `notifReminderTitle`/`Body`), vibration
  à l'apparition et à l'avertissement. Contrat : `QueueSnapshot.presentBefore`
  (calculé depuis `your_turn.timeout_seconds`, recalé par
  `absent_warning.seconds_left`, remis à zéro par un rappel) et
  `QueueSnapshot.absentWarning`, conservés à travers les `queue_update` tant que
  le statut reste `called`, effacés ensuite. Limite assumée : après un
  redémarrage, le snapshot de connexion ne transporte pas l'échéance → l'écran
  s'affiche sans compte à rebours plutôt qu'avec une échéance inventée (piste
  backend : exposer `present_before` dans `get_ws_snapshot`). Le bouton retour
  Android agit sur la page dessous ; l'écran reste affiché. Tests :
  `test/features/tracking/call_takeover_test.dart` + extensions de
  `queue_tracking_test.dart`.
- **D2a — livré (2026-12-06), demande produit** : l'écran « Détails du ticket »
  est remplacé par le pass (variante `details` de `TicketPass` : flèche de retour
  sans marque, pas de bouton « Voir les détails », numéro appelé, guichets en
  pause, heure de mise à jour, tirer pour rafraîchir). Fonctionnement **local
  d'abord** : le ticket s'affiche depuis le téléphone sans attendre le réseau,
  le serveur confirme en arrière-plan, et le flux en direct est persisté
  localement. Détails et justification : `docs/DECISIONS.md`, « Lot UX-D2a ».
- **Pass unique (2026-12-08).** Le pass est le détail : le bouton « Voir les
  détails » disparaît partout. Après la prise de ticket, la sortie est
  « Retour à l'accueil » ; dans l'onglet Tickets (variante `tab`), aucune sortie
  (la barre de navigation est là). Numéro appelé, guichets en pause, heure de
  mise à jour et glisser-pour-rafraîchir sont affichés dans toutes les
  variantes. Une estimation absente du flux n'est plus remplacée par l'ancienne
  valeur du ticket (elle était périmée).
- **D1, partie 1 (2026-12-08).** `TondeMotion` (durées ≤ 220 ms, courbes) et
  `TondePageTransitionsBuilder` : fondu + montée de 3 %, 200 ms à l'aller,
  160 ms au retour, au lieu des ~450 ms de la transition Android par défaut ;
  aucune animation si le système demande de les réduire ; iOS/macOS gardent la
  transition native (geste de retour). Formulaires de connexion et
  d'inscription : validation en direct après la première tentative d'envoi.
- **D1, partie 2 (2026-12-08).** Squelettes de chargement (`core/widgets/
  skeleton.dart`) à la place des roues : accueil (carte ticket, carrousel),
  onglet Tickets, organisations, agences, services, prise de ticket, avis.
- **D2 — terminé (2026-12-08).** « Passage prévu vers 11:05 » sous la
  progression : heure de calcul du serveur + estimation, arrondie aux 5 minutes
  **supérieures** (arriver en avance coûte moins que rater son tour), affichée
  seulement en attente et à partir de 5 minutes, jamais sans estimation du
  flux. QR plein écran : un toucher sur le QR du pass l'ouvre sur fond blanc pur
  (jusqu'à 360 px, numéro en clair dessous), avec une animation Hero ; un
  toucher ou le retour le ferme. Pas de luminosité forcée : aucune dépendance
  ajoutée pour cela.
- **D4 — livré (2026-12-08).** Copie citoyenne : « Prenez votre ticket,
  suivez votre tour » (fr/en/rn) et un texte d'accroche orienté bénéfice. La
  pastille de la cloche disparaît (le compteur reste sur l'onglet
  Notifications), le slogan n'est plus répété en bas de l'accueil. Raccourci
  **« Comme la dernière fois »** (décision D-e : oui) : le dernier établissement
  / agence / service est retenu sur le téléphone à chaque ticket
  (`ticket.last_visit`, sans expiration, survit à l'annulation) ; une carte
  sous « Aucun ticket » mène directement à la confirmation du service — deux
  touchers au lieu de cinq. Entrée en cascade de l'accueil (M8 : fondu + 8 dp,
  250 ms, décalage 40 ms).
- **D5 — livré en partie (2026-12-08).** Décision D-f : (1) déclencher l'avis.
  Après un passage servi, la carte de clôture affiche une coche verte qui
  apparaît en s'agrandissant (M6) et un bouton « Donner mon avis » qui ouvre le
  formulaire existant sur la catégorie « avis ». **Bilan d'attente non
  affiché** : le mobile ne connaît ni l'heure d'appel ni l'heure de service
  (seulement l'heure à laquelle il a constaté la clôture) — l'afficher serait
  inventer. Il faut `called_at` / `served_at` dans `TicketResponse`.
  **Mise à jour 2026-12-08 :** `TicketResponse` du backend porte déjà
  `called_at` / `served_at` / `done_at` ; le mobile les lit, les garde en
  cache et date aussi en direct l'appel (`your_turn`) et la fin
  (`ticket_done`). La carte de clôture affiche « 23 min d'attente · 6 min au
  guichet » — chaque durée seulement si ses deux bornes sont réelles. Le commit
  backend `9af4d39` ajoute ces heures au snapshot WebSocket et à `ticket_done` pour
  couvrir le cas où l'application était fermée pendant le service.
- **D1 — terminé (2026-12-08).** `TondeValueSwitcher` (M3) : sur le pass, le
  nombre de personnes avant vous, l'attente et le numéro changent en glissant
  (l'ancienne valeur part en haut, la nouvelle monte), 180 ms, rien si les
  animations sont réduites. `PressScale` (M2) : le raccourci « Comme la
  dernière fois » s'enfonce à 0,97 sous le doigt.
- **D6 — livré (2026-12-08).**
  - **Scan d'un ticket papier, niveau 1 (D-a).** « J'ai un ticket papier » sur
    l'accueil ouvre la caméra (`mobile_scanner`) : cadre de visée, ligne de
    balayage, lampe ; caméra refusée ou absente expliquée ; un QR étranger est
    signalé sans appeler le serveur. Le ticket reconnu s'affiche via la route
    publique `GET /tickets/qr/{qr_token}` : numéro, statut, personnes avant,
    attente, guichet. **Lecture seule, et dit comme tel** : le backend n'offre
    aucun rattachement au compte, donc ni alerte ni annulation. Aucune route
    de réclamation inventée. Le texte de l'onboarding 3 ne promet plus de
    « synchroniser » le ticket.
  - **Annulation** : un seul dialogue (`confirmCancelTicket`) pour l'accueil, le
    pass et l'assistance, qui montre la place perdue (« 4 personnes avant
    vous ») au-dessus du texte définitif.
  - **Connexion / inscription** : en-tête aux couleurs TONDE (dégradé de
    l'accueil, logo, slogan) ; erreur dans un bandeau avec icône, annoncé au
    lecteur d'écran.
- **D7 — livré (2026-12-08).** Décision D-d : (1) historique.
  - **« Mes passages »** dans l'onglet Tickets : journal enregistré sur le
    téléphone (clôture, annulation) et complété par `GET /tickets/history`.
    Chaque passage : numéro, service, agence, date, attente réelle ; en tête,
    l'attente moyenne quand deux passages servis au moins sont datés.
  - **Absence (étape 6)** : le temps restant pour revenir défile à la seconde
    sous l'heure limite ; « Dernière chance » quand une nouvelle absence
    annulerait le ticket ; retour refusé expliqué, bouton « Reprendre » retiré.
  - **Contrat sous-exploité (§5)** : `ticket_transferred`, `ticket_expired` et
    `priority_updated` relisent le ticket aussitôt ; un transfert fait glisser
    le pass sur le nouveau numéro. Une annulation système n'est plus présentée
    comme un passage servi. `broadcast_message` reste sans usage : aucune
    route backend ne le publie.
  - Backend : `docs/backend-patches/0002-historique-reprise-expiration.patch`
    (noms dans l'historique, `recovery_allowed` / `missed_limit`, routage de
    `ticket_expired`).

### Limites ouvertes (à régler plus tard, notées le 2026-12-06)

1. ~~**Compte à rebours de présentation après redémarrage (D3).**~~ **Côté
   mobile : corrigé le 2026-12-08.** `QueueSnapshot.fromJson` lit
   `present_before` (serveur prioritaire sur l'échéance locale) dans le
   snapshot de connexion et dans la réponse de polling. Côté backend : **fusionné
   sur `tonde-backend/main` le 2026-12-08 (commit `9af4d39`, CI verte)** —
   `present_before` dans `TicketResponse`, `get_ws_snapshot` et le scan public,
   ancré sur la dernière annonce comme le scheduler (7 tests). Actif dès le
   déploiement de ce commit ; avant, le comportement reste celui d'avant, sans
   régression.
2. ~~**Bouton retour Android pendant l'appel (D3).**~~ **Corrigé le
   2026-12-08.** L'écran d'appel crée un `ChildBackButtonDispatcher` du
   dispatcher racine de GoRouter et prend la priorité tant qu'il est affiché :
   l'appui est absorbé (petit retour haptique), la page dessous ne bouge plus.
   La priorité est rendue à la fermeture. Testé dans `call_takeover_test.dart`.

**Honnêteté d'exécution :** Flutter/Dart ne sont pas installés dans cet environnement — aucun lot ne peut
y être validé par `flutter analyze` / `flutter test` ici. La validation se fera par la CI
(`mobile-ci.yml`) ou en local, et chaque rapport de lot donnera les commandes réellement exécutées.

---

## 8. Ce qui rendra l'utilisateur fier (synthèse)

1. **Le ticket comme objet fier** — la carte-pass est déjà la meilleure pièce du design : la faire
   vibrer (roll du numéro, progression) la rend vivante.
2. **Le moment « C'est votre tour »** — un takeover digne, avec le QR prêt et le temps qu'il reste :
   c'est le souvenir que l'utilisateur raconte.
3. **La file devient visible** — une barre de progression bat un nombre : on *voit* qu'on avance.
4. **La vérité, joliment** — direct/secours, cache horodaté, ETA absente assumée : la professionnalité
   TONDE, c'est ne jamais mentir à l'écran.
5. **Le kirundi d'abord** — parler la langue de l'utilisateur dans chaque micro-copie (vérifier la
   qualité des traductions RN, encore provisoires selon `DECISIONS.md`).
6. **La clôture** — « Merci, vous avez attendu 22 minutes » + une étoile : le parcours se termine par
   du respect, pas par un écran vide.
