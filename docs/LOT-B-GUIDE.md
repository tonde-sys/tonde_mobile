# Lot B — Module Rendez-vous (RDV) et Créneaux · Guide

> Module de prise de **rendez-vous** et gestion des **créneaux**.
> Supersede la restriction « ne touchez pas au lot B » : le lot B est réactivé par
> décision du propriétaire du produit. Ce document est le guide de conception :
> logiques métiers, fonctionnalités, données, règles, et découpage en tâches.

## 0. Positionnement et décision d'architecture

Le lot B comporte **deux faces**, de besoins et d'usagers distincts. Elles partagent
le même backend mais ne partagent pas la même interface.

| Face | Usager | Formulaire retenue |
|------|--------|-------------------|
| **Visiteur** | Client final (citoyen) | **App mobile Tonde** — onglet **Rendez-vous** remplaçant l'onglet **Notifications** dans la barre de navigation basse. |
| **Institution / bureau** | Personnel (agents, superviseurs) | **Application web responsive** (site admin Tonde), sur desktop/tablette au guichet et en back-office. |

**Pourquoi un site web pour l'institution :** la gestion des créneaux, des
réservations et des stats est un travail de bureau (écran large, multi-panneaux,
 saisis en tableau). L'app mobile visiteur ne doit pas en être encombrée. La face
visiteur seule est intégrée dans l'app Tonde, au profit d'une expérience compacte.

**Intégration dans l'app Tonde :** l'onglet **Notifications** de la
`TondeNavigationBar` (`lib/features/dashboard/presentation/widgets/tonde_navigation_bar.dart`,
assemblée dans `dashboard_shell.dart`) est supprimé et remplacé par un onglet
**Rendez-vous** (icône calendrier). Les notifications restent accessibles via un
badge sur l'accueil et l'historique, mais ne sont plus une destination de la barre.

---

## 1. Objectifs métier

1. Permettre à un **visiteur** de réserver un **créneau** (slot de temps) pour
   un **service** dans une **agence**, sans se présenter physiquement.
2. Permettre à l'**institution** de **configurer** des créneaux (fréquence,
   horaires, capacité, services concernés, jours d'ouverture) et d'**gérer**
   les réservations (confirmer, annuler, rappel, absence).
3. **Éviter les conflits** : un créneau ne peut être réservé que dans sa
   capacité (un créneau = N places max).
4. **Réduire les absences** : rappel automatique avant le rendez-vous, statut
   « absent » suivable, réintégration possible.
5. **Statistiques** d'usage des créneaux (occupation, taux d'absence, créneaux
   pleins/libres) dans le même esprit que l'analytics existant.

## 2. Concepts et vocabulaire

- **Organisation** — entité multi-tenant existante.
- **Agence (branch)** — lieu physique ; existante.
- **Service** — Caisse, Crédit, etc. ; existant.
- **Créneau (slot)** — plage de temps réservable pour un service, un jour donné,
  avec une **capacité** (nombre de places) et un **état** (ouvert / fermé).
- **Réservation (booking/appointment)** — lien entre un visiteur, un créneau,
  un service et une agence ; avec un **statut**.
- **Visiteur** — utilisateur final (déjà un compte Tonde identifié).

## 3. État machine des réservations

```
        (création)
            │
            ▼
   en_attente ──► confirmée ──► terminée
        │            │
        │            ├────► annulée
        │            └────► absente
        └─────────► annulée
```

- **en_attente** : réservation créée, en attente de confirmation (si l'institution
  exige une validation) ou immédiatement confirmée (si autorisé à réserver).
- **confirmée** : validée ; le créneau est consommé d'une place.
- **terminée** : le visiteur a été reçu (fusion possible avec le flux ticket).
- **annulée** : par le visiteur ou l'institution.
- **absente** : créneau arrivé, visiteur absent ; la place est libérée ou marquée.

## 4. Logiques métiers

### 4.1 Création des créneaux (institution)
- Un créneau est défini par : agence, service, date, heure de début, durée,
  **capacité**, état (ouvert/fermé).
- **Récurrence** : génération en série (par semaine, jours de semaine, horaires
  répétés) pour éviter la saisie manuelle.
- **Conflit** : deux créneaux ne peuvent pas se chevaucher sur le même service
  le même jour (vérification à la création).
- **Déactivation** : un créneau peut être fermé à tout moment ; les réservations
  existantes restent valides (ou sont notifiées selon la règle configurable).

### 4.2 Réservation (visiteur)
- Le visiteur choisit **agence → service → jour → créneau**.
- **Vérification de disponibilité** : créneau ouvert, capacité non atteinte,
  visiteur sans réservation en conflit pour le même créneau.
- **Capacité** : la place est « réservée » atomiquement (verrou pour éviter les
  sur-réservations en concours). Si plein → créneau affiché « complet ».
- **Confirmation** :
  - Modèle **direct** : la réservation est confirmée immédiatement.
  - Modèle **validation** : elle reste `en_attente` jusqu'à confirmation par
    l'institution (configuration par service/agence).

### 4.3 Annulation et modification (visiteur + institution)
- Le visiteur peut annuler sa réservation tant qu'elle n'est pas `terminée`.
- L'institution peut annuler ou modifier (déplacer) une réservation ; la place
  du créneau d'origine est relâchée.
- Annulation **avant** l'heure du créneau → libération de la place.

### 4.4 Rappel et absence
- **Rappel automatique** : notification avant le créneau (délai configurable,
  ex. 1 h avant) via le pipeline de notifications existant.
- **Arrivée du créneau** : si le visiteur n'a pas annulé et n'a pas été reçu →
  statut `absente` après échéance configurable ; la place est libérée ou marquée
  (règle configurable).
- **Absence** consommée dans les stats (taux d'absence par créneau/service).

### 4.5 Règles de capacité et de conflit
- Capacité maximale par créneau (≥ 1).
- Un visiteur ne peut avoir **qu'une** réservation `confirmée`/`en_attente`
  active pour un même service (éviter les doubles réservations).
- Vérification atomique de la place pour éviter les sur-réservations concurrents.

## 5. Fonctionnalités

### 5.1 Face visiteur (app mobile Tonde)
- **Onglet Rendez-vous** (remplace Notifications) : liste de mes rendez-vous
  (actifs, passés), résumé du prochain.
- **Nouvelle réservation** : agence → service → calendrier/jour → créneaux →
  confirmation.
- **Détail réservation** : créneau, adresse, statut, annulation.
- **Rappel** : notification avant le créneau (pipeline existant).
- **Historique** : mes réservations passées (terminées, annulées, absentes).

### 5.2 Face institution (web responsive)
- **Tableau de bord RDV** : résumé (réservations du jour, taux d'occupation,
  taux d'absence, créneaux à venir).
- **Gestion des créneaux** : création, récurrence, modification, fermeture.
- **Gestion des réservations** : liste filtrable (statut, jour, service),
  confirmer / annuler / marquer absent / relancer.
- **Configuration** : règles (modèle validation, délai rappel, règle absence,
  capacité par défaut) par agence/service.
- **Statistiques** : occupation des créneaux, taux d'absence, créneaux les plus
  demandés, répartition par service/horaire (intégration dans l'analytics).

## 6. Schéma de données (cible)

> Le backend est la source de vérité. Le schéma ci-dessous est la cible du
> module. Les tables `queue_logs`, `agencies`, `services` existantes sont
> réutilisées.

- **`slots`** (créneaux)
  - `id`, `org_id`, `agency_id`, `service_id`
  - `start_at`, `duration_minutes`, `capacity`
  - `status` (`open` / `closed`)
  - `created_at`
- **`bookings`** (réservations)
  - `id`, `org_id`, `agency_id`, `service_id`, `slot_id`
  - `visitor_user_id`, `visitor_label` (nom/téléphone libre)
  - `status` (`pending` / `confirmed` / `completed` / `cancelled` / `absent`)
  - `created_at`, `updated_at`
  - `cancelled_at`, `cancelled_by`
  - `reminder_sent_at` (pour le rappel)

## 7. API backend (contrat cible)

Routes sous `/api/v1`, isolement multi-tenant par `org_id`/`agency_id`.

**Créneaux (institution, rôle Superviseur)**
- `POST /{org}/agencies/{agency}/services/{service}/slots` — créer un créneau.
- `POST .../slots/generate` — génération par récurrence.
- `PATCH /{org}/agencies/{agency}/slots/{slot}` — modifier / fermer.
- `DELETE .../slots/{slot}` — supprimer (si sans réservation).

**Créneaux (visiteur)**
- `GET /{org}/agencies/{agency}/services/{service}/slots?date=` — créneaux
  disponibles d'un jour (capacité restante, ouvert).

**Réservations (visiteur)**
- `POST /{org}/agencies/{agency}/services/{service}/slots/{slot}/bookings` —
  réserver.
- `GET /bookings/mine` — mes réservations.
- `POST /bookings/{id}/cancel` — annuler.

**Réservations (institution)**
- `GET /{org}/agencies/{agency}/bookings?status=&date=&service_id=` — liste.
- `POST /bookings/{id}/confirm` / `{id}/cancel` / `{id}/mark-absent`.
- `POST /bookings/{id}/remind` — relancer.

**Stats**
- `GET /{org}/agencies/{agency}/rdv/stats` — occupation, absence, par service.

## 8. Intégration / découpage en tâches

Chaque tâche ci-dessous devient **une branche** et **un PR** vers `main`.
L'ordre est un ordre de dépendance : le guide et le squelette d'abord, puis le
backend, puis les deux faces, puis les stats.

> **Branche actuelle :** `arena/e2a95973-tonde-mobile`. Une fois le guide
> validé, chaque tâche est développée sur une branche dérivée et livrée par PR.

| # | Tâche | Dépendances | Contenu principal | Branche |
|---|-------|-------------|-------------------|---------|
| 1 | **Guide du module** | — | Ce document. Validée. | `arena/e2a95973-tonde-mobile` (docs) |
| 2 | **Squelette backend — schéma + modèles** | 1 | Tables `slots`, `bookings` (migrations), modèles, enums de statut. | `feat/lot-b-schema` |
| 3 | **Backend — logiques créneaux** | 2 | CRUD créneaux, récurrence, règle de conflit/capacité, endpoints visiteur (disponibilité). | `feat/lot-b-slots` |
| 4 | **Backend — logiques réservations** | 2 | Réservation atomique, confirmation, annulation, statuts, rappel/absence. Endpoints visiteur + institution. | `feat/lot-b-bookings` |
| 5 | **Backend — stats RDV** | 3,4 | Endpoints stats (occupation, absence). | `feat/lot-b-rdv-stats` |
| 6 | **App mobile — onglet Rendez-vous (remplace Notifications)** | 4 | Suppression de l'onglet Notifications de la barre, ajout de l'onglet Rendez-vous, route, écran liste de mes rendez-vous. | `feat/lot-b-mobile-tab` |
| 7 | **App mobile — flux de réservation visiteur** | 6,4 | Écran nouvelle réservation (agence→service→créneau), détail, annulation, rappel. | `feat/lot-b-mobile-booking` |
| 8 | **Web admin — squelette + gestion créneaux** | 3 | App web responsive, authentification staff, tableau de bord RDV, gestion des créneaux. | `feat/lot-b-web-slots` |
| 9 | **Web admin — gestion réservations + stats** | 4,5,8 | Liste/filtrage réservations, actions (confirmer/annuler/absent/relancer), stats RDV. | `feat/lot-b-web-bookings` |
| 10 | **L10n + goldens + images de revue** | 6–9 | Traductions (RDV/créneaux), captures goldens, image de revue 2 états, CI. | `feat/lot-b-polish` |

### 8.1 Notes sur les tâches
- **Tâche 6** : suppression de l'onglet Notifications de `dashboard_shell.dart`
  et ajout de l'onglet Rendez-vous. La notification reste accessible via badge
  sur l'accueil et un accès secondaire (historique), sans être un onglet de la barre.
- **Tâche 7** : réutiliser le pipeline de notifications existant pour le rappel.
- **Tâche 8–9** : l'app web est un nouveau dépôt/app (`tonde_web`) ou un module
  du monorepo — à confirmer selon l'organisation du code. Initialement **web
  responsive**, pas d'app native institutionnelle.

## 9. Critères d'acceptation du module

- Un visiteur peut réserver un créneau disponible et recevoir une confirmation.
- Un créneau **plein** ne peut être réservé (vérification atomique).
- Une réservation confirmée consomme une place ; l'annulation la libère.
- Le taux d'absence RDV est calculable (statut `absent` + rappel).
- L'institution peut créer des créneaux par récurrence sans saisie manuelle.
- L'onglet **Notifications** n'existe plus dans la barre ; l'onglet **Rendez-vous**
  est présent et fonctionnel sur mobile.
- L'institution a un site web responsive pour gérer créneaux + réservations + stats.
- CI verte : gen-l10n, `dart analyze`, `flutter test` + goldens.
