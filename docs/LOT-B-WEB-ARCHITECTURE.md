# Lot B — Architecture web (dashboard institution) · RDV + Créneaux

> Fichier de référence **capturant la vision et les décisions** pour les
> tâches 8 et 9 du `LOT-B-GUIDE.md` (web admin : gestion créneaux + gestion
> réservations/stats). Ce document est le **fil conducteur** : on ne perd ni
> la vision, ni le modèle d'autorisations, ni le choix de domaine. Il est
> maintenu à jour à chaque décision.
>
> Statut : **validé par le propriétaire du produit** (décisions § ci-dessous).

---

## 0. Vision de Tonde (correction de vocabulaire)

**Tonde n'est pas « juste une file d'attente ».** « Tonde » veut dire *file* en
kirundi, mais la **vision** est bien plus large :

> **Tonde doit devenir une référence pour les entreprises** — un accompagnateur
> numérique qui aide les institutions à gérer leurs interactions avec leurs
> clients. Le cœur est la **connexion institution ↔ client**.

Conséquences :
- La plateforme est **multi-modules** : file d'attente, **RDV**, **créneaux**,
  Workforce, diffusion, stats… aujourd'hui et demain.
- Chaque module peut être adopté **indépendamment**. **RDV et créneaux** sont
  deux modules **distincs** qui peuvent exister/être utilisés par une
  institution, un service, un bureau ou un cabinet **sans aucune gestion de
  file d'attente** — tout en réutilisant les algorithmes backend pour une
  gestion optimale des rendez-vous et créneaux.
- Le landing (`tonde.com`) présente ces modules comme des capacités
  autonomes ; le dashboard (`dashboard.tonde.com`) est l'espace d'administration.

---

## 1. Choix de domaine (décision)

**Décision : un seul dashboard unifié `dashboard.tonde.com`, modulaire, avec
autorisations par module. Pas de sous-domaine `appointment.tonde.com`.**

| Option | Verdict | Raison |
|--------|---------|--------|
| `appointment.tonde.com` séparé | ❌ rejeté | Fragmente l'expérience admin, duplique auth/layout/session, aggrave la complexité. |
| **`dashboard.tonde.com` unifié + RBAC par module** | ✅ **retenu** | Expérience unifiée, auth centralisée, scalable à tous les modules futurs. |

**Pourquoi un sous-domaine n'apporte pas de sécurité en soi :** la sécurité vient
de l'**authentification centralisée**, du **RBAC** et de la **persistence de
session**, pas du sous-domaine. Un sous-domaine ne fait que séparer les
déploiements. On garde `dashboard.tonde.com` comme **unique frontière d'auth**
et on y ajoute l'isolation par module côté app + backend.

> **Note :** si, plus tard, on veut une isolation réseau stricte d'un module
> critique, un sous-domaine *peut* être ajouté — mais ce n'est ni requis ni
> souhaitable maintenant. La priorité est la **cohérence** et la **sécurité
> par autorisations**.

**Répartition des surfaces dans `tonde-web` :**
- **Landing** (`tonde.com`) : routes publiques, marketing. Présente RDV +
  créneaux comme modules autonomes (« sans file d'attente »).
- **Dashboard** (`dashboard.tonde.com`) : routes protégées, authentification
  staff. **C'est là que vivent les tâches 8 et 9.** Le sous-domaine est géré par
  la configuration de déploiement (Vercel / proxy), pas par une app distincte.

---

## 2. Module registry (le système doit connaître tous les modules)

Le dashboard connaît un **registre de modules**. Chaque module a :
- un **identifiant**,
- un **libellé** (i10n),
- un **statut** pour l'institution (activé / non activé),
- des **autorisations** (droits par action).

Modules existants dans `tonde-web` (à terminer / implémenter) :
- `dashboard` (aperçu), `queue` (files), `broadcast` (message salle),
  `locations` (agences), `agents`, `analytics` (stats), `settings`.

**Modules Lot B à ajouter (2 modules distincts) :**

| Module | Id | Rôle | Tâche | Dépendance |
|--------|----|------|-------|------------|
| **Créneaux** | `slots` | Construction : créer/récurrence/modifier/fermer les créneaux | **Tâche 8** | backend 3 |
| **Rendez-vous** | `rdv` | Opération : lister/filtrer, confirmer/annuler/absent/relancer + stats | **Tâche 9** | backend 4,5 + tâche 8 |

→ **RDV et créneaux restent deux modules séparés** dans le registre, la nav et
le backend (entités `slot` vs `booking` ne sont pas fusionnées).

---

## 3. Modèle d'autorisations (RBAC par module)

Chaque **connexion** porte des **droits sur chaque module** : **quelles
modules voit-elle, sur quels elle peut écrire, lesquels admin**.

### 3.1 Rôles existants (déjà dans `tonde-web/types/tonde.ts`)
```
SUPER_ADMIN | ADMIN_ORG | ADMIN_AGENCE | SUPERVISEUR | AGENT | CLIENT
```
Le guide Lot B impose le rôle **SUPERVISEUR** pour la gestion des créneaux.

### 3.2 Droits par module × action
Pour chaque module, une permission :
- `view` (voir le module / ses données),
- `create` (créer : créneau, réservation…),
- `write` (modifier/annuler/confirmer…),
- `admin` (configurer le module pour l'institution).

Une permission est **octroyée par module** à un utilisateur. Le nav et les
appels API respectent ces droits : un utilisateur sans `view` sur `rdv` ne
voit pas l'entrée Rendez-vous et son appel API est refusé côté backend.

### 3.3 Gestion des utilisateurs (besoin métier — tâches 8 & 9)
L'**admin principal** d'une institution/cabinet/bureau **crée des utilisateurs**
et leur **octroie des droits par module**, au lieu d' tout faire seul :
- créer un utilisateur **secrétaire / assistant** ;
- lui donner l'accès à **créer des rendez-vous**, **publier des créneaux**,
  **confirmer des rendez-vous**, etc., module par module.

### 3.4 Configuration d'institution
Lors de la **config d'une institution**, l'admin **valide les modules**
que l'institution utilise. Un module non activé est invisible et inaccessible
pour tous ses utilisateurs. **RDV + créneaux peuvent être activés sans file.**

> **Implication backend :** ce modèle exige du backend une notion de
> **modules activés par institution** et de **permissions utilisateur par
> module**. À vérifier/implémenter (voir §6).

---

## 4. Persistance de connexion (pas de re-connexion à chaque entrée)

Besoin explicite : un utilisateur **ne doit pas se reconnecter à chaque fois**
qu'il entre sur la plateforme.

**Design (aligné sur l'architecture mobile `ARCHITECTURE.md`) :**
- **Access token** : courte durée, en mémoire / cookie httpOnly non-persistent.
- **Refresh token** : longue durée, **cookie httpOnly sécurisé**, associé au
  bouton « Se souvenir 30 jours » (déjà présent sur le login `tonde-web`).
  - « Se souvenir » → refresh token persisté (durée étendue).
  - Sans « Se souvenir » → refresh token de session (éclaté au fermeture).
- **Renouvellement single-flight** : un seul refresh en cours à la fois
  (éviter les refresh concurrents).
- En cas d'échec définitif : vider la session, rediriger vers `/login`.

> **État actuel de `tonde-web` :** le login existe (email/mot de passe +
> « Se souvenir 30 jours ») mais est en **mode démo** (aucune vérification
> backend réelle, token en `localStorage`). Les tâches 8 & 9 doivent
> **remplacer ce mécanisme par une vraie session** (refresh token httpOnly)
> et **appliquer le RBAC**.

---

## 5. Stack & état actuel de `tonde-web`

### 5.1 Stack (confirmée par lecture du repo)
- **Next.js 16** (App Router, `next build --webpack`), **React 19**, **TypeScript**.
- **shadcn/ui** (style `new-york`, base `neutral`, cssVariables) + **Tailwind** + **Radix UI**.
- **framer-motion** (animations/transitions), **lucide-react** (icônes),
  **react-hook-form** + `@hookform/resolvers` (forms), **date-fns**,
  **react-day-picker**, **react-leaflet** (carte), **cmdk**, **embla-carousel**, **next-themes**.

### 5.2 Structure clé
- Routes : `app/page.tsx` (landing), `app/(auth)/{login,forgot-password,reset-password}`,
  `app/(dashboard)/layout.tsx` (**AdminShell**) + `dashboard`, `queue`, `broadcast`,
  `locations`, `agents`, `analytics`, `settings`, `app/tv`.
- Client API : `lib/tonde-api.ts` → `tondeApi()` sur `${apiUrl}/api/v1${path}` avec
  `Authorization: Bearer <token>` ; `sessionToken()` lit `localStorage["tonde:access_token"]`.
- Env : dev (`localhost:8000`), staging (`api-staging.tonde.app`), prod (`api.tonde.app`).
- Store : `store/tonde-store.tsx` (état global de démo).
- i10n : **FR / EN / RN / SW** (4 langues — le web ajoute le Swahili).

### 5.3 État actuel (à refondre, mais finir les modules d'abord)
- **Shell dashboard fonctionnel** (sidebar sombre, nav modulaire, AgencySelector,
  GlobalSearch, NotificationsBell, LangSelector, ProfileMenu, WsBadge).
- **Mode démo** : « Données de démonstration — aucun backend connecté ».
- **Auth démo** : pas de vraie session, pas de RBAC appliqué.
- **Palette** : violet `#6c47ff` (`brand-forest`) + cyan `#00d4ff`
  (`brand-sprout`) + sombres — **différente de la palette mobile** (`#2563EB`
  bleu). Le propriétaire juge le design actuel « pas bon » → **refonte permise**,
  mais **terminer d'abord les deux modules (8, 9)** avant une refonte globale.

> **Consigne :** les modules RDV + créneaux sont construits **dans le shell
> existant**, en respectant la palette actuelle pour l'instant (on garde la
> cohérence intra-dashboard). Une **refonte du design global** (incl. alignement
> de palette) est une tâche séparée, après 8 & 9.

---

## 6. Dépendances backend & points à signaler

Les tâches 8 & 9 sont **consommateurs** des endpoints institution Lot B
(`LOT-B-GUIDE.md` §7). Vérifier que chaque endpoint existe et est stable avant
de bâtir l'UI ; **signaler tout endpoint manquant**.

**Créneaux (tâche 8) — endpoints attendus :**
- `POST /{org}/agencies/{agency}/services/{service}/slots` — créer un créneau
- `POST .../slots/generate` — génération par récurrence
- `PATCH /{org}/agencies/{agency}/slots/{slot}` — modifier / fermer
- `DELETE .../slots/{slot}` — supprimer (si sans réservation)

**Réservations (tâche 9) — endpoints attendus :**
- `GET /{org}/agencies/{agency}/bookings?status=&date=&service_id=` — liste/filtrage
- `POST /bookings/{id}/confirm` / `{id}/cancel` / `{id}/mark-absent`
- `POST /bookings/{id}/remind` — relancer

**Stats (tâche 9) :**
- `GET /{org}/agencies/{agency}/rdv/stats` — occupation, absence, par service

**⚠️ À signaler / à implémenter côté backend (pour le RBAC §3) :**
1. **Modules activés par institution** (config institution → modules).
2. **Permissions utilisateur par module** (`view/create/write/admin`).
3. **CRUD utilisateurs** (l'admin principal crée des secrétaires/assistants).
4. **Affectation des droits** (admin assigne rôles + permissions par module).
5. Vérifier que les rôles `SUPERVISEUR` / `ADMIN_*` portent bien ces permissions.

> Si un endpoint ci-dessus est absent du backend, **le signaler avant** de
> construire l'UI correspondante (on ne bâtit pas sur un contrat inexistant).

---

## 7. Plan d'implémentation (ordre : 8 puis 9)

### Tâche 8 — Web admin : squelette + gestion créneaux (`feat/lot-b-web-slots`)
1. **Skeleton RDV** : pages `slots` et `rdv` dans le shell existant, nav
   deux entrées distinctes (Créneaux / Rendez-vous), i10n FR/EN/RN/SW.
2. **Auth session réelle** : remplacer le démo par refresh-token httpOnly +
   persistence (§4) ; appliquer le RBAC de base (§3).
3. **Tableau de bord RDV** : résumé (réservations du jour, taux occupation,
   taux absence, créneaux à venir).
4. **Gestion des créneaux** : création, génération par récurrence,
   modification/fermeture, détection de conflits.
5. Livrable : **patch** `docs/web-patches/0002-lot-b-web-admin-slots.patch`
   appliqué sur `tonde-web` (workflow `git am`, voir `APPLIQUER-LES-CORRECTIFS.md`).

### Tâche 9 — Web admin : gestion réservations + stats (`feat/lot-b-web-bookings`)
1. **Liste/filtrage réservations** (statut, jour, service).
2. **Actions** : confirmer / annuler / marquer absent / relancer.
3. **Stats RDV** : occupation, taux absence, créneaux demandés, répartition.
4. **Gestion utilisateurs + droits** (§3.3) : l'admin crée des utilisateurs et
   octroie des droits par module.
5. Livrable : **patch** `docs/web-patches/0003-lot-b-web-admin-bookings.patch`.

### Workflow de livraison (multi-repo, par patches)
- On **ne écrit pas directement** dans `tonde-web` (repo public, convention
  `APPLIQUER-LES-CORRECTIFS.md`).
- On conçoit + code dans la branche mobile, on produit un **patch** dans
  `docs/web-patches/`, l'utilisateur l'applique sur `tonde-web` via `git am`.
- `tonde-web` est **cloné localement** (`/home/user/tonde-web`) pour la
  conception ; les modifications sont reproductibles via les patches.

---

## 8. Design direction (modern, pro)

- **Style** : minimaliste **fintech/SaaS**, contraste élevé, composants cohérents.
- **Animations / transitions** : **framer-motion** (déjà en stack) — transitions
  fluides entre écrans, entre étapes du flux créneau/réservation, états
  loading/empty/error maîtrisés, micro-interactions soignées.
- **Cohérence** : respecter le shell dashboard et sa palette actuelle pour
  l'instant (refonte globale après 8 & 9).
- **Accessibilité** : zones tactiles, labels, lecteurs d'écran, états visibles.
- **Référence visuelle mobile** : les 4 mockups générés (§9) définissent l'esprit
  des écrans RDV/créneaux ; le dashboard web doit en être la déclinaison « pro »
  (écran large, multi-panneau, saisies en tableau).

---

## 9. Références visuelles — captures mobile RDV / créneaux

4 images (2 écrans mobiles chacune), prises comme les autres captures du
dépôt via le workflow `design-screenshots.yml` (`flutter test screenshots
--update-goldens`) + `docs/images/compose_rdv.py`, avec les **données
fictives du code** (état démo) — pas de mockup IA. Dans `docs/images/rdv-mobile/` :
- `01.png` — mes rendez-vous, puis le détail confirmé
- `02.png` — nouveau rendez-vous : choix de l'agence, puis créneaux
- `03.png` — rendez-vous confirmé, puis annulé
- `04.png` — mes rendez-vous : thème clair, puis sombre

Ces images servent de **référence de design** pour l'esprit RDV/créneaux ; le
dashboard web en est la version institution (écran large).

## 10. Documents associés
- `docs/LOT-B-GUIDE.md` — guide Lot B (tâches 8, 9, contrats API, schéma).
- `docs/LOT-B-BACKLOG.md` — 6 tâches d'extension (backend/mobile, distinctes).
- `docs/APPLIQUER-LES-CORRECTIFS.md` — workflow de patches multi-repo.
- `docs/ARCHITECTURE.md` — architecture mobile (patterns, session, design system).
