# Lot B — Suivi du backlog RDV / Créneaux (6 tâches)

> **Fichier à remplir par l'équipe.** Lorsqu'une tâche est terminée (PR
> fusionné sur `main`), mettre à jour la ligne correspondante :
> **Statut** → `Terminé`, **PR** → numéro du PR, **Date** → date de fusion,
> **Responsable** → qui l'a prise en charge.
>
> Le détail des tâches, références et obligations est dans
> **`docs/LOT-B-BACKLOG.md`**. Ce fichier ne contient que le suivi d'état.

## État global

| Tâche | Domaine | Statut | PR | Date | Responsable | Notes |
|-------|---------|--------|----|------|-------------|-------|
| 1 — Ressources assignables | Créneaux | 🔵 En cours | backend #23, #24, mobile #26 | — | WorkBuddy | `resource_id` exposé dans le contrat slot et mobile (PR mobile #26) ; UI d'affectation web dans `tonde-web` |
| 2 — Capacité des pending | RDV | 🔵 En cours | backend #23, #24, mobile #26 | — | WorkBuddy | `pending` compte dans `booked_count` / capacité bloquée ; TTL 15 min si confirmation requise ; géré côté mobile (PR #26) |
| 3 — Récurrences renforcées | Créneaux | 🔵 En cours | à ouvrir | — | WorkBuddy | Règles fériés/fermetures/horaires spéciaux/absences en cours (backend + UI web T3) |
| 4 — Cloche notifications | Mobile | ✅ Terminé | #17 | 2026-12-16 | Arena Agent | Cloche + badge non lues sur l'accueil ; fusionnée avec alertes de créneaux libérés et push RDV (mobile #26) |
| 5 — Réservations staff_created | RDV | 🔵 En cours | backend #24, mobile #26 | — | WorkBuddy | `origin` (`self_service`/`staff_created`) exposé et affiché côté mobile (PR #26) ; formulaire web `tonde-web` (T5) en cours |
| 6 — Protections techniques | Transverse | 🔵 En cours | backend #23, #24, #25, mobile #26 | — | WorkBuddy | Idempotence `Idempotency-Key` côté client (PR mobile #26), concurrence atomique, isolement `org_id`, fuseau agence, audit |

## Legend des statuts

- ⬜ À faire — pas encore prise en charge
- 🔵 En cours — branche en développement, PR ouvert
- ✅ Terminé — PR fusionné sur `main`, critères d'acceptation vérifiés
- 🛑 Bloqué — à résoudre (note obligatoire dans `Notes`)

## Instructions pour l'équipe

1. Choisir une tâche libre (statut ⬜).
2. Créer une **branche dérivée de `main`** (convention §8 du
   `docs/LOT-B-GUIDE.md`), respecter les **obligations** de la tâche dans
   `docs/LOT-B-BACKLOG.md` (non négociables).
3. Ouvrir un **PR vers `main`**, référencer la tâche dans le titre (ex.
   `lot-b/1 : ressources assignables aux créneaux`).
4. Mettre à jour **la ligne de la tâche** dans ce fichier au statut `🔵 En
   cours` (PR + responsable) dès l'ouverture, puis `✅ Terminé` après fusion.
5. Les **critères d'acceptation** de la tâche sont vérifiés avant fusion.

## Bloqueurs de contrat (backend)

Le parcours visiteur (lot B V2, branche `arena/f13786ef-tonde-mobile`) est
livré côté mobile. Deux informations manquent au contrat backend ; elles sont
déclarées côté client plutôt qu'inventées.

1. **Disponibilité par mois** — aucune route ne liste les jours disponibles
   d'un mois ; le listing est journalier (`GET /{org}/agencies/{agency}/
   services/{service}/slots?date=`). Interroger le mois jour par jour
   reviendrait à un appel par jour.
   → `SlotService.availableDates(...)` est déclarée et prête ; `ApiSlotService`
   renvoie `null` (information **non communiquée**, à ne pas confondre avec un
   mois vide `{}`). Le calendrier reste utilisable : tous les jours futurs
   restent sélectionnables et la légende l'indique.
2. **Créneau « publié »** — le contrat n'expose ni champ `published` ni
   filtre. Le listing public ne renvoie que des créneaux visibles par le
   visiteur (statuts `open` / `closed`), donc les états disponibles sont
   `available` (réservable) et `status` (fermé). Le tri chronologique, non
   garanti par le contrat, est assuré côté client.

## Lot B V2 — parcours visiteur (livré)

- **A1** — Calendrier mensuel de l'étape 3 (`booking_calendar_page.dart`) :
  mois lundi → dimanche, pastilles de disponibilité, jours passés et mois
  verrouillés, navigation de mois, squelette, erreur, mois vide, légende,
  horloge injectée (`rdvClockProvider`).
- **A2** — Créneaux du jour : contexte agence / service / date en toutes
  lettres, tri horaire garanti, états disponible / complet / fermé,
  « Continuer » actif seulement sur un créneau réservable.
- **A3** — Continuité calendrier → créneaux → récapitulatif → confirmation,
  couverte par les tests widgets.
- **B1 / B2** — Réglages institution et calendrier institutionnel : hors
  périmètre mobile, à traiter dans `tonde-web` / le backend (voir
  `docs/LOT-B-WEB-ARCHITECTURE.md`).
