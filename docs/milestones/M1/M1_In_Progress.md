# AIMERGENT — CONCEPTION M1 EN COURS

**Status** : EN COURS D'ÉCRITURE  
**Date** : 2026-12-22  
**Étape** : Pré-conception, définition des 11 sujets à détaigner

## 1. Sujets de conception M1 (liste non exhaustive)

Ces 11 sujets doivent être conçus en détail avant l'implémentation M1 :

1. **Structure des données d'un organisme** — Classe/structures GDScript avec champs fixes : position, réserves, état vie, ID, paramètres biologiques.
   - **Lien vers la conception détaillée** : `docs/milestones/M1/design/01-organisme-unicellulaire.md`.
   - **Statut** : EN COURS D'ÉCRITURE — version V2.4 (refonte conceptuelle) disponible pour revue humaine.

2. **Structure des sources nutritives** — Position, quantité_disponible, taux_rapprovisionnement (0 ou >0), zone_influence rayon. Format sauvegarde inclus.
3. **Modèle énergétique** — Équation ΔRéserves = gained - consumed, coefficients (η_métabolique, coût_deplacement, maintien_base), seuil_mortalité. Bilan matière séparé en 3 termes.
4. **Modèle simplifié de matière** — M_absorbée (consommé localement), M_assimilée (via η), M_perdue (déperdition). Trois termes suffisants M1.
5. **Cycle fixe de simulation à 30 Hz** — Accumulateur sim_time += 1/30 par itération. Rendu variable FPS. Aucun calcul dépendant FPS.
6. **Règles de mouvement** — Mouvement actif uniquement : direction (déterministe RNG), vitesse_base, position += vitesse × Δt. Contraintes monde boundaries. Pas courant, pas gradient M1.
7. **Mortalité et asphyxie** — Règle if/then/else unique : oxygène < seuil → mode asphyxie → η réduite moitié → si temps > seuil → Réserves -2× coût_base. Compteur asphyxie réinitialisé oxygène ≥ seuil.
8. **Déterminisme et sauvegarde** — Format JSON avec rng_states complets (global + organism IDs + environment). Reconstruction grid à partir positions sauvegardées. Comparaison exacte état (pas tolérance 3 décimales).
9. **Tests unitaires et tests de simulation** — Tests de réproductibilité graine (3 exécutions comparatives), tests bilan énergétique sur N cycles, tests scénarios nutritifs (clos vs alimenté), tests mortalité déclenchement.
10. **Visualisation dans Godot** — Représentation sphère Godot taille variable selon taille/réserves organisme. Couleur selon paramètre. Aucune logique dans Node — affichage pull from état données pures.
11. **Benchmark** — Procédure mesurer FPS, temps_cycle_ms, allocations_ms sur étapes org (10, 20, 50, 100, 200). Identifier limites configuration cible sans objectifs arbitraires imposés.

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

## 3. État d'avancement

| Sujet | Avancement |
|-------|------------|
| Structure données organisme | EN COURS D'ÉCRITURE — conception en cours (voir docs/milestones/M1/design/01-organisme-unicellulaire.md) — décision en attente de validation humaine — version V2.4 (postulat généralité moteur) disponible pour revue humaine |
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

**Aucune implémentation M1 encore réalisée.** Ce document sert de référence pour la phase de conception détaillée qui suivra validation des décisions.

## 4. Next Steps (prochainement)

1. Analyse détaillée de chaque sujet M1.
2. Proposition de décisions de conception pour chaque sujet.
3. Validation humaine des décisions de conception M1.
4. Début implémentation M1 après validation complète.

---
*Document généré dans le cadre du projet AIMERGENT — Mission M1 Conception en cours*
