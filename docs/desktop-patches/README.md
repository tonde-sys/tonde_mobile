# Patches desktop — état : supersédés

Les deux patches desktop **ne doivent plus être appliqués**. Les fonctionnalités
qu'ils portaient sont **déjà fusionnées dans `tonde-desktop/main`**.

## Pourquoi

`tonde-desktop/main` (`374588e`) contient déjà, de manière cumulative, le résultat
des deux patches :

- **0001 — ticket papier accueil** : `src/components/ticket/PaperTicketModal.tsx`,
  `src/components/ticket/paperTicketPrint.ts`, `paperTicketPrint.test.ts`,
  `CounterHeader.tsx`, `app.store.ts` — déjà présents, identiques au cible du patch.
  Commit d'origine : `44b6807 feat(accueil): émettre et imprimer un ticket papier rattachable`.
- **0002 — absents partages** : `WebSocketManager.ts`, `heldTickets.test.ts`,
  `ticketStore.ts`, `types/index.ts`, `src-tauri/*`, `AgentDashboard.tsx` — déjà
  présents, identiques au cible du patch.

Pour chaque fichier, le blob réel de `main` est **identique ou un sur-ensemble** du
cible du patch. Seuls trois fichiers divergent, et **dans le sens inverse** :
`main` a avancé depuis la création des patches et contient des ajouts que le patch
ignore :

- `src/locales/en.json` / `src/locales/fr.json` : `main` ajoute la section `legal`
  (PR legal-links) ; le patch la ignorerait.
- `src/services/api/apiService.ts` : `main` porte la logique de dispatch D1
  (`callNextTicket` arbitrant les files éligibles, champ `service_id`, repli
  `pickLegacyCallTarget`) ; le patch contient l'ancienne version.

Appliquer les patches anciens serait donc **régressif** : ils retireraient la
section `legal` et réverteraient la logique D1.

## Action

- Les patches ont été déplacés dans `_superseded/` (conservés pour référence,
  **à ne pas appliquer**).
- **Aucun patch à `git am` pour le desktop.** La fonctionnalité est déjà sur `main`.

## Si une re-livraison est souhaitée

Le besoin ne porte plus sur le contenu des patches (déjà en `main`). Si un
changement desktop **nouveau** doit être livré, il sera généré comme un patch
fresh contre `tonde-desktop/main` courant, selon le même flux que les patches
backend (`docs/backend-patches/`).
