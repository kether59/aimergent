# AIMERGENT — Mission M1 : Conception du modèle de données GDScript et de persistance

**Statut** : EN COURS D'ÉCRITURE
**Date** : 2026-12-24
**Auteur** : OpenCode

---

## 1. Inventaire des objets

Cette section recense toutes les structures de données nécessaires au fonctionnement minimum du simulateur M1.

| Objet | Description | Champs clés |
|-------|-------------|------------|
| **Substance** | Identité d'une matière chimique dans le registre global. | `id: int`, `name: String`, `formula: String = ""`, `unit: "UQS"` |
| **MetabolicReaction** | Réaction métabolique configurable, consommant/produisant des substances. | `reaction_id: int`, `reactants: Array[Array]`, `products: Array[Array]`, `has_delta_g_reaction: bool = false`, `delta_g_reaction: float = 0.0`, `delta_g_type: DeltaGType = DeltaGType.STANDARD_BIOCHEMICAL`, `delta_g_conditions: String = ""`, `energie_attribuee_par_UR: float`, `fraction_recuperee: float`, `conditions: Array<String>`, `limite_debit: float` |
| **Organism** | État vivant d'un individu unicellulaire. | `id: int`, `alive: bool`, `cycles_lived: int`, `position: Vector3`, `direction: Vector3`, `direction_cycles_remaining: int`, `reserves: float`, `reserves_max: float`, `reactions: Array[int]` (références vers `MetabolicReaction`) |
| **Cell** | Stockage local des quantités de substances dans une grille discrète. | `substances: Dictionary[int, float]` (clé : substance_id ; valeur : quantité comptable en UQS ; absence de clé = 0 UQS ; valeurs finies et ≥ 0 ; substance_id doit exister dans le registre) |
| **Environment** | Description du volume aquatique et de sa grille spatiale. | `world_min: Vector3`, `world_max: Vector3`, `grid_origin: Vector3`, `cell_size: float`, `grid_dims: Vector3i`, `cells: Array[Cell]` |
| **SimulationConfig** | Paramètres statiques de la simulation (déterminisme, physiques, etc.). | `dt: float`, `movement_speed: float`, `movement_cost: float`, `direction_persistence_cycles: int`, `maintenance_cost_per_second: float`, `reserves_initiales: float`, `reserves_max: float`, `grid_cfg: Environment`, `reaction_configs: Array[MetabolicReaction]`, `seed: int`, `initial_stocks: Dictionary[int, Dictionary[int, float]]`, `renewal_rates: Dictionary[int, Dictionary[int, float]]` |
| **SimulationState** | Instantané complet d'une simulation à un cycle donné, pour sauvegarde/restoration. | `absolute_cycle: int`, `organisms: Array[Organism]`, `environment: Environment`, `config: SimulationConfig`, `save_format_version: int`, `engine_version: String` |

> **Note** : GDScript 4.x n'a pas de types nullables (`String?`, `float?` n'existent pas). Les champs optionnels utilisent une valeur sentinelle documentée (`String = ""`, `float = 0.0`) ; la présence/absence réelle est tranchée par les règles de validation §5.1 et §6.1. Note : pour le champ `delta_g_reaction` du `MetabolicReaction`, la présence est quant à elle explicitée via le booléen `has_delta_g_reaction` (voir §3.2). Les énumérations sont décrites dans la section 4.

---

## 2. Diagramme des relations

Le diagramme suivant (Mermaid) montre les dépendances principales entre les objets.

```mermaid
subgraph Registry [Registre global]
  Substance --| "possédé par" --> SimulationConfig
end

subgraph Config [Configuration de simulation]
  SimulationConfig --> MetabolicReaction [*]
  SimulationConfig --> Environment
  SimulationConfig --> seed
end

subgraph Runtime [Mémoire vive par cycle]
  Organism --> MetabolicReaction [*] (références lisibles)
  Organism --> Cell (celle de la position de début de cycle)
  Cell --> Substance (quantités UQS)
end

subgraph State [État de simulation sauvegardé]
  SimulationState --> Organism [*]
  SimulationState --> Environment
  SimulationState --> SimulationConfig

end

style Registry fill:#e3f2fd,stroke:#1976d2
style Config fill:#e8f5e9,stroke:#388e3c
style Runtime fill:#fff3e0,stroke:#fb8c00
style State fill:#f3e5f5,stroke:#8e24aa
```

**Liaisons importantes** :

- `SimulationConfig` référence toutes les `MetabolicReaction` et l'`Environment` ; elles sont immuables après validation.
- Chaque `Organism` possède une liste de `reaction_id` qu'il peut exécuter ; ces références ne sont pas stockées dans la sauvegarde mais recomposées à partir de `SimulationConfig`.
- L'`Environment` (grille, world bounds) est partagé par tous les organismes.
- `SimulationState` capture une photographie complète (organismes, environnement) pour reprise.

---

## 3. Structures GDScript proposées

Toutes les classes ci‑dessous utilisent le typage statique de GDScript 4.x. `class_name` est précisé là où cela apporte une aide à la compilation.

### 3.1 `class_name Substance`

```gdscript
class_name Substance

# Identifiant unique dans le registre global.
var id: int

# Nom lisible (ex. "glucose", "oxygen").
var name: String

# Formule chimique optionnelle (ex. "C6H12O6").
# Non obligatoire en M1 ; peut être absent.
var formula: String = ""

# Unité abstraite de quantité.
var unit: String = "UQS"
```

### 3.2 `class_name MetabolicReaction`

```gdscript
class_name MetabolicReaction

var reaction_id: int

# Liste de réactifs : tableau de paires (substance_id, coefficient).
# Aucune doublon intra‑liste autorisé (§5.1).
# Chaque élément est un tableau [substance_id: int, coefficient: float].
var reactants: Array[Array]

# Liste de produits : même format que reactants.
var products: Array[Array]

# Variation d'énergie libre de Gibbs de référence (optionnel).
# GDScript 4.x n'a pas de type nullable : la présence est explicitée par
# `has_delta_g_reaction`. `delta_g_reaction = 0.0` ne signifie PAS « absent » :
# ΔG peut valoir réellement zéro ; seul `has_delta_g_reaction == false` signifie
# « valeur absente ». Si présent (true), delta_g_type et (le cas échéant)
# delta_g_conditions doivent l'être aussi.
var has_delta_g_reaction: bool = false
var delta_g_reaction: float = 0.0

# Nature de delta_g_reaction.
# - STANDARD_BIOCHEMICAL : ΔG°' (référence standard).
# - CONDITIONAL : ΔG dans des conditions précises.
enum DeltaGType { STANDARD_BIOCHEMICAL, CONDITIONAL }
var delta_g_type: DeltaGType = DeltaGType.STANDARD_BIOCHEMICAL

# Conditions descriptives (obligatoires si delta_g_type == CONDITIONAL).
var delta_g_conditions: String = ""

# Energie abstraite attribuée par unité de réaction (UE/UR).
# Doit être ≥ 0 ; négatif invalide → rejet config.
var energie_attribuee_par_UR: float

# Fraction d'énergie effectivement capturée par l'organisme ([0,1]).
var fraction_recuperee: float

# Conditions de fonctionnement (M1 : liste vide obligatoire).
var conditions: Array[String] = []

# Plafond de débit métabolique par cycle (UR/cycle).
# ≥ 0 ; 0 signifie pas de plafond.
var limite_debit: float
```

### 3.3 `class_name Organism`

```gdscript
class_name Organism

# Identifiant unique, stable pour la durée de vie.
var id: int

# État : vivant ou mort.
var alive: bool

# Nombre de cycles biologiques vécus (incluant le cycle du décès).
var cycles_lived: int

# Position dans le volume aquatique (m).
var position: Vector3

# Direction actuelle du mouvement (unitaire).
var direction: Vector3

# Cycles restants avant renouvellement de direction.
var direction_cycles_remaining: int

# Réserves énergétiques courantes (UE).
var reserves: float

# Capacité maximale de stockage (UE), fixe pour la configuration.
var reserves_max: float

# IDs des réactions que l'organisme peut exécuter.
# Ces références sont résolues via SimulationConfig.
var reactions: Array[int] = []
```

### 3.4 `class_name Cell`

```gdscript
class_name Cell

# Dictionnaire {substance_id: quantité_disponible} (UQS).
# Les clés sont les substance_id déclarés dans le registre.
var substances: Dictionary[int, float] = {}
```

### 3.5 `class_name Environment`

```gdscript
class_name Environment

var world_min: Vector3
var world_max: Vector3
var grid_origin: Vector3
var cell_size: float
var grid_dims: Vector3i
var cells: Array[Cell] = []
```

### 3.6 `class_name SimulationConfig`

```gdscript
class_name SimulationConfig

var dt: float = 1.0 / 30.0                 # Δt en secondes (>0, fini)
var movement_speed: float                  # m/s (≥0)
var movement_cost: float                   # UE/m (≥0)
var direction_persistence_cycles: int      # cycles (≥1)
var maintenance_cost_per_second: float     # UE/s (≥0)
var reserves_initiales: float              # UE (>0, ≤ reserves_max)
var reserves_max: float                    # UE (>0)
var seed: int                              # graine de simulation
var grid: Environment
var reactions: Array[MetabolicReaction]    # configuration métabolique
```

### 3.7 `class_name SimulationState`

```gdscript
class_name SimulationState

var absolute_cycle: int
var organisms: Array[Organism]
var environment: Environment
# Champ `rng_state` supprimé (stratégie RNG Option 2 : pas d'état persistant).
var config: SimulationConfig
var save_format_version: int = 1
var engine_version: String = "AIMERGENT-M1"
```

> **Guideline** : `Resource` est utilisé pour `SimulationConfig` et les définitions de substances/reactions statiques (voir §4 choix des types GDScript). Les instances `Organism`, `Cell` et `SimulationState` héritent de `RefCounted` par défaut (le comportement par défaut de GDScript) et sont manipulées en mémoire pendant l'exécution. `Node` n'est jamais utilisé pour représenter un organisme (§5).

---

## 4. Tableau des types et unités

| Champ | Type GDScript | Unité / Domaine | Remarques |
|-------|---------------|----------------|-----------|
| `id` | `int` | — | Entier positif, attribué séquentiellement. |
| `name` | `String` | — | Libre. |
| `formula` | `String` | — | Optionnel. |
| `unit` | `String` | "UQS" | Unité abstraite de quantité (§4.2 conception M1). |
| `reaction_id` | `int` | — | Unique par configuration. |
| `coefficient` | `float` | — | Strictement positif (>0). |
| `has_delta_g_reaction` | `bool = false` | — | Présence explicite de `delta_g_reaction` (`false` = absent, `true` = présent). Voir §3.2. |
| `delta_g_reaction` | `float = 0.0` | kJ/mol (référence) | Utilisé uniquement si `has_delta_g_reaction == true` ; `0.0` peut être une valeur réelle de ΔG (équilibrage), pas un marqueur d'absence. |
| `delta_g_type` | `DeltaGType enum` | — | Obligatoire si `has_delta_g_reaction == true`. |
| `delta_g_conditions` | `String = ""` | — | Obligatoire si `delta_g_type == CONDITIONAL` (chaîne vide = absent). |
| `energie_attribuee_par_UR` | `float` | UE/UR | ≥ 0 ; négatif invalide. |
| `fraction_recuperee` | `float` | [0,1] | Sans dimension. |
| `limite_debit` | `float` | UR/cycle | ≥ 0. |
| `alive` | `bool` | — | Immuable après décès. |
| `cycles_lived` | `int` | cycles | Incrémenté chaque cycle pour organismes vivants au début. |
| `position` | `Vector3` | m | Doit rester finie ; clamp aux bornes monde (§10.3). |
| `direction` | `Vector3` | unitaire | Norme ≈ 1 tolérée (ε_dir). |
| `direction_cycles_remaining` | `int` | cycles | Décrémenté chaque cycle. |
| `reserves` | `float` | UE | Borné dans [0, reserves_max] via clamp unique (§6.5). |
| `reserves_max` | `float` | UE | Fixe, issu de `SimulationConfig`. |
| `dt` | `float` | s | >0, finie ; 1/30 s par défaut. |
| `movement_speed` | `float` | m/s | ≥ 0. |
| `movement_cost` | `float` | UE/m | ≥ 0. |
| `direction_persistence_cycles` | `int` | cycles | ≥ 1. |
| `maintenance_cost_per_second` | `float` | UE/s | ≥ 0. |
| `reserves_initiales` | `float` | UE | >0, ≤ reserves_max. |
| `seed` | `int` | — | Graine globale, dérivée aux sous-systèmes. |
| `grid_origin`, `world_min`, `world_max` | `Vector3` | m | Finis, non NaN/∞. |
| `cell_size` | `float` | m | >0, finie. |
| `grid_dims` | `Vector3i` | cellules | ≥1 par axe. |


---

## 5. Mutabilité et invariants

### 5.1 Données immuables après validation de configuration

| Structure | Champs immuables |
|-----------|------------------|
| `Substance` | `id`, `name`, `unit` (après validation du registre) |
| `MetabolicReaction` | `reaction_id`, `reactants`, `products` (structure figée), `delta_g_type`, `delta_g_conditions` (si présents), `energie_attribuee_par_UR`, `fraction_recuperee`, `limite_debit` |
| `SimulationConfig` | Tous les champs initiaux (`dt`, `movement_speed`, `movement_cost`, `direction_persistence_cycles`, `maintenance_cost_per_second`, `reserves_initiales`, `reserves_max`, `seed`, `grid`, `reactions`, `initial_stocks`, `renewal_rates`) |
| `Environment` | `world_min`, `world_max`, `grid_origin`, `cell_size`, `grid_dims`, structure des `cells` (après initialisation) |

**Responsabilité** : La validation complète de ces structures s'effectue une fois au démarrage (phase d'initialisation) via un validateur de configuration (non inclus dans le périmètre M1 mais attendu). Toute modification post‑validation doit lever une erreur ; aucune correction silencieuse n'est effectuée.

### 5.2 Données évolutives pendant la simulation

| Structure | Champs évolutifs | Qui peut les modifier |
|-----------|------------------|-----------------------|
| `Organism` | `position`, `direction`, `direction_cycles_remaining`, `reserves`, `alive` (devient `false` au décès), `cycles_lived` (incrémenté) | Moteur de simulation, à chaque cycle. |
| `Cell` | `substances` (quantités UQS) | Moteur d'allocation concurrentielle (§9.3) ; modifications atomiques après résolution ξ. Absence de clé = 0 UQS. Substance_id doit exister dans le registre. Valeurs finies et ≥ 0. Renouvellement via `renew_quantity(cell_id, substance_id, delta)`. |
| `SimulationState` | `absolute_cycle` | Lors sauvegarde/restoration. |

### 5.3 Protection des invariants

- **Aucune correction silencieuse** : une valeur invalide (NaN, ∞, négative là où ≥0 requis) doit provoquer un signal d'erreur ou un arrêt défini, jamais un clamp automatique.
- **Politique de tolérance centralisée** (§9.3) : chaque domaine (UQS, UE, distance, direction) possède ses seuils documentés et appliqués uniformément. Le même nombre ne doit pas être traité comme exploitable par le calcul de réaction puis neutralisé par l'allocateur sous des règles divergentes.
- **Validation à chaque cycle** : après la mise à jour des stocks (`Cell.substances`), le moteur vérifie l'invariant `quantité ≥ 0` et `finie` ; violation → signalement explicite (voir tests T‑20).
- **Bilan unique** : le clamp des réserves s'applique une seule fois par cycle, après calcul net `réserves + E_récupérée − E_dépensée` (§6.5). Pas de double clamp entre gains et dépenses.

### 5.4 Distinction règles de validation configuration vs invariants exécution

- **Validation configuration** : s'effectue avant le premier cycle, rejette les configurations mal formées (doublons, coefficients invalides, `energie_attribuee_par_UR < 0`, etc.). C'est la responsabilité du chargement initial.
- **Invariants exécution** : vérifiés à chaque cycle ; ils concernent l'état courant (stocks, réserves, positions). Ils ne remplacent pas la validation configuration, mais la complètent pendant le déroulement de la simulation.

---

## 6. Validation des données

### 6.1 Étapes de validation à l'initialisation

1. **Registre des substances** : chaque `substance_id` référencé dans les réactions doit exister dans le registre global. ID dupliqués → rejet. Chaque `substance_id` de `initial_stocks` et de `renewal_rates` doit aussi exister dans le registre global ; chaque `cell_id` de ces dictionnaires doit exister dans `Environment.cells`.
2. **Chaque réaction** :
   - Au moins un réactif **et** au moins un produit. Rejet si absent.
   - Coefficients strictement positifs (`> 0`). Rejection sinon.
   - Aucun doublon intra‑liste de `substance_id` dans réactifs ni dans produits. Rejection sinon.
   - Chevauchement réactif/produit autorisé, mais solde net calculé (`coefficient_produit − coefficient_réactif`). Si tous les soldes nets sont nuls **et** `energie_attribuee_par_UR > 0` → rejet (énergie attribuée sans transformation nette).
   - `delta_g_reaction` :
     - Absent → `delta_g_type` et `delta_g_conditions` doivent être absents.
     - Présent → `delta_g_type` **obligatoire**.
     - `delta_g_type == CONDITIONAL` → `delta_g_conditions` **obligatoire et non vide**.
     - `delta_g_type == STANDARD_BIOCHEMICAL` → `delta_g_conditions` doit être absent (champ renseigné alors rejet).
   - `energie_attribuee_par_UR ≥ 0`. Valeur négative → rejet.
   - `fraction_recuperee ∈ [0, 1]`. Hors intervalle → rejet.
   - `limite_debit ≥ 0`. Négatif → rejet.
   - `conditions` liste doit être vide en M1. Non vide → rejet.
3. **Environment** : contraintes géométriques (§9.1) et numériques (finies, `world_min < world_max`, `grid_origin ≤ world_min`, couverture vérifiée). Tout débordement intermédiaire (`NaN`, `±∞`) → rejet avant simulation.
4. **SimulationConfig** : vérification de cohérence (ex. `reserves_initiales ≤ reserves_max`, `dt > 0`, etc.) ; `initial_stocks` et `renewal_rates` : quantités/taux finies et ≥ 0 ; `initial_stocks` : quantité absente = 0 UQS ; `renewal_rates` : taux en UQS/cycle, 0 = absence de renouvellement.
5. **Environment** (données des cellules) : chaque `Cell.substances` : `substance_id` doit exister dans le registre global ; quantité (si présente) finie et ≥ 0 ; absence de clé = 0 UQS.

### 6.2 Validation pendant l'exécution (invariants)

À chaque cycle, après les phases d'allocation et de mise à jour :

- Aucune `reserve` ne sort de `[0, reserves_max]` (clamp unique). Si le solde net hors clamp est hors bornes, le clamp est appliqué ; la valeur dépassant `reserves_max` est dissipée (identifiée comme simplification).
- Aucune quantité UQS dans une cellule n'est négative ni NaN/∞. Le cas échéant, levée d'événement "violation d'inventaire" ; pas de correction silencieuse.
- La direction d'un organisme conserve sa norme dans la tolérance `ε_dir` après normalisation, ou signale erreur si tentative de normalisation d'un vecteur nul.
- Aucun état RNG persistant n'est conservé ; la reproductibilité repose sur la graine et les identifiants d'événements (cf. §12).

### 6.3 Gestion des erreurs

- Toutes les violations déclenchent un **signal** `configuration_error` ou `runtime_error` selon le moment. Le moteur peut choisir d'arrêter la simulation ou de continuer en mode "dégradé" après journalisation, mais **jamais** de modification secrète de la donnée incriminée.

---

## 7. Stratégie de persistance recommandée

### 7.1 Évaluation des options

| Option | Facilité implémentation | Compatibilité Godot 4.x | Lisibilité/débogage | Performances (peu d'organismes) | Volume données | Versionnement | Sauvegarde/Restauration RNG | Reprise exacte simulation | Migrations futures | Dépendances externes |
|--------|------------------------|-------------------------|----------------------|-----------------------------------|----------------|---------------|----------------------------|--------------------------|--------------------|----------------------|
| **Sérialisation native Godot `Resource`** | Élevée (types Godot, auto‑save) | Parfaite (ressource Godot) | Élevée (format texte lisible via `ResourceSaver`) | Bonne | Faible à modéré (ressources files) | Possible via `class_name` + numéro de version | État RNG stocké dans ressource fille | Oui, si état RNG inclus | Facile (ajout de champs) | Aucun |
| **Sauvegarde JSON structurée** | Moyenne (besoin d’écrire/lecture manuelle) | Parfaite (JSON de Godot) | Moyenne (texte, mais schema explicite) | Très bonne (textuel, léger) | Modéré (texte) | Possible via `save_format_version` | Reproductibilité par graine + identifiants d’événements | Oui, si identifiants d’événements inclus | Possible (ajout de nouveaux champs) | Aucun |
| **Sauvegarde binaire dédié** | Faible (code personnalisé) | Bonne (format propriétaire) | Faible (non lisible sans outils) | Excellente (compact) | Faible (binaire) | Personnalisé (magic number + version) | Doit être reproduit manuellement | Possible mais complexe | Difficile (schéma changeant) | Aucun |
| **Base SQLite / DB externe** | Faible à moyenne (bibliothèque tierce) | Nécessite plugin ou gestion manuelle | Faible (requêtes SQL) | Juste (surhead DB) | Élevé (overhead) | Via migrations SQL | RNG difficile à mapper | Reprise complexe (queries) | Possible mais **surdimensionné** M1 | Oui (bibliotheque SQLite) |

**Conclusion** : Pour M1, la **sauvegarde JSON structurée** couplée à des ressources Godot `Resource` pour les configurations statiques offre le meilleur équilibre : lisibilité, pas de dépendance externe, versionnage natif via `save_format_version`, et reproductibilité assurée par la graine et les identifiants d'événements (stratégie RNG Option 2, sans état RNG persistant). Une base de données n'est justifiée que pour des scénarios d'exploitation grand public hors portée M1.

### 7.2 Recommandation

- **Configurations statiques** (`SimulationConfig`, registre des `Substance`, `MetabolicReaction`) enregistrées en ressources Godot (`Resource`) avec `class_name` et numéro de version.
- **État de simulation** sauvegardé sous forme de fichier JSON contenant :
  - `absolute_cycle`
  -Liste des organismes avec tous leurs champs (voir `SimulationState`) ;
  - Description de l'environnement (grille, world bounds) ;
  
  - `save_format_version` (incrémenté à chaque changement structurel) ;
  - `engine_version` (identifiant du moteur, ex. "AIMERGENT-M1").
- **Restauration** : création d'un `SimulationState` à partir du JSON, rechargement des ressources statiques, remise à jour des générateurs RNG via la graine et les identifiants d'événements (stratégie RNG Option 2). Si le format est inconnu ou incompatible, le moteur refuse la restauration et invite l'utilisateur à mettre à jour la configuration (pas de conversion automatique non prévue).

---

## 8. Format de sauvegarde proposé (JSON)

Un fichier de sauvegarde est un objet JSON avec les champs suivants, dans cet ordre (ordre de stockage déterministe) :

```json
{
  "format_version": 1,
  "engine_version": "AIMERGENT-M1",
  "absolute_cycle": 42,
  "seed": 12345,
  "initial_stocks": {"<cell_id>": {"<substance_id>": <quantité UQS>}},
  "renewal_rates": {"<cell_id>": {"<substance_id>": <taux UQS/cycle>}},
  "organisms": [
    {
      "id": 1,
      "alive": true,
      "cycles_lived": 15,
      "position": {"x": 1.234, "y": 0.0, "z": -5.678},
      "direction": {"x": 0.0, "y": 1.0, "z": 0.0},
      "direction_cycles_remaining": 5,
      "reserves": 342.1,
      "reserves_max": 500.0,
      "reactions": [101, 102]
    }
    // (autres organismes suivant le même schéma)
  ],
  "environment": {
    "world_min": {"x": -100.0, "y": 0.0, "z": -100.0},
    "world_max": {"x": 100.0, "y": 50.0, "z": 100.0},
    "grid_origin": {"x": -100.0, "y": 0.0, "z": -100.0},
    "cell_size": 10.0,
    "grid_dims": {"x": 20, "y": 10, "z": 20},
    "cells": [
      {
        "substances": {"201": 15.0, "202": 0.0}
      }
      // (autres cellules suivant le même schéma)
    ]
    /* état RNG non persistant (stratégie Option 2) : reproductibilité par graine + identifiants d'événements */
  }
}
```

**Notes de sémantique (charges de sauvegarde)** :
- Une entrée absente d'un dictionnaire de substances (`Cell.substances`, `initial_stocks`, `renewal_rates`) est équivalente à une quantité nulle / à l'absence de renouvellement ;
- un `substance_id` absent du registre ou absent d'un dictionnaire de renouvellement est accepté (absence = 0 / pas de renouvellement) ;
- une quantité négative ou non finie, ou un taux de renouvellement négatif ou non fini, est rejetée à la restauration ;
- le stock de sortie d'une cellule (`cells[i].substances`) est l'état courant ; `initial_stocks` est la source de l'état initial.

### 8.1 Comportement attendu face à des formats inconnus/incomplets/incompatibles

- **Format inconnu** (`format_version` absent ou non reconnu) : le moteur refuse la sauvegarde et affiche un message « Format de sauvegarde inconnu ; veuillez utiliser une sauvegarde compatible ou démarrer une nouvelle simulation ».
- **Format incomplet** (champs manquants obligatoires) : restauration avortée ; moteur propose de compléter les champs manquants avec valeurs par défaut ou de démarrer à zéro.
- **Format incompatible** (version du moteur supérieure ou inférieure détectée, ou `engine_version` différent) : restauration bloquée ; affichage d'un avertissement indiquant la version du moteur ayant créé la sauvegarde et celle actuelle, avec option « Forcer la restauration » (qui peut mener à des résultats indéfinis, à utiliser uniquement à des fins de débogage).
- **Sauvegarde future** : à chaque modification structurelle des objets (ajout/suppression de champs), `format_version` est incrémenté. Le moteur peut choisir d'appliquer des migrations simples (ex. conversion de anciens formats vers le nouveau) ou simplement exiger un nouveau départ.

---

## 9. Décisions résolues (suite)

| Décision | État | Impact sur le modèle de données |
|----------|------|---------------------------------|
| **Stratégie RNG** (Option 1 : générateurs avec état courants / Option 2 : génération déterministe par événement) | **Résolue : Option 2** (génération déterministe par événement) | Pas de champ `rng_state` dans `SimulationState` ; reproductibilité via graine et identifiants d'événements. |
| **Niveau de détail de la grille spatiale** (grille 3D régulière vs zone = position exacte sans partage) | **Résolue : grille 3D régulière confirmée** | Confirme la présence et la structure du champ `environment.cells`. |
| **Seuils de tolérance numériques** (par domaine UQS, UE, direction) | Politique à documenter à l'implémentation | Définit les ε valeurs utilisées pour la comparaison de norms, tests de quasi‑zéro, etc. |
| **Cartographie des IDs RNG par organism/cycle** | **Résolue** : identifiant `seed + organism.id + cycle + event_type + context_index` | Détermine les identifiants d'événements ; aucune clé dans un état RNG persistant. |
| **Versionnement initial du format de sauvegarde** | **Résolue : version 1** | Impact sur la gestion des sauvegardes anciennes ; incrémenté à chaque changement structurel. |

Les décisions restantes (tolérances numériques) n'empêchent pas la définition actuelle du modèle de données ; elles seront finalisées avant l'implémentation M1 proprement dite.

---

## 10. Conséquences pour les futures interfaces

- **Interface rendu / simulation** : les structures de données proposées sont totalement dissociées des `Node` Godot. Un système de visualisation pourra lire les `Organism` et `Environment` pures et créer des instances de `MeshInstance` ou de `Sprite` en fonction des valeurs `reserves` (taille sphère), `direction` (orientation), etc.
- **Interface IA / observation** : le modèle `SimulationState` complet, sérialisable en JSON, peut être sérialisé pour alimenter des modèles locaux (Ollama) de manière asynchrone, sans impacter la boucle de simulation déterministe.
- **Interface de chargement / sauvegarde** : l'utilisateur voit un simple fichier JSON (ou ressource Godot) ; la complexité de la sérialité est cachée derrière les classes `Resource` et le parseur JSON du moteur.
- **Extensions futures (M2‑M5)** : l'ajout de génome, mutations, ou base de données externe pourra se faire en prolongeant les classes existantes (ex. `Organism` peut acquérir un champ `genome: Array[int]`) sans casser la sérialité JSON tant que `format_version` est incrémenté. La séparation entre configuration statique (ressource) et état dynamique (JSON) garantit une évolutivité limitée aux changements apportés.

---

**Fin du document** — Ce modèle de données GDScript et stratégie de persistance constitue la référence technique pour la phase d'implémentation M1, sous réserve de la décision restante listée au §9.

## 11. Interfaces minimales entre composants M1

### A. SubstanceRegistry (Composant A)

**Responsabilité** : enregistrer les substances dans le registre global, garantir l'unicité des identifiants, vérifier les références dans les réactions, fournir les définitions de substances.

**Données reçues** :
- `substance_id: int` (clé)
- `name: String`
- `formula: String = ""`
- `unit: String = "UQS"`

**Données retournées** : rien (registre muté en place).

**Dépendances autorisées** : aucune autre structure ; lecture seule du registre.

**Dépendances interdites** : ne stocker pas les stocks environnementaux.

**Opérations** :
- `register(substance: Substance)` → ajoute / rejette en cas d'ID double.
- `get_substance(id: int) -> Substance` → renvoie la `Substance` ou `null` si non trouvée (GDScript 4.x n'a pas de typage nullable).
- `validate_reference(organism_id: int, reaction_id: int, substance_id: int) -> bool` → vérifie que `substance_id` existe dans le registre.

**Effets de bord** : mutation interne du registre ; aucun effet sur les autres composants.

**Erreurs possibles** :
- ID `substance_id` non entier ou négatif → rejet.
- Référence vers une substance inconnue → rejet (configuration invalide).

**Invariants garantis** : chaque `substance_id` unique dans le registre ; toute référence dans une réaction pointe vers un `substance_id` déclaré.

---

### B. ReactionValidator (Composant B)

**Responsabilité** : valider la structure d'une réaction avant utilisation ; contrôler les coefficients, les références, les champs ΔG, les valeurs finies, rejeter les configurations invalides.

**Données reçues** :
- `reaction_id: int`
- `reactants: Array[Array]` — tableau de paires [substance_id: int, coefficient: float]
- `products: Array[Array]` — tableau de paires [substance_id: int, coefficient: float]
- `delta_g_reaction: float = 0.0`
- `delta_g_type: DeltaGType = DeltaGType.STANDARD_BIOCHEMICAL`
- `delta_g_conditions: String = ""`
- `energie_attribuee_par_UR: float`
- `fraction_recuperee: float`
- `limite_debit: float`
- `conditions: Array<String>`

**Données retournées** : `bool` (valide) ou `null` (invalide) ; GDScript 4.x n'a pas de mécanisme d'exception.

**Dépendances autorisées** : aucune autre structure ; accès aux registres `Substance`, `MetabolicReaction`.

**Dépendances interdites** : ne calculer pas les avancées ni les demandes ; validation seule.

**Opérations** :
- `validate(reaction: MetabolicReaction) -> bool` → retourne `true` si toutes les règles de configuration sont satisfaites.
- `check_delta_g(reaction: MetabolicReaction) -> void` (optionnel) → applique les contrôles structurels sur `delta_g_type`/`delta_g_conditions`.

**Effets de bord** : mutation interne du champ `reaction` (marquage comme invalide) ; aucun effet sur les stocks.

**Erreurs possibles** :
- Coefficients ≤ 0 → rejet.
- Doublon intra-liste → rejet.
- Solde net tous nuls avec `energie_attribuee_par_UR > 0` → rejet.
- `delta_g_reaction` présent sans `delta_g_type` → rejet.
- `delta_g_type == CONDITIONAL` sans `delta_g_conditions` non vide → rejet.
- Valeur `energie_attribuee_par_UR < 0` → rejet.

**Invariants garantis** : après validation, la réaction est cohérente et prête à être utilisée par `MetabolismEngine`.

---

### C. EnvironmentGrid (Composant C)

**Responsabilité** : gérer la grille ; déterminer la cellule associée à une position ; fournir les stocks locaux ; conserver les stocks réels comptables ; appliquer les consommations et productions ; vérifier les invariants.

**Données reçues** :
- `world_min: Vector3`
- `world_max: Vector3`
- `grid_origin: Vector3`
- `cell_size: float`
- `grid_dims: Vector3i`
- `cells: Array[Cell]`

**Données retournées** : `Cell` index d'une position (`cell_index(position: Vector3) -> int`), dictionnaire local `Cell.substances`.

**Dépendances autorisées** : lecture du registre `Substance`, `Environment`, `Organism` (pour la position).  
**Dépendances interdites** : ne stocker pas les produits tant qu'ils ne sont pas disponibles au cycle suivant.

**Opérations** :
- `cell_for_position(p: Vector3) -> int` → indice de cellule (`floor((p - grid_origin)/cell_size)`, clamp).
- `set_cell_stock(cell: int, substance_id: int, quantity: float)` → met à jour `Cell.substances`.
- `apply_consumption(organism: Organism, reaction: MetabolicReaction, cycle: int) -> void` → retire les réactifs, ajoute produits (indisponibles jusqu'au cycle suivant).
- `verify_invariants(stocks: Dictionary) -> bool` → assure quantité ≥ 0 et finie.

**Effets de bord** : modification atomique de `Cell.substances` ; pas de propagation avant cycle suivant.

**Erreurs possibles** :
- Position hors volume → clamp, mais `cell_index` doit rester dans `[0, grid_dims-1]`.
- Cellule inexistante (index hors range) → rejet.
- Quantité négative ou NaN/∞ dans `stocks` → signal `violation_inventory`.

**Invariants garantis** : `quantité_exploitable` dérivée des tolérances ; stock comptable conserve la quantité réelle.

---

### D. MetabolismEngine (Composant D)

**Responsabilité** : examiner les réactions candidates ; calculer les avancements maximaux ; produire les demandes en réactifs ; recevoir les allocations ; calculer les produits et gains énergétiques associés.

**Données reçues** :
- `reaction_id: int`
- `reactants: Array[Array]` — tableau de paires [substance_id: int, coefficient: float]
- `products: Array[Array]` — tableau de paires [substance_id: int, coefficient: float]
- `delta_g_reaction: float = 0.0`
- `delta_g_type: DeltaGType = DeltaGType.STANDARD_BIOCHEMICAL`
- `delta_g_conditions: String = ""`
- `energie_attribuee_par_UR: float`
- `fraction_recuperee: float`
- `limite_debit: float`
- `organism: Organism` (optionnel, pour la demande globale)
- `cycle: int` (numéro de cycle courant)

**Données retournées** : `ξ_effectif` (extent effectif), `demande_i,r,s` (quantités demandées), `produits` (quantités générées), `E_récupérée`, `E_dépensée`, `réserves_finales`.

**Dépendances autorisées** : `Substance`, `MetabolicReaction`, `Organism`, `Cell`, `Environment`, `SimulationConfig`.  
**Dépendances interdites** : ne modifier directement les stocks de l'environnement pendant la phase de calcul ; utiliser `MetabolismEngine::calculate()` séparément.

**Opérations** :
- `evaluate(candidates: Array[MetabolicReaction]) -> Array[Array]` → pour chaque réaction candidate, calcule `ξ_max` (chaque élément est une paire `[réaction_id, ξ_max]`).
- `allocate(requests: Dictionary[int, float]) -> Dictionary[int, float]` → distribution concurrentielle proportionnelle (clé : substance_id).
- `compute_energy(ξ: float, energie_attribuee: float, fraction: float) -> float` → E_récupérée.
- `compute_maintenance(dt: float) -> float` → E_maintenance.
- `compute_displacement(position_init: Vector3, direction: Vector3, distance_real: float) -> float` → E_déplacement.

**Effets de bord** : ne modifie pas les stocks ; les résultats sont temporaires (`_temp_results`).  

**Erreurs possibles** :
- Réaction sans produit → rejet (validation).
- `ξ_max` négatif → rejet.
- Allocation dépasse `limite_debit` → clamp à `limite_debit`.

**Invariants garantis** : conservation comptable des réactifs/produits ; bilan énergétique via `E_récupérée − E_dépensée`.

---

### E. ResourceAllocator (Composant E)

**Responsabilité** : collecter toutes les demandes ; résoudre les concurrences par substance et par cellule ; appliquer l'allocation proportionnelle ; prendre en compte plusieurs réactions du même organisme ; respecter l'ordre canonique ; ne pas introduire de priorité biologique.

**Données reçues** :
- `organism: Organism`
- `reaction_id: int` (par réaction)
- `cell: int` (cellule de la position de début de cycle)
- `initial_stocks: Dictionary[int, float]` (état initial des stocks de la cellule)

**Données retournées** : `allocations: Dictionary[int, float]` (quantité allouée par réaction), `demandes_total: Dictionary[int, float]` (clé : substance_id).

**Dépendances autorisées** : `Cell`, `Environment`, `MetabolicReaction`, `Organism`, `SimulationConfig`.  
**Dépendances interdites** : ne précalculer pas les consommations avant allocation ; ne prioriser aucune réaction.

**Opérations** :
- `collect_requests(organism: Organism) -> Array[Request]` où `Request` est un dictionnaire `{reaction_id: int, reactants: Array[Array], products: Array[Array], xi_max: float}`.
- `resolve_concurrent(cell: int, reactions: Array[int], stocks: Dictionary[int, float]) -> Dictionary[int, float]` → allocation proportionnelle.
- `apply_allocation(allocations: Dictionary[int, float], stocks: Dictionary) -> void` → met à jour `Cell.substances` et `Cell.stocks` (stock comptable).

**Ordre canonique** : tri des organismes par `id` croissant ; tri des réactions par `reaction_id` croissant.

**Effets de bord** : mutation atomique de `Cell.substances` ; pas de propagation avant cycle suivant.

**Erreurs possibles** :
- Cellule index hors plage → rejet.
- Stock négatif après allocation → signal `violation_inventory`.
- Ordre d'entrée différent → résultat identique grâce au tri canonique (pas de dépendance à l'ordre).

**Invariants garantis** : total alloué ≤ total disponible ; respect de `limite_debit` par réaction.

---

### F. MovementSystem (Composant F)

**Responsabilité** : calculer le déplacement ; appliquer les limites du monde ; calculer la distance réelle ; calculer le coût énergétique du déplacement ; gérer les compteurs de persistance de direction selon les phases définies.

**Données reçues** :
- `position_init: Vector3`
- `direction: Vector3`
- `movement_speed: float`
- `movement_cost: float`
- `direction_persistence_cycles: int`
- `dt: float`

**Données retournées** : `position_finale: Vector3`, `distance_réelle: float`, `E_déplacement: float`, `direction_after: Vector3`.

**Dépendances autorisées** : `Organism`, `Direction` (vecteur unitaire), `MovementParams` (paramètres de mouvement).  
**Dépendances interdites** : ne gérer pas la mortalité ou la respiration.

**Opérations** :
- `move(cycle: int) -> void` → 
   1. lire `direction`,
   2. `distance_proposed = movement_speed * dt`,
   3. `position_tentative = position + direction * distance_proposed`,
   4. `position_finale = clamp(position_tentative, world_min, world_max)`,
   5. `distance_réelle = length(position_finale - position_init)`,
   6. `E_déplacement = movement_cost * distance_réelle`,
   7. `position = position_finale`,
   8. décrémenter `direction_cycles_remaining`.

**Comportement aux limites** : clamp par mur ; direction n'est pas reflétée ; renouvellement de direction reste régi par `direction_persistence_cycles`.

**Effets de bord** : mutation `position`, `direction_cycles_remaining`.

**Erreurs possibles** :
- Direction non finie ou nulle → rejet (Cas A/B).
- Norme hors tolérance → rejet (Cas A).
- Position initiale hors volume → rejet (T-16).
- `distance_réelle` nulle contre un mur → `E_déplacement = 0` mais maintenance continue.

**Invariants garantis** : `position` reste dans `[world_min, world_max]` ; `direction_cycles_remaining` décrémente chaque cycle pour organismes vivants.

---

### G. EnergySystem (Composant G)

**Responsabilité** : calculer les gains issus des réactions effectivement allouées ; calculer la maintenance ; calculer le coût du déplacement ; appliquer le bilan net unique ; borner les réserves ; déterminer la mortalité énergétique.

**Données reçues** :
- `organisms: Array[Organism]`
- `environment: Environment`
- `simulation_config: SimulationConfig`
- `reaction_results: Array<Result>` (per organism/reaction)
- `allocations: Dictionary[int, float]`
- `displacements: Array[DisplacementResult]` (distance, cost)


**Données retournées** : `reserves_finales: Array[float]`, `energy_gained: Array[float]`, `energy_spent: Array[float]`, `mortality_count: int`, `total_reserves: float`.

**Dépendances autorisées** : `MetabolismEngine`, `MovementSystem`, `Organism`, `Cell`, `Environment`, `SimulationState`.  
**Dépendances interdites** : ne dupliquer le calcul énergétique dans `EnergySystem` ; ne calculer pas la reproduction.

**Opérations** :
- `gain(organism, reaction, ξ, energie_attribuee, fraction) -> float` → E_récupérée.
- `maintenance(dt) -> float`.
- `displacement(position_init, direction, distance_real) -> float` (utilise MovementSystem).
- `net_balance(reserves_initiales, gain, maintenance, displacement) -> float` → réserves finales.
- `mortality_if(reserves_finales <= 0) -> bool`.

**Effets de bord** : mise à jour des `reserves` de l'organisme ; pas de modification des stocks.

**Erreurs possibles** :
- Réserve finale < 0 → mort énergétique (alive = false).
- `energie_attribuee_par_UR < 0` → rejet de la réaction (validation).

**Invariants garantis** : bilan net unique ; réserves bornées `[0, reserves_max]`.

---

### H. SimulationEngine (Composant H)

**Responsabilité** : coordonner le cycle complet ; imposer les phases globales ; garantir la lecture de l'état initial ; appeler les composants dans le bon ordre ; assurer la cohérence des mises à jour.

**Données reçues** :
- `initial_state: SimulationState` (lecture de l'état initial)
- `config: SimulationConfig`
- `organisms: Array[Organism]`
- `environment: Environment`
- `reaction_configs: Array[MetabolicReaction]`

**Données retournées** : `next_simulation_state: SimulationState` (après un cycle), `log: Array[String]` (événements).

**Dépendances autorisées** : `MetabolismEngine`, `ResourceAllocator`, `MovementSystem`, `EnergySystem`, `RandomService`, `SubstanceRegistry`, `ReactionValidator`, `EnvironmentGrid`, `SimulationState`.  
**Dépendances interdites** : contenir les détails métier des réactions, d'allocation ou de déplacement.

**Opérations** :
- `run_cycle(cycle: int) -> SimulationState` → exécute les étapes 1–11 (voir séquence ci-dessous).
- `read_initial(state: SimulationState) -> SimulationState` (lecture).
- `write_state(state: SimulationState) -> void` (sauvegarde JSON).

**Ordre d'appel** (phase globale par cycle) :
1. Lecture état initial de tous les organismes vivants et de l'environnement (Étape 1–2).
2. Évaluation des réactions possibles (`ξ_max`) pour tous les organismes et réactions (Étape 3).
3. Calcul des demandes en réactifs (Étape 4).
4. Résolution concurrentielle globale par cellule (Étape 5).
5. Application des consommations et productions (Étape 6).
6. Calcul de l'énergie récupérée (Étape 7).
7. Calcul de la maintenance (Étape 8).
8. Calcul et application du déplacement (Étape 9).
9. Bilan net des réserves et bornage unique (Étape 10).
10. Vérification de survie (`alive = false` si réserves ≤ 0) (Étape 11).
11. Mise à jour historique (`cycles_lived++` pour vivants) (Étape 12).
12. Décrémentation des compteurs de direction (Étape 13).
13. Gestion RNG et renouvellement de direction si nécessaire (Étape 14–15).

**Effets de bord** : mutation des champs `position`, `direction`, `reserves`, `alive`, `direction_cycles_remaining`, `cycles_lived`.

**Erreurs possibles** :
- Cycle avec organismes morts : ils sont ignorés des cycles suivants.
- RNG invalide (vecteur nul/non fini) → signal `RNG_error`.
- Aucun état RNG persistant n'est restauré (stratégie Option 2) ; la reproductibilité provient de la graine et des identifiants d'événements.

**Invariants garantis** : ordre canonique (tri id puis reaction_id) ; calcul simultané sur état initial ; produits marqués indisponibles jusqu'au cycle suivant.

---

### I. RandomService (Composant I)

**Responsabilité** : fournir les tirages nécessaires ; respecter la stratégie RNG finalement retenue ; garantir des événements identifiables ; rendre possible la sauvegarde/restauration si applicable.

**Données reçues** :
- `seed: int`
- `event_type: String`
- `organism_id: int`
- `cycle: int`
- `organism: Organism` (optionnel)

**Données retournées** : vecteur direction normalisé, nouvelle direction après renouvellement, événement identifiant.

**Dépendances autorisées** : `RandomService` (générateur), `Organism`, `SimulationState`.  
**Dépendances interdites** : ne choisir pas la stratégie RNG ; ne générer pas de vecteurs aléatoires pour chaque organisme/cycle.

**Opérations** :
- `draw_event(event_type: String, organism_id: int, cycle: int)` → retourne une structure (pseudo-code `EventInfo`) composée de `direction_normalized: Vector3`, `new_direction: Vector3` (ou `null` si non renouvellement), `event_key: String`.
- `reset(organism_id: int, cycle: int) -> void` (non applicable : aucune stratégie avec état retenue).

**Effets de bord** : mutation des états internes du générateur ; pas de propagation vers les composants.

**Erreurs possibles** :
- Génération d'un vecteur nul ou non fini → événement `RNG_error` (rejet).
- Identifiant d'événement insuffisant (uniquement graine+id+cycle+type) → rejet.

**Invariants garantis** : identifiant d'événement unique ; même graine → mêmes tirages.

---

### J. SimulationState / SaveService (Composants J)

**Responsabilité** : représenter un état complet de simulation ; permettre sa sauvegarde ; permettre sa restauration ; conserver les données nécessaires à la reproductibilité.

**Données reçues** : `absolute_cycle`, liste des organismes, environnement, config, `save_format_version`, `engine_version`.

**Données retournées** : `SimulationState` restauré (identique si format reconnu).

**Dépendances autorisées** : `SimulationEngine`, `ResourceAllocator`, `MetabolismEngine`, `MovementSystem`, `EnergySystem`, `RandomService`, `SubstanceRegistry`, `ReactionValidator`, `EnvironmentGrid`.  
**Dépendances interdites** : mélanger logique biologique et sérialisation.

**Opérations** :
- `to_json() -> String` (sérialisation).
- `from_json(json_string: String) -> SimulationState` (restauration).
- `update(cycle: int) -> void` (avance d'un cycle).

**Effets de bord** : mutation des champs `organisms`, `environment`, `config`, `save_format_version`.

**Erreurs possibles** :
- Format incompréhensible → refuse la sauvegarde, affiche message.
- Champs manquants obligatoires → restauration avortée.
- Version moteur incompatible → blocage, option "Forcer".

**Invariants garantis** : après restauration, l'état reproduit exactement si format compatible (aucun état RNG persistant avec la stratégie Option 2).

---

### Diagramme des composants

```mermaid
graph TD
    RS[SubstanceRegistry] --> Config[SimulationConfig]
    RC[ReactionValidator] --> Req[MetabolicReaction]
    EG[EnvironmentGrid] --> Pos[Organism.position]
    ME[MetabolismEngine] --> Req
    RA[ResourceAllocator] --> Req
    MS[MovementSystem] --> Pos
    ES[EnergySystem] --> ME
    HS[SimulationEngine] --> ME
    RS --> ME
    RC --> ME
    EG --> ME
    RA --> ME
    MS --> ME
    ES --> ME
    HS --> ME
    IR[RandomService] --> IRGen[RNG Generator]
    SJ[SimulationState/SaveService] --> ME
    style RS fill:#e3f2fd
    style RC fill:#e8f5e9
    style EG fill:#fff3e0
    style ME fill:#fff3e0
```

*(Note : mermaid syntax simplified; see full diagram below)*

---

### Séquence d'un cycle complet (ordre canonique)

```
for cycle in 1..N:
    # Phase 1 – Lecture état initial
    init_states()
    # Phase 2 – Évaluation candidates
    for each organism sorted by id asc:
        for each reaction in organism.reactions sorted by reaction_id asc:
            evaluate_candidate(organism, reaction, cycle)  # calc ξ_max
    # Phase 3 – Demandes
    requests = compute_demands(all organisms, all reactions)
    # Phase 4 – Allocation concurrentielle (par cellule)
    allocations = resolve_concurrent(requests, cells_of_positions)
    # Phase 5 – Application consommations/productions
    apply_consumption(allocations)
    # Phase 6 – Gains énergétiques
    energy_recovered = sum(ξ * energie_attribuee * fraction_recuperee)
    # Phase 7 – Maintenance
    maintenance = maintenance_cost_per_second * Δt
    # Phase 8 – Déplacement
    displacement = move(...)
    # Phase 9 – Bilan réserves unique
    reserves_final = clamp(reserves_initiales + energy_recovered - maintenance - displacement, 0, reserves_max)
    # Phase 10 – Mortalité
    alive = reserves_final <= 0
    # Phase 11 – Historique
    if alive: cycles_lived += 1
    # Phase 12 – Compteurs direction
    for organism still alive: direction_cycles_remaining -= 1
    # Phase 13 – RNG & nouvelle direction si besoin
    handle_rng_and_direction()
    # Advance cycle
    absolute_cycle += 1
```

---

### Tableau des responsabilités

| Composant | Responsabilité principale |
|-----------|--------------------------|
| SubstanceRegistry | Unique IDs, références valides |
| ReactionValidator | Validation structure/coefficients/ΔG |
| EnvironmentGrid | Grille, cell_index, stocks locaux, consommation/production |
| MetabolismEngine | Avancement, demande, produit, gain énergie |
| ResourceAllocator | Collecte, concurrence, allocation proportionnelle, ordre canonique |
| MovementSystem | Déplacement, limites monde, distance, coût, compteurs direction |
| EnergySystem | Gains, maintenance, déplacement, bilan, mortalité énergétique |
| SimulationEngine | Orchestration du cycle, phases, lecture/écriture état |
| RandomService | Tirages, événements identifiables, RNG state |
| SimulationState/SaveService | État complet, sauvegarde JSON, restauration |

---

### Exemples de signatures GDScript (extraits)

```gdscript
# SubstanceRegistry
func register(sub: Substance) -> void:
    var exists = get_substance(sub.id)
    if exists:
        return "ID duplicate"
    else:
        self._registry[sub.id] = sub
        return "OK"

func get_substance(id: int) -> Substance:
    return self._registry.get(id)

func validate_reference(org_id: int, rxn_id: int, sub_id: int) -> bool:
    return sub_id in self._registry

# ReactionValidator
func validate(reaction: MetabolicReaction) -> bool:
    if reaction.reactants.size() == 0 or reaction.products.size() == 0:
        return false
    for r in reaction.reactants:
        if not check_coeff(r) or not check_duplicates(r):
            return false
    ...
    return true

# EnvironmentGrid
func cell_for_position(p: Vector3) -> int:
    var idx = floor((p - grid_origin) / cell_size)
    return clamp(idx, 0, grid_dims.x - 1)  # per component

# MetabolismEngine
func evaluate(candidate: MetabolicReaction, org: Organism, cycle: int) -> float:
    ...

# ResourceAllocator
func resolve_concurrent(cell: int, reactions: Array[int], stocks: Dictionary) -> Dictionary:
    ...

# MovementSystem
func move(organism: Organism, cycle: int) -> void:
    ...

# EnergySystem
func update_organism(org: Organism, env: Environment, config: SimulationConfig) -> void:
    ...

# SimulationEngine
func run_cycle(initial_state: SimulationState, config: SimulationConfig) -> SimulationState:
    ...

# RandomService
func draw_event(event_type: String, organism_id: int, cycle: int) -> Dictionary:
    ...

# SimulationState/SaveService
func save_to_file(path: String) -> void:
    ...
func load_from_file(path: String) -> SimulationState:
    ...
```

---

### Décisions résolues (rappel)

1. Stratégie RNG → **Option 2** (génération déterministe par événement, pas d'état `rng_state` persistant). Identifiant d'événement : `seed + organism.id + cycle + event_type + context_index`.
2. Grille 3D régulière confirmée.
3. Seuils de tolérance numériques par domaine (à documenter à l'implémentation).
4. Cartographie des IDs RNG : `seed + organism.id + cycle + event_type + context_index`.
5. Versionnement initial du format de sauvegarde : **1**.

Toutes ne bloquent pas la définition des interfaces.

---

### Risques identifiés

- Restriction de la sauvegarde RNG jusqu'à choix RNG.
- Complexité de la gestion des tolérances centralisées.
- Nécessité de tests T‑09/T‑15 une fois implémenté.

---

### Conformité M0 / M1

- Pas de Node par organisme ✓
- Simulation indépendante du rendu ✓
- Déterminisme (ordre canonique, graine) ✓
- Typage strict ✓
- Aucune base externe ✓
- Pas de génome/mutation ✓
- Invariants explicites ✓
- Erreurs signalées, jamais corrigées silencieusement ✓

**Le document est prêt à être utilisé comme spécification d'interfaces pour l'implémentation M1.**

---

## 12. Décisions résolues (arbitrage M1)

Cette section consigne les décisions ouvertes de §9, arbitrées pour le lancement M1. Les critères de rejet (option inadaptée) et les justifications sont fournis.

### Décision 1 — Stratégie RNG : **Option 2** (génération déterministe par événement, sans état supplémentaire)

- **Option 1** (générateurs avec état courant, sauvegardés dans `rng_state`) a été écartée : elle introduit la complexité de la sérialisation d'état (moteur de PRNG, format, restauration exacte) pour un besoin M1 encore limité (renouvellement de direction uniquement).
- **Option 2** (génération déterministe par événement, identifiant `seed + org.id + cycle + type événement + contexte`) est retenue : reproductibilité garantie par la sérialisation des identifiants des événements, pas par la restauration d'état.
- Conséquence : `SimulationState` ne contient plus de champ `rng_state` ; seuls les identifiants d'événements aléatoires sont persistés si nécessaire.

### Décision 2 — Niveau de détail de la grille spatiale : **grille 3D régulière confirmée**

- Le modèle « zone = position exacte, sans partage » n'est pas retenu pour M1 : il empêche la sémantique de partage de stocks entre organismes de même cellule (§9.1/§9.2) et alourdit le modèle. La grille 3D régulière (§9.1) est confirmée, avec `grid_origin = world_min` (convention recommandée).

### Décision 3 — Tolérances numériques : politique par domaine, valeurs non fixées

- Le document maintient la politique de tolérances par domaine (§9.3 du design organismique, §9.3 de ce document) sans fixer de valeurs arbitraires.
- Les valeurs de référence pour l'implémentation (ex. : seuil de neutralisation UQS ≈ 0, seuil de normalité direction ε_dir ≈ 1e-3) seront documentées dans la spécification d'implémentation et couvertes par les tests (cas proches des seuils).

### Décision 4 — Cartographie des IDs RNG : confirmée par identifiant d'événement

- Identifiant d'événement aléatoire : `seed + organism.id + cycle (numéro absolu) + type d'événement + indice/contexte le cas échéant` (§12.1 du design organismique). Ce mapping est confirmé et applicable aux deux options de RNG.

### Décision 5 — Versionnement initial du format de sauvegarde : **1**

- Au lancement M1, `save_format_version = 1`. Tout changement structurel des objets incrémente `format_version` (§8.1) et bloque la restauration des formats incompatibles. 
