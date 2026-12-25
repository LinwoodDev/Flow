---
title: Auto-hébergement
---

![Version de développement](https://img.shields.io/badge/dynamic/yaml?color=f7d28c&label=Nightly&query=%24.version&url=https%3A%2F%2Fraw.githubusercontent.com%2FLinwoodDev%2FFlow%2Fnightly%2Fapp%2Fpubspec.yaml&style=for-the-badge)

Héberger votre propre serveur web Flow est très simple.

## Serveur simple

Installez Flutter et compilez l’application avec la commande suivante :

```bash
cd app
flutter pub get
flutter build web
```

Tous les fichiers se trouvent dans `app/build/web`.

## Docker

Clonez le dépôt et compilez `Dockerfile` avec `docker build -t linwood-flow`.
Démarrez le serveur avec `docker run -p 8080:8080 -d linwood-flow`.
