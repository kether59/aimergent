# ADR-0001 — Architecture générale et fondations d'AIMERGENT

## Statut : ACCEPTED

**Date** : 2026-12-20

**Milestone** : M0

## Contexte

Projet AIMERGENT — simulateur de vie et d'évolution sous Godot 4.x. Besoin d'une architecture modulaire, déterministe et évolutive pour simuler l'origine et l'évolution de la vie dans un environnement aquatique primitif.

Le projet privilégie deux axes fondamentaux :
- **A** — Origine de la vie : organismes unicellulaires, métabolisme, reproduction, mutations, hérédité et évolution.
- **B** — Écosystèmes : populations, ressources, compétition, prédation, symbiose et sélection naturelle.

La morphologie complexe, la multicellularité et la simulation planétaire sont des extensions futures.

## Décision retenue

L'architecture suivante est Acceptée à titre de référence fondamentale pour le projet :

### 1. Vision et objectifs

- Axe A (origine) et axe B (écosystèmes) comme priorités directrices.
- Morphologie complexe, multicellularité et simulation planétaire = extensions futures.
- Simulation biologique prioritaire sur les effets visuels.

### 2. Moteurs du système (8 modules)

| Moteur | Responsabilité | Statut |
|--------|----------------|--------|
| Environmental Engine | Champs continus (température, oxygène), sources ponctuelles nutriments | ACCEPTED |
| Biological Engine | Métabolisme bilan ΔE = gained - consumed, réserves énergétiques | ACCEPTED |
| Genetics Engine | Progression M1→M2→M3 stricte, pas de génome M1/M2 | ACCEPTED |
| Ecology Engine | Reporté M5, interactions émergentes | ACCEPTED (futur) |
| Physics Engine | Mouvement biologique direct, pas Jolt Physics M1 | ACCEPTED |
| Rendering Engine | Dissociation Node organisme → données pures | ACCEPTED |
| AI Engine | Ollama optionnelle, jamais indispensable | ACCEPTED |
| Persistence Engine | Sauvegarde état complet, graine, grid reconstruction | ACCEPTED |

### 3. Langage et outils

- **Godot 4.x** — Version installée, pas de doute.
- **GDScript 4.x typé** — Langage principal.
- **C# / C++ / GDExtension** — Uniquement si le profilage justifie leur utilisation (non requis M0).
- **Jolt Physics** — Conservé comme optionnelle, mais **non intégré M1**. Mouvement biologique direct privilégié.
- **FastNoiseLite** — Non automatiquement indispensable M1 ; évaluer ultérieurement.
- **Aucun framework ECS externe** — Sans besoin démontré.

### 4. Simulation temporelle

- **Fréquence fixe de 30 Hz** — Base, révisable après benchmark.
- **Simulation indépendante du rendu** — Rendu variable FPS, pull from état simulation.
- **Pas de Node Godot par organisme** — Données typées, dissociation simulation/rendu.
- **Architecture à phases de simulation** — 5 phases (lecture état, environnement, biologique, interactions, validation/application) plutôt que thread par moteur.

### 5. Conventions matière et énergie

- **Séparation stricte** : énergie et matière sont deux grandeurs distinctes.
- **Bilan énergie** : ΔRéserves = E_gained - E_consumed, tous coefficients > 0, aucune production nette d'énergie.
- **Bilan matière** : ΔM_stockée = M_assimilée - M_rejetée - M_perdue, simplifié à 3 termes pour M1.
- **Réserves organisme M1** — Énergétiques uniquement.
- **Sources nutritives** — Réserves réellement consommables, quantité qui diminue à la consommation.
- **Consommation concurrente** — Méthode déterministe : collecte préalable, répartition proportionnelle si besoin total > réserve disponible, application simultanée.

### 6. Progression M1 à M5

| Milestone | Objectif | Périmètre |
|-----------|----------|-----------|
| **M1** | Organisme unicellulaire élémentaire | Métabolisme, absorption, déplacement, survie/mortalité, reproductibilité graine. |
| **M2** | Reproduction asexuée copie stricte | Division, coût énergétique, transmission paramètres identiques parent→descendant, pas mutation. |
| **M3** | Génétique et mutations | Introduction génome 4 traits, hérédité, mutations Gaussian, variabilité générationnelle. |
| **M4** | Sélection naturelle et évolution | Survie différentielle, adaptation contingente, dérive génétique populations petites. |
| **M5** | Interactions écologiques | Compétition, prédation basique, symbiose, dynamique populations. |

**Aucun débordement de périmètre** : chaque milestone a des exclusions définies. Pas de fonctionnalités M4/M5 dans M1/M2/M3.

### 7. Limites scientifiques assumées

1. Simplification énergie/matière : cohérent interne, pas biologique réaliste.
2. Environnement uniforme M1 : base de départ, enrichissement progressif.
3. Déterminisme limité inter-matériel : variation arrondi flottant possible.
4. Bilan matière simplifié : suffisant comportements émergents M1.
5. Pas d'IA/LLM fondamentale : simulations règles pures, IA observation/narration uniquement suite.

### 8. IA optionnelle

- Ollama/Gemma 2B jamais indispensable au fonctionnement de la simulation.
- Jamais appelée pour chaque organisme ni à chaque cycle physique.
- Uniquement : interprétation d'événements, assistance à l'observation, narration émergente, interaction NLP avec joueur.
- Les décisions proposées par le modèle doivent être validées par les moteurs de simulation.

### 9. Déterminisme et reproductibilité

- **Série initiale configurable** (seed) — graine globale, dérivée aux sous-systèmes via offsets.
- **Ordre stable de traitement** — organismes triés par ID numérique croissant à chaque cycle.
- **États RNG complets sauvegardés** — trois générateurs : global, organism_[ID], environment.
- **Reproductibilité à régime fixe** — même graine → même trajectoire à la 1ère décimale près.
- **Non promis** : reproductibilité exacte entre architectures différentes (32-bit vs 64-bit, Godot versions divergentes).
- **Sauvegarde** — Format JSON avec rng_states complets, reconstruction grid à partir positions sauvegardées.
- **Comparaison exacte** — Pas de tolérance 3 décimales pour masquer divergences.

### 10. IA et événements

- L'IA ne doit jamais être indispensable au fonctionnement de la simulation.
- Elle ne doit pas être appelée pour chaque organisme ni à chaque cycle physique.
- Uniquement ponctuelles, asynchrones, indépendantes de la boucle principale.
- Interprétation d'événements, assistance à l'observation, narration émergente, interaction NLP.

### 11. Performances

- Indicateurs mesurés configuration cible (Ryzen 5 5500, 32 Go RAM, RTX 5060 8Go, Windows 11).
- Aucun objectif chiffré de population imposé sans justification matérielle ou benchmark.
- Stratégie benchmark : mesurer FPS, temps_cycle_ms, allocations_ms sur étapes org (10, 20, 50, 100, 200).
- Identifier limites configuration cible, pas prétendre capacité théorique prématurément.

## Alternatives considérées

| Domaine | Alternative | Raison du rejet |
|---------|-------------|-----------------|
| Fréquence simulation | 60 Hz fixe | Déterminisme maximal garanti par 30 Hz ; 60 Hz moins de garanties. |
| Moteur physique | Jolt Physics M1 | Complexité excessive, déterminisme difficile, overhead pour organismes unicellulaires. |
| Grid spatial | Cells 20m fixes | Taille arbitraire, pas justification densité visée. |
| Score fitness artificiel | Inclusion like gameplay | Contre-but science : sélection naturelle doit émerger, pas être imposée. |
| Génétique M1 | 4 traits dès M1 | Contre-but progression M1→M2→M3 stricte, pas de génome avant M3. |

## Conséquences

### positives

- Architecture modulaire, évolutive, 8 moteurs clairement séparés.
- Déterminisme garanti pour reproductibilité graine.
- Pas de Node Godot par organisme → capacité 1000+ organismes.
- Progression M1→M5 stricte, pas de fonctionnalités anticipées.
- Séparation énergie/matière cohérente, bilans vérifiables.
- IA optionnelle, jamais calculs fondamentaux.

### négatives

- Déterminisme limité inter-matériel (32/64-bit).
- Bilan matière simplifié M1 (détail reporté).
- Environnement uniforme M1 → enrichment progressif.
- Nécessite validation humaine pour passer de PROPOSED à ACCEPTED.

## Références

- M0_Validated.md — Document de validation M0 complet.
- M1_In_Progress.md — Conception M1 en cours.
- AGENTS.md — Règles et philosophie du projet.
- Docs/architecture/overview.md — Vue d'ensemble (à créer/actualiser).