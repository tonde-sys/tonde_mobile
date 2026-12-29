# Goldens RDV & créneaux — captures brutes

Ces images sont les **captures brutes** des écrans Rendez-vous & créneaux (lot B,
brief V2), générées par les tests `screenshots/rdv_screens_test.dart` avec les
vraies polices et les données fictives du dépôt (`MockSlotService`,
`MockBookingService`, `MockOrganizationRepository`, `FakeAuthService`).

Elles servent à relire le design écran par écran, sans téléphone.

- Surface : 390 × 844 pt, ratio 2 → 780 × 1688 px.
- Horloge figée : un jeudi de décembre, pendant les heures d'agence.

## Catalogue

| Fichier | Écran |
|---|---|
| `rdv_list.png` | Onglet Rendez-vous, rendez-vous à venir (thème clair) |
| `rdv_list_dark.png` | Idem, thème sombre |
| `rdv_list_empty.png` | Aucune réservation |
| `rdv_list_history.png` | Onglet Historique |
| `rdv_list_error.png` | Erreur réseau de la liste |
| `new_booking_agencies.png` | Étape 1/4 — institution, agence (avant sélection du service) |
| `new_booking_services.png` | Étape 1/4 — institution, agence et service |
| `new_booking_calendar.png` | Étape 2/4 — carrousel de dates centré et début des créneaux (thème clair) |
| `new_booking_calendar_dark.png` | Idem, thème sombre |
| `new_booking_slots.png` | Étape 2/4 — date et grille des créneaux (thème clair) |
| `new_booking_slots_dark.png` | Idem, thème sombre |
| `new_booking_slot_full.png` | Créneau complet, non sélectionnable |
| `new_booking_no_slot.png` | Aucun créneau disponible cette semaine |
| `new_booking_slots_error.png` | Erreur réseau du chargement des créneaux |
| `new_booking_review.png` | Étape 3/4 — « Vos informations » avant confirmation |
| `new_booking_success.png` | Étape 4/4 — « RDV confirmé » |
| `booking_detail_confirmed.png` | Détail d'un rendez-vous confirmé |
| `booking_detail_cancelled.png` | Détail d'un rendez-vous annulé |

### Lot 1 — Découverte des institutions (`discovery_screens_test.dart`)

| Fichier | Écran |
|---|---|
| `discovery_slots_institutions.png` | Créneaux groupés « Par institution » (logo, Ouverte, aperçu services) |
| `discovery_slots_services.png` | Créneaux « Par service » (cartes service + compteur de pièces) |
| `discovery_org_services.png` | Fiche entreprise — onglet Services (agences, pièces par service) |
| `discovery_org_hours.png` | Fiche entreprise — onglet Horaires (horaires du lundi au dimanche) |
| `discovery_org_info.png` | Fiche entreprise — onglet Infos (adresse, itinéraire, contacts) |
| `discovery_agency_services.png` | Services d'une agence (pièces, file, estimation, CTA RDV ≥ 44 px) |
| `discovery_service_detail.png` | Fiche service — checklist interactive des pièces (2/4 prêtes) |
| `discovery_service_detail_dark.png` | Idem, thème sombre |

Les fiches entreprise et fiche service ci-dessus sont capturées comme des routes
empilées sur Créneaux, avec la flèche de retour gauche visible en haut à gauche.

## Transparence

Les cinq captures `rdv_list*.png` ont été régénérées le 2026-12-17 : l'onglet
Rendez-vous est un **corps d'onglet** (sans `Scaffold`), et la capture directe
peignait un fond transparent, replaqué en noir à la relecture. Elles sont
désormais opaques (fond clair `242,242,247`, fond sombre `14,14,18`).

Les images composées `../01.png` … `../04.png` (générées par
`../../compose_rdv.py`) et `../05.png` … `../08.png` (générées par
`../../compose_discovery.py`) sont les versions « présentation » ; ces
fichiers sont la source écran par écran.

## Regénérer

```bash
flutter test screenshots --update-goldens
```

Le workflow `.github/workflows/design-screenshots.yml` publie les captures sur
la référence git `refs/design-shots/<branche>` (jamais sur une branche de code) :

```bash
git fetch origin +refs/design-shots/<branche>:refs/design-shots/<branche>
```
