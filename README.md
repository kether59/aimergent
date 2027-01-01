# AIMERGENT

Simulateur de vie et d'évolution développé avec Godot 4.8 et GDScript 4.x typé.

Le projet vise à faire émerger des organismes et des écosystèmes à partir de règles de simulation, plutôt que de les prédéfinir. Les priorités sont, dans l'ordre : l'origine de la vie (métabolisme, ressources, reproduction), l'évolution biologique (mutations, hérédité, sélection) et les écosystèmes (prédation, compétition, symbiose).

Le socle vise une simulation biologiquement cohérente, reproductible et extensible. L'intérêt visuel vient après.

## Statut

Le projet est en **milestone M1** (en cours). État réel du dépôt :

| Élément | État |
|---|---|
| Implémentation 01 : `OpResult`, `Substance`, `SubstanceRegistry` | Réalisée |
| Implémentation 02 : `MetabolicReaction`, `ReactionValidator` | Réalisée |
| Implémentation 03 : `Cell`, `AquaticEnvironment`, `EnvironmentGrid` | Réalisée, **non validée** formellement |
| Vec3d (float64) et Organism (données) | Réalisées : `src/core/vec3d.gd`, `src/data/organism.gd`. `AquaticEnvironment` et `EnvironmentGrid` ne sont pas encore migrés vers `Vec3d`. |
| Métabolisme, allocation et commit (partiels) | Implémentés : `MetabolismEngine.compute_xi_max`, `build_request` et `compute_productions` ; `ResourceAllocator.resolve_concurrent` ; `EnvironmentGrid.read_stock` et `commit_reactions`. Non implémenté : `build_requests`. |
| Implémentation 04 | **Non commencée.** Ses dépendances `compute_productions` et `commit_reactions` sont implémentées (contrat CR-01 à CR-17, validation humaine non accordée) ; `build_requests` et le moteur de cycle ne le sont pas. |
| Scène principale et démarrage complet du projet | **Non réalisés** : aucune scène n'existe encore |

Les tests unitaires couvrent les classes de production. Dernier résultat connu : 15 suites, 1053 assertions, 0 échec, exécutées le 1er janvier 2027 (Godot 4.8.stable, runners officiel et alternatif).

Le suivi détaillé, les décisions et les questions ouvertes sont dans [`docs/milestones/M1/M1_In_Progress.md`](docs/milestones/M1/M1_In_Progress.md).

## Prérequis

- **Godot 4.8 stable** (version console recommandée pour les tests).
- PowerShell pour le script de tests sous Windows, ou Bash pour l'exécution headless.

Le projet ne dépend d'aucune bibliothèque externe, ni d'extension GDExtension, C# ou C++.

## Lancer les tests

Depuis la racine du dépôt, avec le chemin vers l'exécutable console de Godot 4.8 :

```powershell
powershell -ExecutionPolicy Bypass -File tests/run_tests.ps1 -GodotExe "C:\chemin\vers\Godot_v4.8-stable_win64_console.exe"
```

Le script peut aussi lire ce chemin dans la variable d'environnement `GODOT_EXE`. Il vérifie la version réelle du moteur avant d'exécuter les suites.

Second runner, en headless :

```bash
godot --headless --path . --script res://tests/test_runner.gd
```

Après l'ajout d'une classe (`class_name`), reconstruire le cache des classes :

```bash
godot --headless --path . --import
```

Le harnais (`tests/test_harness.gd`) signale `INVALID` si une suite n'enregistre pas le nombre d'assertions déclaré.

## Structure du dépôt

```
src/
  core/          OpResult : résultats et erreurs catégorisées
  data/          Substance, SubstanceRegistry, MetabolicReaction, Cell, AquaticEnvironment
  environment/   EnvironmentGrid : géométrie, indexation, renouvellement, invariants
  validation/    ReactionValidator
tests/
  run_tests.ps1, test_runner*.gd, test_harness.gd
  unit/          une sous-arborescence par domaine (core, data, environment, validation)
  fixtures/      données de test (default_grid.gd n'est pas compilable, voir ci-dessous)
docs/
  architecture/  vue d'ensemble
  ADR/           décisions d'architecture
  milestones/    suivi et conceptions par milestone (M0, M1)
.github/         CI et validation des pull requests
```

## Intégration continue

- `.github/workflows/ci.yml` : hygiène du dépôt, vérification syntaxique et exécution des tests sous Godot 4.8 Linux (binaire téléchargé et vérifié par empreinte SHA-512), lint des workflows.
- `.github/workflows/pr-validation.yml` : règles appliquées aux pull requests (titre, description, fichiers interdits, documents protégés).

Le workflow `ci.yml` est exécuté avec succès sur `main`. `pr-validation.yml` n'a pas encore été éprouvé par une pull request réelle.

## Vérifications et limites connues

- La vérification syntaxique (`--check-only`) exclut `tests/fixtures/default_grid.gd`, qui ne compile pas en Godot 4.8. Cette exclusion est une dette technique documentée.
- Un démarrage complet du projet n'est pas validé : il n'existe pas de scène principale.
- Les nombres décimaux de Godot 4.8 ne sont pas tous relus exactement : les chaînes au-delà de 15 chiffres significatifs peuvent être arrondies différemment. La règle de saisie (15 chiffres maximum, au-delà rejet ou saisie hexadécimale) est validée, mais pas encore implémentée.

## Principes de développement

Les règles complètes sont dans [`AGENTS.md`](AGENTS.md). Les principes principaux :

- Simulation biologique avant effets visuels.
- Séparation stricte entre environnement, biologie, génétique, évolution, écologie, physique et présentation.
- Pas de `Node` Godot par organisme simulé ; le rendu est dissocié de la simulation.
- Typage statique GDScript ; pas de dictionnaires non typés pour les données métier lorsque Godot le permet.
- Reproductibilité (objectif en cours de mise en œuvre) : seed explicite, pas fixe de simulation, aucun calcul biologique dépendant des FPS. La reproductibilité entre plateformes n'est pas encore démontrée.
- Aucune tolérance numérique implicite pour masquer un problème de géométrie.
- Aucune règle biologique présentée comme vérité universelle : les simplifications sont documentées comme telles.

## Documentation

- [`AGENTS.md`](AGENTS.md) : règles du projet.
- [`docs/README.md`](docs/README.md) : index de lecture de la documentation (ordre recommandé).
- [`docs/glossaire.md`](docs/glossaire.md) : glossaire des termes physiques, numériques, biologiques et de code.
- [`docs/architecture/overview.md`](docs/architecture/overview.md) : vue d'ensemble de l'architecture.
- [`docs/ADR/`](docs/ADR/) : décisions d'architecture.
- [`docs/milestones/M1/`](docs/milestones/M1/) : conception et suivi du milestone M1.

## Licence

Ce projet est distribué sous licence MIT. Voir [`LICENSE`](LICENSE).
