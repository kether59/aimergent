# AIMERGENT — CONCEPTION M1 EN COURS

**Status** : EN COURS D'ÉCRITURE  
**Date** : 2026-12-24  
**Étape** : Pré-conception et finalisation des décisions de conception M1  

## 1. Sujets de conception M1 (liste non exhaustive)

Ces 11 sujets doivent être conçus en détail avant l'implémentation M1 :

1. **Structure des données d'un organisme** — Classe/structures GDScript avec champs fixes : position, réserves, état vie, ID, paramètres biologiques.  
   - Lien vers la conception détaillée : `docs/milestones/M1/design/01-organisme-unicellulaire.md`.  
   - **Statut** : Conception finalisée (version V2.5.2 post-validation), décision arbitrée (voir §12), implémentation en cours.  

2. **Structure des sources nutritives** — Position, quantité_disponible, taux_rapprovisionnement (0 ou >0), zone_influence rayon. Format sauvegarde inclus.  
   - **Statut** : Non commencé.  

3. **Modèle énergétique** — Équation ΔRéserves = gained - consumed, coefficients (η_métabolique, coût_deplacement, maintien_base), seuil_mortalité. Bilan matière séparé en 3 termes.  
   - **Statut** : Non commencé.  

4. **Modèle simplifié de matière** — M_absorbée (consommé localement), M_assimilée (via η), M_perdue (déperdition). Trois termes suffisants M1.  
   - **Statut** : Non commencé.  

5. **Cycle fixe de simulation à 30 Hz** — Accumulateur sim_time += 1/30 par itération. Rendu variable FPS. Aucun calcul dépendant FPS.  
   - **Statut** : Non commencé.  

6. **Règles de mouvement** — Mouvement actif uniquement : direction (déterministe RNG), vitesse_base, position += vitesse × Δt. Contraintes monde boundaries. Pas courant, pas gradient M1.  
   - **Statut** : Non commencé.  

7. **Mortalité et asphyxie** — Sujet de conception pour un contexte biologique spécifique (ex. : mode asphyxie lié à un manque d'oxygène avec seuil de mortalité). Ce n'est pas une règle universelle de mortalité dans le moteur générique ; il relève d'une implémentation biologique terre, conformément au principe scientifique du document 01 : moteur générique, validation scientifique terrestre.  
   - **Statut** : Non commencé.  

8. **Déterminisme et sauvegarde** — Format JSON structuré avec `save_format_version` (version initiale : 1). Reproductibilité assurée par la graine et les identifiants d'événements RNG (stratégie Option 2 : pas d'état RNG persistant, les tirages se recalculent à partir de la graine sauvegardée). Champs obligatoires : `absolute_cycle`, liste des organismes (tous leurs champs), description de l'environnement (grille, world bounds), `save_format_version`, `engine_version`. Format inconnu ou incompatible → restauration refusée.  
   - **Sauvegarde future** : à chaque modification structurelle des objets (ajout/suppression de champs), `format_version` est incrémenté. Le moteur peut choisir d'appliquer des migrations simples (ex. conversion de anciens formats vers le nouveau) ou simplement exiger un nouveau départ.  

9. **Tests unitaires et tests de simulation** — Tests de réproductibilité graine (3 exécutions comparatives), tests bilan énergétique sur N cycles, tests scénarios nutritifs (clos vs alimenté), tests mortalité déclenchement.  
   - **Statut** : Non commencé.  

10. **Visualisation dans Godot** — Représentation sphère Godot taille variable selon taille/réserves organisme. Couleur selon paramètre. Aucune logique dans Node — affichage pull from état données pures.  
    - **Statut** : Non commencé.  

11. **Benchmark** — Procédure mesurer FPS, temps_cycle_ms, allocations_ms sur étapes org (10, 20, 50, 100, 200). Identifier limites configuration cible sans objectifs arbitraires imposés.  
    - **Statut** : Non commencé.  

## 2. Dépendances M1

- Godot 4.x installé  
- Architecture M0 validée (référence docs/adr/0001-architecture-m0.md)  
- Aucun framework externe requis (natif Godot privilégié)  
- Jolt Physics non inclus M1  

## 3. Objectifs M1 (définition en cours)

- Premier prototype fonctionnel organisme unicellulaire dans environnement aquatique basique.  
- Bilan énergétique vérifiable ΔE = gained - consumed.  
- Reproductibilité graine à décimale préservée.  
- FPS stable avec N org (limites à identifier via benchmark).  

## 4. État d'avancement

| Sujet | Avancement |
|-------|------------|
| Structure données organisme | Conception finalisée, décision arbitrée (Option 2 RNG), implémentation en cours |
| Structure sources nutritives | Non commencé |
| Modèle énergétique | Non commencé |
| Modèle matière simplifié | Non commencé |
| Cycle fixe 30 Hz | Non commencé |
| Règles mouvement | Non commencé |
| Mortalité/asphyxie | Non commencé |
| Déterminisme/sauvegarde | Non commencé |
| Tests unitaires/simulation | Non commencé |
| Visualisation Godot | Non commencé |
| Benchmark | Non commencé |

## 5. Next Steps (prochainement)

1. Analyse détaillée de chaque sujet M1.  
2. Proposition de décisions de conception pour chaque sujet.  
3. Validation humaine des décisions de conception M1.  
4. Début implémentation M1 après validation complète.  

## 6. Décisions arbitrées et finalisées

### Décision 1 — Stratégie RNG : **Option 2** (génération déterministe par événement, sans état RNG persistant)

- **Option 1** (générateurs avec état courant, sauvegardés/restaurés) a été écartée : elle introduit la complexité de la sérialisation d'état (moteur de PRNG, format, restauration exacte) pour un besoin M1 encore limité (renouvellement de direction uniquement).  
- **Option 2** (génération déterministe par événement, identifiant `seed + org.id + cycle + type événement + contexte`) est retenue : reproductibilité garantie par la sérialisation des identifiants des événements, pas par la restauration d'état.  
- Conséquence : la clé `rng_state` dans `SimulationState` ne conserve pas d'état par générateur ; seuls les identifiants d'événements aléatoires sont persistés si nécessaire.

### Décision 2 — Niveau de détail de la grille spatiale : **grille 3D régulière confirmée**

- Le modèle « zone = position exacte, sans partage » n'est pas retenu pour M1 : il empêche la sémantique de partage de stocks entre organismes de même cellule (§9.1/§9.2) et alourdit le modèle. La grille 3D régulière (§9.1) est confirmée, avec `grid_origin = world_min` (convention recommandée).

### Décision 3 — Tolérances numériques : politique à documenter à l'implémentation

- Le document maintient la politique de tolérances par domaine (§9.3 du design organismique, §9.3 de ce document) sans fixer de valeurs arbitraires.  
- Les valeurs de référence pour l'implémentation (ex. : seuil de neutralisation UQS ≈ 0, seuil de normalité direction ε_dir ≈ 1e-3) seront documentées dans la spécification d'implémentation et couvertes par les tests (cas proches des seuils).

### Décision 4 — Cartographie des IDs RNG : confirmée par identifiant d'événement

- Identifiant d'événement aléatoire : `seed + organism.id + cycle (numéro absolu) + type d'événement + contexte_index le cas échéant` (§12.1 du design organismique). Ce mapping est confirmé et applicable aux deux options de RNG.

### Décision 5 — Versionnement initial du format de sauvegarde : **1**

- Au lancement M1, `save_format_version = 1`. Tout changement structurel des objets incrémente `format_version` (§8.1) et bloque la restauration des formats incompatibles.

## 7. Décisions résolues (non bloquantes pour M1 conception)

| Décision | Statut | Pourquoi non bloquante pour M1 conception |
|----------|--------|-------------------------------------------|
| Stratégie RNG | **Résolue : Option 2** (génération déterministe par événement) | Critères et interfaces définis ; les deux options sont spécifiées |
| Grille spatiale | **Confirmée : grille 3D régulière** | Spécification opérationnelle suffisante pour coder |
| Calibration paramètres | Expérimental | Contraintes et sémantique définies |
| Seuils de tolérance numériques | Par domaine, à documenter à l'implémentation | Politique et tests imposés |
| Cartographie des IDs RNG | **Résolue** : identifiant `seed + organism.id + cycle + event_type + context_index` | Détermine les identifiants d'événements ; aucune clé dans un état RNG persistant. |
| Versionnement initial du format de sauvegarde | **Résolue : version 1** | Impact sur la gestion des sauvegardes anciennes ; incrémenté à chaque changement structurel. |

Les décisions restantes (tolérances numériques) n'empêchent pas la définition actuelle du modèle de données ; elles seront finalisées avant l'implémentation M1 proprement dite.

## 8. Conformité aux décisions M0/M1

- Architecture M0 valide (référence docs/adr/0001-architecture-m0.md)  
- Aucun framework externe requis (natif Godot privilégié)  
- Jolt Physics non inclus M1  
- Simulation indépendante du rendu ✓  
- Déterminisme (ordre canonique, graine) ✓  
- Typage strict ✓  
- Aucune base externe ✓  
- Pas de génome/mutation ✓  
- Invariants explicites ✓  
- Erreurs signalées, jamais corrigées silencieusement ✓  
- Respect philosophie scientifique A/B/C et décisions M0 ✓  

## 9. Points critiques à vérifier avant implémentation

1. **RNG arbitrée (Option 2)** : confirmer que l'algorithme de dérivation des identifiants d'événements est déterministe et documenté.  
2. **Grille 3D régulière** : valider que `grid_origin = world_min` et `grid_dims` sont correctement spécifiés dans les configurations de scénario.  
3. **Tolérances numériques** : documenter la politique par domaine (UQS, UE, direction, etc.) sans fixer de valeurs arbitraires.  
4. **Sauvegarde JSON** : valider que le format JSON avec `format_version = 1` permet la restauration exacte des états.  
5. **Tests unitaires** : valider que les stubs `test_substances.gd` et `test_reaction_validator.gd` sont valides GDScript 4.x et testent les cas limites.  
6. **Runner de tests** : valider que `test_runner_main.gd` (SceneTree) et `test_runner.gd` (Node) fonctionnent en mode headless avec Godot 4.8.  
7. **Tests existants** : valider que `test_substances.gd` et `test_reaction_validator.gd` exécutent réellement des assertions et retournent des codes de sortie fiables.  
8. **Blocages** : vérifier que la configuration des tests (paths, exécutables Godot) permet une exécution headless réussie.  

## 10. Prochaines étapes

1. Finaliser la spécification des fournisseurs de ressources (nutriments) — sujet **Non commencé**.  
2. Finaliser la spécification du modèle énergétique — sujet **Non commencé**.  
3. Finaliser la spécification du modèle de matière — sujet **Non commencé**.  
4. Définir les cas de test pour chaque fonctionnalité.  
5. Implémenter M1 en itérations incrémentales.  
6. Exécuter les tests unitaires à chaque itération.  
7. Valider la reproductibilité avec la graine spécifiée.  
8. Valider la cohérence avec les décisions M0.  

Les décisions déjà arbitrées (stratégie RNG Option 2, grille 3D régulière, versionnement sauvegarde) ne nécessitent pas de révalidation.

## 11. Conclusion

Le modèle M1 est prêt à servir de référence de conception pour l'implémentation, sous réserve des sujets encore non commencés (nutriments, modèle énergétique, modèle de matière). Les décisions critiques sont arbitrées, et l'infrastructure de tests est prête pour valider l'implémentation incrémentale.