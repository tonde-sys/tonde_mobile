# Tâches mobile (Flutter) — état au 21 décembre 2026

**Ce fichier est l'unique source de vérité pour l'état des tâches de ce dépôt.**
Il rassemble les actions issues de l'analyse de l'écosystème TONDE (21/12/2026).
Chaque tâche est autonome : un développeur peut la prendre sans relire l'analyse.

## Mode d'emploi

1. Choisir une tâche au statut `⬜ À faire` (les `P0` d'abord).
2. Créer une branche depuis `main` et ouvrir une PR.
3. Dès l'ouverture de la PR : mettre à jour la ligne du tableau (`🔵 En cours`, n° de PR,
   responsable, date). Après fusion : `✅ Terminé`.
4. Vérifier les critères d'acceptation avant de demander la revue.
5. Avant de pousser : `flutter analyze`, vérification l10n, `flutter test`.
6. Les tâches marquées « Dépend de B-xx » sont côté backend (`D:/TONDE/tonde-backend/tonde-backend/TACHES.md`).

## Légende

- ⬜ À faire — pas encore prise en charge
- 🔵 En cours — branche ouverte, PR en revue
- ✅ Terminé — PR fusionnée sur `main`
- 🛑 Bloqué — dépendance externe (note obligatoire)

## Vue d'ensemble

| ID | Tâche | Priorité | Statut | PR | Responsable | Date | Notes |
|----|-------|----------|--------|----|-------------|------|-------|
| M-01 | Supprimer le numéro de ticket inventé hors ligne | P0 | ⬜ À faire | — | — | — | — |
| M-02 | Créer un keystore de release et signer l'APK | P0 | ⬜ À faire | — | — | — | — |
| M-03 | Activer l'OTP téléphone après essai réel | P1 | ⬜ À faire | — | — | — | Code déjà présent sous flag |
| M-04 | Valider le push FCM sur appareil réel | P1 | ⬜ À faire | — | — | — | Code déjà présent |
| M-05 | Publier une version alignée (APK `dist/` périmé) | P1 | ⬜ À faire | — | — | — | `tonde-v1.0.4+6.apk` |
| M-06 | Brancher disponibilité mensuelle et filtre `published` | P1 | ⬜ À faire | — | — | — | Dépend de B-06 |
| M-07 | Lot B — Ressources assignables | P1 | ⬜ À faire | — | — | — | Détail : `docs/LOT-B-BACKLOG.md` |
| M-08 | Lot B — Capacité des pending | P1 | ⬜ À faire | — | — | — | Détail : `docs/LOT-B-BACKLOG.md` |
| M-09 | Lot B — Récurrences renforcées | P1 | ⬜ À faire | — | — | — | Détail : `docs/LOT-B-BACKLOG.md` |
| M-10 | Lot B — Réservations `staff_created` | P1 | ⬜ À faire | — | — | — | Détail : `docs/LOT-B-BACKLOG.md` |
| M-11 | Lot B — Protections techniques | P1 | ⬜ À faire | — | — | — | Détail : `docs/LOT-B-BACKLOG.md` |
| M-12 | Publication iOS | P1 | 🛑 Bloqué | — | — | — | Compte Apple Developer payant requis |
| M-13 | Types et test de contrat depuis OpenAPI | P1 | ⬜ À faire | — | — | — | Dépend de B-08 |

### Déjà fait (hors liste, ne pas recréer)

- Cloche de notifications (lot B, tâche 4, PR #17, 16/12/2026).
- Push FCM : `firebase_messaging`, `PUT /auth/me/fcm-token`, multi-appareils, `onTokenRefresh`, `onMessageOpenedApp`, handler arrière-plan.
- OTP téléphone : routes `/auth/register/phone` et `/auth/verify-otp` branchées, derrière `TONDE_FEATURE_PHONE_OTP` (`lib/core/config/app_config.dart`).
- CI mobile (analyse, l10n, tests) et workflow de release sur tag.
- WebSocket avec repli polling, création idempotente, refresh token mutualisé, Hive + `flutter_secure_storage`.
- Lot B V2 parcours visiteur (calendrier, créneaux, récapitulatif, confirmation).

> Note : `docs/LOT-B-BACKLOG-STATUS.md` reste le document de détail des tâches Lot B
> (obligations, références). L'état officiel est tenu dans le tableau ci-dessus.

---

## Détail des tâches

### M-01 — Supprimer le numéro de ticket inventé hors ligne · P0

**Problème.** Hors ligne, `CachedTicketService` crée un ticket local avec un numéro inventé
`L-<timestamp>` (`lib/features/tickets/data/cached_ticket_service.dart:161`). Cela contredit la
promesse produit « ne jamais inventer un numéro » : l'utilisateur peut se présenter au guichet
avec un numéro qui n'existe pas côté serveur.

**À faire.**
- Remplacer le ticket local par un état honnête « demande en attente d'envoi » (sans numéro, sans
  position ni ETA inventées), ou par une action mise en file (outbox avec `client_action_id`)
  qui crée réellement le ticket au retour du réseau.
- Ne jamais afficher de numéro, de position ou d'ETA qui ne viennent pas du serveur.
- Adapter l'écran de suivi, la reprise d'application et la récupération d'un éventuel
  `TICKET_ALREADY_ACTIVE`.
- Ajouter des tests unitaires et widgets pour le cas hors ligne, le retour réseau et le cas
  « création refusée par le serveur ».

**Critères d'acceptation.**
- Aucune chaîne `L-` ni numéro généré localement ne peut atteindre l'interface.
- Au retour du réseau, le ticket est créé une seule fois (idempotence) ou l'utilisateur voit une
  erreur explicite.
- Tests existants verts.

**Fichiers.** `lib/features/tickets/data/cached_ticket_service.dart`, écrans de ticket concernés, tests.

---

### M-02 — Créer un keystore de release et signer l'APK · P0

**Problème.** Le keystore de release est absent : l'APK de release est signé avec la clé de debug
et n'est pas publiable sur le Play Store (et une clé de debug change d'une machine à l'autre).

**À faire.**
- Générer un keystore de release (Android) et le stocker hors du dépôt (`keystore.properties`
  ignoré par git, secrets CI).
- Configurer `android/app/build.gradle(.kts)` pour signer `release` avec cette clé ; garder la
  signature debug uniquement pour les builds locaux.
- Ajouter les secrets dans le workflow de release (`mobile-ci.yml` / release) et documenter la
  procédure de génération et de sauvegarde de la clé (sans jamais la committer).
- Vérifier l'APK signé : `apksigner verify --print-certs`.

**Critères d'acceptation.**
- L'APK de release est signé avec la clé de release, pas la clé de debug.
- Aucun secret ni keystore dans le dépôt.
- La CI produit un APK signé sur tag.
- Procédure documentée dans `docs/`.

**Fichiers.** `android/app/build.gradle*`, secrets GitHub, workflow de release, `docs/`.

---

### M-03 — Activer l'OTP téléphone après essai réel · P1

**Problème.** Les routes `/auth/register/phone` et `/auth/verify-otp` sont branchées, mais le flag
`TONDE_FEATURE_PHONE_OTP` est à `false` par défaut (`lib/core/config/app_config.dart:82`) : la
fonctionnalité est inactive dans les builds actuels et n'a pas été validée de bout en bout avec
le vrai envoi SMS.

**À faire.**
- Tester le parcours complet sur appareil réel avec le backend déployé et la passerelle SMS
  (réception du code, expiration, mauvais code, renvoi, blocage après N tentatives).
- Vérifier que les parcours e-mail existants ne régressent pas.
- Activer le flag par défaut (ou au moins en staging) une fois validé, et documenter les flags.
- Prévoir la traduction des écrans OTP (FR / kirundi / EN) et le test d'alignement ARB.

**Critères d'acceptation.**
- Le parcours inscription/connexion par téléphone fonctionne sur appareil réel avec SMS.
- Le flag est activé là où convenu et documenté.
- Tests et l10n verts.

**Fichiers.** `lib/core/config/app_config.dart`, `lib/features/auth/data/api_auth_service.dart`, écrans auth, tests, docs.

---

### M-04 — Valider le push FCM sur appareil réel · P1

**Problème.** Le push FCM est implémenté (enregistrement du token, multi-appareils, gestion des
messages), mais il n'est pas prouvé sur appareil réel : réception app ouverte, app en arrière-plan,
app tuée, clic sur notification qui ouvre le bon ticket. Sans cette preuve, la promesse « être
notifié quand mon tour arrive » reste non vérifiée.

**À faire.**
- Configurer un projet Firebase réel (ou vérifier celui de l'équipe) et un appareil Android de test.
- Vérifier : token enregistré (`PUT /auth/me/fcm-token`), réception des événements d'appel,
  d'avertissement d'absence et de fin, comportement app tuée, ouverture via notification.
- Vérifier la rotation de token (`onTokenRefresh`) et la désinscription à la déconnexion.
- Documenter la procédure de configuration Firebase et les limites iOS (voir M-12).
- Corriger les écarts trouvés (permissions Android 13+, canal de notification, bannière si refusé).

**Critères d'acceptation.**
- Un ticket appelé sur le backend réel déclenche une notification reçue sur appareil réel.
- Le clic ouvre le suivi du bon ticket.
- Procédure documentée dans `docs/`.

**Fichiers.** `lib/features/notifications/data/push_service.dart`, configuration Android/iOS, tests, docs.

---

### M-05 — Publier une version alignée (APK `dist/` périmé) · P1

**Problème.** La version de l'application est `1.1.1+15` (`pubspec.yaml`) alors que `dist/`
contient encore `tonde-v1.0.4+6.apk`. Le lien de téléchargement de la landing web pointe donc
probablement vers une version ancienne.

**À faire.**
- Générer l'APK release de la version courante via le workflow de release (après M-02).
- Remplacer l'APK périmé de `dist/` (ou le supprimer s'il est distribué par les releases GitHub)
  et mettre à jour le lien de téléchargement côté `tonde-web` (`/app`).
- Vérifier le numéro de version affiché dans l'application et l'APK.

**Critères d'acceptation.**
- L'APK distribué porte la version `pubspec.yaml` et est signé release.
- Le lien web télécharge cette version.

**Fichiers.** `dist/`, `pubspec.yaml`, workflow de release, `D:/TONDE/tonde-web` (lien APK).

---

### M-06 — Brancher disponibilité mensuelle et filtre `published` · P1

**Problème.** Deux informations manquent au contrat backend et sont déclarées côté client :
`SlotService.availableDates(...)` renvoie `null` (calendrier utilisable mais sans pastilles de
disponibilité fiables) et le champ `published` n'existe pas. Voir
`docs/LOT-B-BACKLOG-STATUS.md`, section « Bloqueurs de contrat (backend) ».

**À faire.**
- Dépend de **B-06** (route de disponibilité mensuelle + champ `published` côté backend).
- Brancher `ApiSlotService.availableDates` sur la nouvelle route et afficher les jours
  réellement disponibles dans `booking_calendar_page.dart`.
- Utiliser le champ/filtre `published` pour le listing des créneaux.
- Garder le comportement actuel (information « non communiquée ») si le backend déployé ne
  propose pas encore la route (404/422).

**Critères d'acceptation.**
- Le calendrier affiche les vrais jours disponibles d'un mois avec un seul appel.
- Un mois vide renvoie une liste vide, jamais `null`.
- Tests de service et widgets mis à jour.

**Fichiers.** `lib/features/.../slot_service.dart` (API slot), `booking_calendar_page.dart`, tests.

---

### M-07 à M-11 — Lot B restant (5 tâches) · P1

**Problème.** Le suivi du lot B (`docs/LOT-B-BACKLOG-STATUS.md`) montre 5 tâches encore
`⬜ À faire` sur 6 (la cloche de notifications est terminée). Elles sont nécessaires pour
vendre le module RDV/créneaux complet.

| ID | Tâche | Référence |
|----|-------|-----------|
| M-07 | Ressources assignables | `docs/LOT-B-BACKLOG.md` (tâche 1) |
| M-08 | Capacité des pending | `docs/LOT-B-BACKLOG.md` (tâche 2) |
| M-09 | Récurrences renforcées | `docs/LOT-B-BACKLOG.md` (tâche 3) |
| M-10 | Réservations `staff_created` | `docs/LOT-B-BACKLOG.md` (tâche 5) |
| M-11 | Protections techniques | `docs/LOT-B-BACKLOG.md` (tâche 6) |

**À faire.**
- Lire les obligations et critères d'acceptation détaillés dans `docs/LOT-B-BACKLOG.md` et
  `docs/LOT-B-GUIDE.md` avant de commencer.
- Créer une branche et une PR par tâche, référencer l'ID (M-07, etc.) dans le titre.
- Certaines tâches touchent aussi le backend ou le web (voir `docs/LOT-B-WEB-ARCHITECTURE.md`) :
  vérifier le périmètre dans la PR et créer la tâche correspondante dans l'autre dépôt si besoin.
- Mettre à jour le tableau de ce fichier (et non un autre) pour l'état.

**Critères d'acceptation.** Ceux de chaque tâche dans `docs/LOT-B-BACKLOG.md`.

---

### M-12 — Publication iOS · P1 · 🛑 Bloqué

**Problème.** La publication iOS est bloquée faute de compte Apple Developer payant. Aucun
travail de code ne peut lever ce blocage.

**À faire (quand le compte existe).**
- Configurer la signature iOS, les certificats et profils, les secrets CI.
- Vérifier le push APNs (en plus de FCM) et les informations de confidentialité App Store.
- Publier une build TestFlight puis App Store.

**Blocage.** Compte Apple Developer payant requis. Retirer `🛑 Bloqué` quand le compte est actif.

**Fichiers.** `ios/`, workflow de release, docs.

---

### M-13 — Types et test de contrat depuis OpenAPI · P1

**Problème.** Les DTO sont recopiés à la main (`ticketFromBackend` et autres), donc les dérives
ne se voient qu'à l'exécution. Le backend ne publie pas encore de contrat versionné.

**À faire.**
- Dépend de **B-08** (contrat OpenAPI versionné généré par le backend).
- Générer les modèles Dart depuis `openapi.json` (ou un script de vérification des champs
  utilisés), et ajouter un test qui échoue quand le contrat change sans mise à jour du client.
- Vérifier au passage le mapping des priorités et des statuts (aligné avec la décision B-12).

**Critères d'acceptation.**
- Un test de contrat échoue si un champ utilisé par le mobile disparaît ou change de type.
- La commande de régénération est documentée.

**Fichiers.** Script/outillage contrat, `lib/features/tickets/data/` (mapping), tests.

---

## Dépendances backend

| Tâche backend | Impact mobile | Tâche mobile liée |
|---------------|---------------|-------------------|
| B-06 — disponibilité mensuelle + `published` | Calendrier et listing | M-06 |
| B-08 — contrat OpenAPI | Types et test de contrat | M-13 |
| B-02 — ticket WS éphémère | Connexion WebSocket (jeton dans l'URL) | à prévoir avec le backend |

Référence : `D:/TONDE/tonde-backend/tonde-backend/TACHES.md`.
