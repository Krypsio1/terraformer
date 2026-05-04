# Test de vérification de l'isolation du snapshot

## Procédure de test

1. Lancez le jeu (F5)
2. Appuyez sur **P** pour mettre en pause le tick
3. Trouvez une case vide au milieu de la map
4. Sur cette case, faites :
   - **H** 5 fois (humidity = 1.0)
   - **F** 5 fois (fertility = 1.0)
   - **G** 5 fois (life = 1.0)
5. La case devrait être vert brillant (thriving)
6. Appuyez sur **T** pour avancer d'UN tick manuel
7. **Vérifiez visuellement** :
   - ✅ SEULES les 4 cases directement adjacentes (haut/bas/gauche/droite) 
     doivent avoir changé de couleur (légèrement plus vertes/humides)
   - ❌ Si TOUTE la map change d'un coup → bug snapshot non isolé
   - ❌ Si un damier se forme → bug lecture/écriture mélangée
8. Appuyez sur **T** encore une fois
9. **Vérifiez** :
   - ✅ Les voisines des voisines (zone 5x5 en losange) changent
   - ✅ La propagation avance case par case, tick par tick

## Vérification technique dans le code

Le snapshot est isolé si :
- `snapshot` est créé UNE FOIS au début du tick
- AUCUNE lecture de `TerrainManager.cells` pendant COMPUTE
- TOUTES les lectures utilisent `snapshot[pos]["h"]`, `snapshot[pos]["f"]`, etc.
- AUCUNE écriture avant la phase WRITE finale
- La phase WRITE lit UNIQUEMENT `snapshot[pos]` + `deltas[pos]`, jamais TerrainManager

## Signature d'un bug

- Propagation instantanée sur toute la map → lecture/écriture mélangées
- Damier (motif alternant lignes/colonnes) → ordre de parcours affecte le résultat
- Propagation correcte → cercles concentriques progressifs, ~1 case par tick
