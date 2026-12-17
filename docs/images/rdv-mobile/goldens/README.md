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
| `new_booking_agencies.png` | Étape 1 — choix de l'agence |
| `new_booking_services.png` | Étape 2 — choix du service |
| `new_booking_calendar.png` | Étape 3 — calendrier mensuel (thème clair) |
| `new_booking_calendar_dark.png` | Idem, thème sombre |
| `new_booking_slots.png` | Étapes 3-4 — date puis créneaux (thème clair) |
| `new_booking_slots_dark.png` | Idem, thème sombre |
| `new_booking_slot_full.png` | Créneau complet, non sélectionnable |
| `new_booking_no_slot.png` | Aucun créneau ce jour |
| `new_booking_slots_error.png` | Erreur réseau du chargement des créneaux |
| `new_booking_review.png` | Étape 5 — récapitulatif avant confirmation |
| `new_booking_success.png` | Étape 6 — accusé de confirmation |
| `booking_detail_confirmed.png` | Détail d'un rendez-vous confirmé |
| `booking_detail_cancelled.png` | Détail d'un rendez-vous annulé |

## Transparence

Les cinq captures `rdv_list*.png` ont été régénérées le 2026-12-17 : l'onglet
Rendez-vous est un **corps d'onglet** (sans `Scaffold`), et la capture directe
peignait un fond transparent, replaqué en noir à la relecture. Elles sont
désormais opaques (fond clair `242,242,247`, fond sombre `14,14,18`).

Les images composées `../01.png` … `../04.png` (deux écrans par visuel,
générées par `../compose_rdv.py`) restent la version « presentation » ; ces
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
