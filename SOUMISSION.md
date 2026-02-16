# Soumission du projet ESME2526

## Checklist avant envoi

- [ ] Code poussé sur le dépôt Git (personnel ou de groupe)
- [ ] Documentation incluse : à la racine (`README.md`) et dans `docs/` (`PROJET_RESUME.md`, `QR_AUTHENTICATION.md`, `docs/README.md`)
- [ ] Email de confirmation envoyé au professeur : **jacquot.jpaul@gmail.com**

## Commandes Git pour pousser le projet

À exécuter depuis la racine du projet (`esme2526`) :

```bash
# 1. Se placer dans le projet
cd /Users/venom/Documents/projet_APP_WEB/esme2526

# 2. Ajouter tous les fichiers (sauf ceux dans .gitignore)
git add .

# 3. Ne pas committer .DS_Store si tu préfères
git restore --staged .DS_Store   # optionnel

# 4. Commit
git commit -m "Projet final ESME2526 - paris, authentification QR, jeux (Blackjack, Machine à sous), documentation"

# 5. Pousser sur le dépôt distant (origin)
git push origin master
```

Si la branche par défaut s’appelle `main` au lieu de `master` :

```bash
git push origin main
```

## Email de confirmation

**Destinataire :** jacquot.jpaul@gmail.com  

**Objet (exemple) :** Soumission projet ESME2526 – [Ton nom ou nom du groupe]

**Corps du message (à adapter) :**

```
Bonjour Monsieur Jacquot,

Je vous confirme la soumission du projet final ESME2526.

- Dépôt Git : https://github.com/jipspaul/esme2526
- Documentation : incluse à la racine (README.md) et dans le dossier docs/ (PROJET_RESUME.md, QR_AUTHENTICATION.md).

Cordialement,
[Ton prénom et nom]
```
