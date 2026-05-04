# Configuration des Assets PNG dans Godot 4

## 🎨 Problème : Fond blanc sur le rocher

Le damier blanc/gris que vous voyez = transparence non configurée correctement.

## ✅ Solution : Configurer l'import des PNG

### Pour CHAQUE fichier PNG (floor1-5, rock1) :

1. **Dans Godot**, sélectionnez le fichier PNG dans le panneau "Système de fichiers"
2. **Cliquez** sur l'onglet **"Importer"** (en haut à gauche, à côté de "Scène")
3. **Vérifiez ces paramètres** :

```
[Compress]
Mode: VRAM Compressed
(ou "Lossless" si vous voulez la meilleure qualité)

[Mipmaps]
Generate: false
(sauf si vous faites du zoom, laissez à false)

[Process]
Fix Alpha Border: true          ← IMPORTANT pour transparence
Premult Alpha: false
Normal Map: false

[Detect 3D]
Compress to: Disabled
```

4. **Cliquez sur "Réimporter"** en bas
5. **Fermez et relancez** le jeu (F5)

## 🔧 Configuration spécifique pour le rocher

Le rocher (rock1.png) doit avoir :
- **Format RGBA** (pas RGB) pour supporter la transparence
- **Alpha Channel** activé dans votre logiciel d'édition (GIMP, Photoshop, etc.)
- **Fond transparent** (pas blanc) avant export PNG

### Si votre PNG a un fond blanc :

Votre fichier PNG a probablement été exporté **sans canal alpha**.

**Solution rapide** :
1. Ouvrez `rock1.png` dans **GIMP** ou **Photoshop**
2. Ajoutez un **canal alpha** (Calque → Transparence → Ajouter canal alpha)
3. Utilisez l'outil **Baguette magique** pour sélectionner le fond blanc
4. Appuyez sur **Suppr** pour rendre transparent
5. **Exportez en PNG** avec option "Sauver la transparence" activée
6. Remplacez le fichier dans `assets/`
7. Dans Godot : clic droit sur rock1.png → **"Réimporter"**

## 🎯 Paramètres optimaux pour pixel art

Pour un rendu pixel art net (sans flou) :

**Dans Godot** → **Projet** → **Paramètres du projet** :
```
Rendering > Textures > Canvas Textures > Default Texture Filter
→ Nearest (déjà configuré dans votre project.godot)
```

Cette option est **déjà active** dans votre projet.

## 📝 Vérification rapide

Après réimport, le rocher devrait :
- ✅ Avoir un fond transparent (pas de damier blanc)
- ✅ S'afficher nettement sur la map
- ✅ Se fondre naturellement avec le sol désertique
