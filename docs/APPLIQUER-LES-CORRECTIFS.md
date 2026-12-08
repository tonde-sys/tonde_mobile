# Appliquer les correctifs TONDE (Windows, PowerShell)

L'agent n'a pas le droit d'écrire sur `tonde-backend`, `tonde-web` et `tonde-desktop` :
chaque évolution est livrée en correctif `git am`, testé sur la branche `main` du dépôt.

Adresse de base des fichiers :
`https://raw.githubusercontent.com/tonde-sys/tonde_mobile/arena/e2a95973-tonde-mobile/docs/`

| Ordre | Dépôt | Fichier | Base attendue |
|---|---|---|---|
| 1 | tonde-backend | `backend-patches/0003-messages-agence-et-tickets-papier.patch` | `a0242c9` |
| 2 | tonde-web | `web-patches/0001-mot-de-passe-et-message-agence.patch` | `bf42af5` |
| 3 | tonde-desktop | `desktop-patches/0001-ticket-papier-accueil.patch` | `286d125` |

Pour chaque ligne, dans le dossier du dépôt :

```powershell
git checkout main
git pull
curl.exe -L -o correctif.patch <adresse de base><fichier>
git am correctif.patch
git push origin main
del correctif.patch
```

En cas de conflit : `git am --abort`, puis signaler le message affiché.

Après le correctif backend 0003 : `alembic upgrade head` (migration 025, colonne `source`
et `user_id` facultatif) sur la base de production, puis redéployer.
Après le correctif desktop : `npm install` (nouvelle dépendance `qrcode`).
