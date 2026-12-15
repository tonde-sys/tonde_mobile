# Lot B — Backlog d'extension RDV / Créneaux (6 tâches)

> Backlog des 6 points de renforcement du module Lot B (RDV & créneaux),
> validés par le propriétaire du produit. **Ne pas coder ce backlog en bloc** :
> chaque tâche est un objet indépendant, à prendre en charge par un membre de
> l'équipe, sur une branche dérivée de `main` (voir `docs/LOT-B-GUIDE.md` §8
> pour la convention branche/PR).
>
> **Usage pour l'équipe :**
> - Le contenu de ce document est **fixe** : il définit les tâches, les
>   références et les **obligations**. Ne pas le modifier sans accord du
>    propriétaire du produit.
> - À l'avancement, remplir **`docs/LOT-B-BACKLOG-STATUS.md`** (fichier de
>   suivi) : statut, responsable, PR, date.
> - Le vocabulaire est **obligé** : **créneaux** = slots (plages de temps),
>   **RDV** = réservations/bookings (liens visiteur→créneau). Les deux sont des
>   concepts distincts et restent séparés dans le code (dossiers
>   `lib/features/rdv/domain/entities/slot.dart` vs `booking.dart`).

## Trame commune par tâche

Chaque tâche doit être livrée avec :
1. **Références** — points d'ancrage existants (données ci-dessous) ;
2. **Obligations** — règles non négociables ; une branche qui les viole est
   à reprendre ;
3. **Critères d'acceptation** — ce qui doit être vrai à la fin.

---

## Tâche 1 — Ressources assignables aux créneaux (professionnels / salles)

**Domaine :** CRÉNEAUX (slots) · **Face :** backend + mobile

### Contexte
Un créneau est actuellement lié à agence, service, date, heure, capacité. Il
ne peut pas identifier le professionnel (avocat, médecin, agent…) ou la salle
qui recevra le visiteur. On ajoute une association **optionnelle** de
l'entité `Slot` à une **ressource** (`resource_id`, nullable). Le MVP laisse
les créneaux collectifs sans ressource possibles.

### Références
- Guide : `docs/LOT-B-GUIDE.md` §2 (vocabulaire), §6 (schéma `slots`), §7 (API).
- Mobile : `lib/features/rdv/domain/entities/slot.dart` (entité `Slot`),
  `lib/features/rdv/domain/slot_service.dart`,
  `lib/features/rdv/data/api_slot_service.dart`,
  `lib/features/rdv/data/mock_slot_service.dart`.
- Backend : `docs/backend-patches/0012-lot-b-slots-visitor-listing.patch`
  (route visiteur listing créneaux par jour — **ne pas la casser**).
- Contrat API visiteur : `GET /{org}/agencies/{agency}/services/{service}/slots?date=`
  (retourne créneaux ouverts du jour avec `remaining`/`available`).

### Obligations
- `resource_id` est **nullable** : les créneaux collectifs sans ressource
  restent possibles au MVP. **Ne pas** rendre la ressource obligatoire.
- Le champ `resource_id` est **optionnel** dans le contrat visiteur de la tâche
  0012 : la réponse continue de fonctionner sans lui.
- Une ressource est propre à une **organisation/agence** : pas de ressource
  globale ou multi-organisations.
- **Ne pas** développer la gestion complète Workforce au MVP : pas d'écran de
  gestion des ressources ni d'agenda de ressources dans l'app mobile. Le
  périmètre est la seule association `resource_id` sur le créneau.
- L'UI mobile ne doit pas exiger la ressource : créneau sans ressource =
  comportement actuel (affichage du créneau, réservation normal).

### Critères d'acceptation
- `Slot` porte `resourceId` (nullable) côté mobile ; backend expose
  `resource_id` nullable sur les créneaux.
- Le listing visiteur (route 0012) continue de retourner les créneaux sans
  ressource comme avant (tests Lot B existants toujours verts).
- Un créneau avec ressource s'affiche et se réserve comme un créneau sans
  ressource (réservation non affectée par la ressource au MVP).

---

## Tâche 2 — Consommation de capacité : les réservations en attente bloquent la place

**Domaine :** RDV (réservations) · **Face :** backend + mobile

### Contexte
Une réservation **confirmée** consomme une place. Mais une réservation **en
attente** (`pending`) ne bloque rien aujourd'hui : plusieurs demandes
pourraient dépasser la capacité avant confirmation. Le MVP doit faire
bloquer temporairement une place par réservation `pending`, avec **durée
maximale de validation** et **expiration automatique** libérant la place.

### Références
- Guide : `docs/LOT-B-GUIDE.md` §3 (machine à états), §4.2 (réservation),
  §4.5 (capacité/conflit).
- Mobile : `lib/features/rdv/domain/entities/booking.dart`
  (`BookingStatus.isActive` = `pending || confirmed`),
  `lib/features/rdv/data/api_booking_service.dart`,
  `lib/features/rdv/presentation/controllers/booking_flow_controller.dart`,
  `lib/features/rdv/data/mock_slot_service.dart` (démo : dernier créneau
  complet).
- Contrat API : `POST /{org}/agencies/{agency}/services/{service}/slots/{slot}/bookings`,
  `POST /{org}/bookings/{id}/cancel`, disponibilité
  `{id, ..., remaining, available}`.

### Obligations
- Une réservation `pending` **doit** consommer/bloquer une place du créneau
  **temporairement**, avec **durée maximale de validation** configurée
  (délai à définir avec le produit, ex. 15 min).
- **Ne pas** changer la consommation des réservations `confirmed` :
  confirmée = place consommée, annulation = place libérée (règle existante
  intacte).
- **Expiration automatique** : à échéance, la réservation `pending` est
  rejetée/libérée sans intervention manuelle. Ne pas introduire un statut
  hors de la machine à états du guide §3 (réutiliser `cancelled` avec une
  raison d'expiration, ou proposer une modification validée du guide).
- **Ne pas** modifier le comportement d'affichage du créneau plein côté
  visiteur : créneau plein (`available == false`) non réservable.
- L'atomicité de la réservation (blocage/déblocage concurrents) est couverte
  par la **tâche 6** ; cette tâche définit le **comportement**, pas l'implémentation
  de la transaction.

### Critères d'acceptation
- Test : créneau de capacité N reçoit N réservations `pending` → le (N+1)-ème
  est refusé.
- Une réservation `pending` expirée libère la place : créneau à nouveau
  réservable.
- Statut `pending` visible côté visiteur avec indication du délai de
  validation (si le produit le demande en UI).
- Tests Lot B existants toujours verts.

---

## Tâche 3 — Gestion des récurrences renforcée (fêtes, fermetures, absences)

**Domaine :** CRÉNEAUX (slots) · **Face :** backend + web admin

### Contexte
La génération hebdomadaire existe déjà. Il faut aussi prévoir : jours fériés,
fermetures exceptionnelles, horaires spéciaux, absences d'un professionnel,
fermetures exceptionnelles d'agence. **Distinction fondamentale** : les
**règles récurrentes** (calendrier d'ouverture habituel) décrivent les
disponibilités ; les **créneaux matérialisés** (enregistrements dans `slots`)
sont les disponibilités réservables. Ne pas fusionner les deux.

### Références
- Guide : `docs/LOT-B-GUIDE.md` §4.1 (création/récurrence/désactivation),
  §7 (API institution : créer, générer, modifier, fermer).
- Backend : route de génération `POST /{org}/agencies/{agency}/services/{service}/slots/generate`
  et CRUD créneaux (institution, rôle Superviseur).
- Mobile : `lib/features/rdv/domain/entities/slot.dart` (le créneau
  matérialisé reste la seule entité réservable côté visiteur).

### Obligations
- **Distinguer règles récurrentes et créneaux matérialisés** : les jours
  fermés/fériés/exceptionnels sont des **règles**, pas des créneaux. Ne pas
  insérer de créneaux sur ces jours.
- **Ne pas générer** de créneaux sur : jours fériés, jours
  exceptionnellement fermés, fermetures d'agence, horaires spéciaux qui
  excluent la plage.
- Absence de professionnel (liée à **tâche 1**) : un créneau assigné à une
  ressource absente doit être **fermé/exclu** de la génération (ou marqué
  non réservable), sans casser les réservations existantes.
- **Ne pas modifier** les routes visiteurs (`GET .../slots?date=`) : le
  listing visiteur consomme les créneaux **matérialisés** ; les règles ne
  sont pas exposées aux visiteurs.
- Conserver la génération hebdomadaire existante (récurrence par semaine,
  jours de semaine, horaires répétés).

### Critères d'acceptation
- Génération sur une plage avec jour férié → pas de créneau ce jour.
- Fermeture exceptionnelle d'agence → créneaux de la période non générés
  (ou fermés si déjà matérialisés).
- Un créneau matérialisé reste consultable et réservable par le visiteur
  (si ouvert) : les règles sont une couche de génération, pas une
  substitution.
- Tests Lot B existants toujours verts.

---

## Tâche 4 — Notifications : la cloche reste sur l'accueil (accès conservé)

**Domaine :** MOBILE (navigation / UX) · **Face :** mobile

### Contexte
L'accès aux notifications n'est **pas** supprimé complètement. La cloche en
haut à droite de l'**écran d'accueil** reste, montre aux clients s'ils ont
des notifications non lues, et ouvre l'écran des notifications. C'est
précisément pour cela que l'onglet Notifications a été retiré de la **barre
de navigation basse** : l'**onglet Rendez-vous** occupe une place dans la
navigation principale.

### Références
- `lib/features/dashboard/presentation/pages/home_tab.dart` — cloche dans
  `BrandHeader.trailing` (icône `Icons.notifications_none_rounded`). **À
  vérifier** : actuellement cette icône pilote `onRendezvous` (entrée
  Rendez-vous), pas l'écran notifications.
- `lib/features/dashboard/presentation/pages/dashboard_shell.dart` — barre
  de navigation (onglets : Accueil, Tickets, **Rendez-vous**, Assistance,
  Plus) ; l'**onglet Notifications n'existe plus** dans la barre.
- `lib/features/dashboard/presentation/widgets/tonde_navigation_bar.dart`.
- `lib/features/dashboard/presentation/pages/notifications_tab.dart` —
  écran notifications existant (historique par jour, lecture, balayage).
- `lib/features/notifications/presentation/controllers/notification_providers.dart`
  — `unreadNotificationsProvider` (compteur non lu),
  `notificationCenterProvider`.
- `lib/app/router/app_routes.dart` — routes de l'app.

### Obligations
- **La cloche reste sur l'écran d'accueil** (en haut à droite, `BrandHeader`)
  et **ouvre l'écran des notifications** (`NotificationsTab` / écran existant)
  avec un **badge** des notifications non lues.
- **Ne pas** remettre l'onglet Notifications dans la barre de navigation
  basse : l'**onglet Rendez-vous** occupe la place dans la navigation
  principale (5 onglets : Accueil, Tickets, Rendez-vous, Assistance, Plus).
- **Ne pas** confondre les deux entrées : la cloche = notifications ;
  l'entrée Rendez-vous = onglet Rendez-vous. Les deux actions restent
  distinctes sur l'accueil.
- **Ne pas** toucher le pipeline de notifications existant (le rappel RDV
  en dépend — guide §4.4).
- Conserver l'historique des notifications (écran existant) accessible via
  la cloche, sans que cela revienne dans la barre.

### Critères d'acceptation
- Cloche visible sur l'accueil, avec badge des non-lues (0 = pas de badge).
- La cloche ouvre l'écran des notifications (historique existant).
- L'onglet Rendez-vous est présent dans la barre de navigation (5 onglets,
  aucun onglet Notifications).
- Le rappel RDV (pipeline existant) n'est pas affecté.

---

## Tâche 5 — Réservations effectuées par le personnel (staff_created)

**Domaine :** RDV (réservations) · **Face :** backend + web admin

### Contexte
Le modèle suppose que chaque visiteur possède un compte TONDE (réservation
autonome depuis l'app mobile). Il faut aussi prévoir les réservations
enregistrées par un réceptionniste/agent (téléphone, guichet) : deux
**origines** — `self_service` (client) et `staff_created` (agent). Pour les
visiteurs sans compte TONDE, une **identité de contact minimale et
contrôlée**.

### Références
- Guide : `docs/LOT-B-GUIDE.md` §3 (machine à états), §7 (API réservations
  institution), §5.2 (face institution).
- Mobile : `lib/features/rdv/domain/entities/booking.dart` (entité `Booking`),
  `lib/features/rdv/data/api_booking_service.dart`
  (réservation visiteur `POST .../slots/{slot}/bookings`).
- Backend : `docs/backend-patches/` (routes visiteur `GET /bookings/mine`,
  `POST /bookings/{id}/cancel`).

### Obligations
- Ajouter un champ **origine obligatoire** sur la réservation :
  `self_service` (réservation autonome, app mobile) vs `staff_created`
  (réservation enregistrée par un agent).
- **Ne pas** modifier le flux visiteur (tâche 7) : `self_service` reste le
  chemin de l'app mobile. `staff_created` est créé **via web admin** (face
  institution), pas via l'app mobile visiteur.
- Visiteur sans compte TONDE : identité de contact **minimale et
  contrôlée** (visiteur label + contact : nom/téléphone/email validés).
  **Ne pas** créer automatiquement un compte TONDE.
- Les réservations `staff_created` respectent la **machine à états** §3 et
  les **règles de capacité** (tâche 2) exactement comme les réservations
  `self_service`.
- Les permissions sur ces réservations sont couvertes par la **tâche 6**.

### Critères d'acceptation
- Une réservation `staff_created` peut être créée sans compte TONDE, avec
  une identité de contact validée.
- L'origine (`self_service` / `staff_created`) est affichée et traçable.
- Les réservations `staff_created` consomment/libèrent une place comme les
  `self_service` (tests de capacité de la tâche 2 applicables).
- Flux visiteur (tâche 7) inchangé.

---

## Tâche 6 — Protections techniques renforcées (multi-tenant, atomicité, audit)

**Domaine :** TRANSVERSE (backend + architecture) · **Face :** backend

### Contexte
TONDE repose sur une architecture **multi-tenant**. Ces exigences
s'appliquent à tout le module RDV/créneaux et sont non négociables :
transactions atomiques, idempotence, isolement inter-organisations,
permissions, fuseau horaire, journalisation, tâches automatiques fiables.

### Références
- Guide : `docs/LOT-B-GUIDE.md` §4.2 (capacité atomique), §4.5 (conflit),
  §7 (API, isolement par `org_id`/`agency_id`).
- Backend : `docs/backend-patches/` (Lot B 0008–0012) ; tests Lot B
  existants (17 passants).
- Mobile : `lib/core/network/` (client API, org dans l'URL) ;
  `lib/features/rdv/data/api_booking_service.dart`.

### Obligations
- **Transaction PostgreSQL atomique** pour la réservation : blocage de la
  place (créneau plein → refus) en une transaction, sans sur-réservation
  concurrente.
- **Protection contre les doubles soumissions** : clé d'**idempotence**
  (ex. `Idempotency-Key`) sur la création de réservation.
- **Isolation stricte des données entre organisations** : `org_id`/`agency_id`
  partout ; une réservation/créneau n'est jamais visible hors de son
  organisation.
- **Contrôle des permissions sur chaque réservation** : visiteur = ses
  propres réservations ; institution = selon le rôle (Superviseur/agent).
- **Fuseau horaire de chaque agence** : les calculs de créneaux et rappels
  respectent le fuseau de l'agence, pas un fuseau unique/UTC brut.
- **Journalisation** des modifications et annulations (qui, quoi, quand).
- **Tâches automatiques fiables et idempotentes** pour les rappels et les
  absences (ne pas envoyer deux fois un rappel, ne pas marquer deux fois
  absent).
- **Ne pas casser** les tests Lot B existants (17 passants) et le contrat
  API visiteurs (tâche 0012).

### Critères d'acceptation
- Test de concurrence : 2 réservations simultanées sur un créneau à 1 place
  → exactement 1 acceptée.
- Double soumission avec la même clé d'idempotence → 1 seule réservation.
- Accès inter-organisations refusé (test d'isolement).
- Rappel envoyé une seule fois ; absence marquée une seule fois (tests
  d'idempotence des tâches).
- Journalisation des modifications/annulations consultable.
- Tests Lot B existants toujours verts.

---

## Ordre de prise en charge (recommandé)

Les tâches 2, 5 et 6 portent sur **RDV/réservations** ; les tâches 1 et 3 sur
**créneaux** ; la tâche 4 est **mobile**. Dépendances suggérées :

1. **Tâche 6** (protections) — fondations backend, à engager tôt.
2. **Tâche 1** (ressources) — créneaux, indépendante.
3. **Tâche 3** (récurrences) — créneaux, dépend de la notion de ressource
   (tâche 1) pour les absences de professionnel.
4. **Tâche 2** (capacité pending) — RDV, dépend des protections (tâche 6)
    pour l'atomicité.
5. **Tâche 5** (staff_created) — RDV, dépend de tâche 2 (capacité) et
   tâche 6 (permissions).
6. **Tâche 4** (cloche notifications) — mobile, indépendante, prioritaire
   pour la UX (validation visuelle rapide).

Suivre l'avancement dans `docs/LOT-B-BACKLOG-STATUS.md`.
