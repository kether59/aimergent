# AIMERGENT — Mission M1 : Conception du modèle de données GDScript et de persistance

**Statut** : CORRIGÉ — NON VALIDÉ (mission corrective #8 : harmonisation avec les conceptions 01 V2.5.2 et 05 V2.6.0). La validation finale appartient à l'utilisateur.
**Date** : 2026-12-28 (conception initiale : 2026-12-24)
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
| **SimulationConfig** | Paramètres statiques de la simulation (déterminisme, physiques, etc.). | `dt: float`, `movement_speed: float`, `movement_cost: float`, `direction_persistence_cycles: int`, `maintenance_cost_per_second: float`, `reserves_initiales: float`, `reserves_max: float`, `seed: int`, `grid: Environment` (géométrie seule), `reactions: Array[MetabolicReaction]`, `initial_stocks: Dictionary[int, Dictionary[int, float]]`, `renewal_rates: Dictionary[int, Dictionary[int, float]]` |
| **SimulationState** | Instantané complet d'une simulation à un cycle donné, pour sauvegarde/restoration. | `absolute_cycle: int`, `organisms: Array[Organism]`, `environment: Environment`, `config: SimulationConfig`, `save_format_version: int`, `engine_version: String` |
| **ReactantDemand** | Demande d'un réactif pour une réaction (§3.8). | `substance_id`, `coefficient`, `required_quantity` |
| **ReactionRequest** | Demande réactionnelle complète d'une réaction d'un organisme (§3.8). | `organism_id`, `reaction_id`, `cell_id`, `xi_max`, `reactants: Array[ReactantDemand]` |
| **ReactionAllocation** | Résultat d'allocation d'une réaction : un seul avancement effectif (§3.8). | `organism_id`, `reaction_id`, `cell_id`, `xi_effective` |
| **AllocationResult** | Résultat global d'allocation d'un cycle (§3.8). | `allocations: Array[ReactionAllocation]`, `consumed_by_cell` |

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
var grid: Environment                      # géométrie (world_min, world_max, grid_origin, cell_size, grid_dims) ; Environment.cells reste vide dans la configuration
var reactions: Array[MetabolicReaction]    # configuration métabolique (remplace l'ancien nom reaction_configs)
var initial_stocks: Dictionary[int, Dictionary[int, float]]  # cell_id → substance_id → UQS (stock initial ; jamais utilisé pour l'allocation)
var renewal_rates: Dictionary[int, Dictionary[int, float]]   # cell_id → substance_id → UQS/cycle (apport externe, §5.5)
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

### 3.8 Demandes et résultats d'allocation (contrats de données)

Ces structures transportent les demandes réactionnelles complètes entre `MetabolismEngine` et `ResourceAllocator` (contrats dans `03-interfaces-composants.md`, §2.D et §2.E). Elles ne sont pas modifiées pendant la résolution d'un cycle.

```gdscript
class_name ReactantDemand

# Identifiant de la substance réactif (déclarée dans le registre).
var substance_id: int

# Coefficient stœchiométrique a(i,r,s) : UQS/UR, strictement positif.
var coefficient: float

# Quantité nécessaire pour l'avancement demandé : d(i,r,s) = xi_max × coefficient (UQS/cycle, fini, ≥ 0).
var required_quantity: float
```

```gdscript
class_name ReactionRequest

# Organisme demandeur et réaction de sa configuration (couple unique dans un cycle).
var organism_id: int
var reaction_id: int

# Cellule de la position de début de cycle (01 §9.1, §11.1).
var cell_id: int

# Avancement maximal demandé ξ_max(i,r) : UR/cycle, fini, ≥ 0 ; 0 si limite_debit = 0 ou si un réactif est absent de la cellule.
var xi_max: float

# Tous les réactifs de la réaction (au moins un), un élément par substance.
var reactants: Array[ReactantDemand]
```

```gdscript
class_name ReactionAllocation

var organism_id: int
var reaction_id: int
var cell_id: int

# Avancement effectif ξ_effectif(i,r) : UR/cycle, UNIQUE pour tous les réactifs de la réaction.
# Invariant : 0 ≤ xi_effective ≤ xi_max de la demande correspondante.
var xi_effective: float
```

```gdscript
class_name AllocationResult

# Une entrée par ReactionRequest, triée par (cell_id, organism_id, reaction_id) pour un affichage stable.
# Cet ordre ne confère aucune priorité.
var allocations: Array[ReactionAllocation]

# cell_id → substance_id → C_total(s) : consommation totale de la substance dans la cellule (UQS).
var consumed_by_cell: Dictionary[int, Dictionary[int, float]]
```

Unités distinctes : avancements en UR (`xi_*`), quantités de substance en UQS (`required_quantity`, `consumed_by_cell`), coefficients en UQS/UR (`coefficient`).

---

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
| `coefficient` | `float` | UQS/UR | Strictement positif (>0) ; coefficient stœchiométrique (conception 05, §2). |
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
| `initial_stocks` | `Dictionary[int, Dictionary[int, float]]` | UQS | Stock initial par cellule et substance ; clé absente = 0 UQS. |
| `renewal_rates` | `Dictionary[int, Dictionary[int, float]]` | UQS/cycle | Apport externe appliqué une fois par cycle ; clé absente = pas de renouvellement. |
| `required_quantity`, `consumed_by_cell`, stocks | `float` | UQS | Quantités de substance. |
| `xi_max`, `xi_effective` | `float` | UR (par cycle) | Avancements. `limite_debit` est exprimé en UR/cycle. |
| `cell_id` | `int` | — | Entier dans [0, N−1], N = grid_dims.x · grid_dims.y · grid_dims.z (§5.5). |
| `substance_id` | `int` | — | Doit exister dans le registre (§5.5). |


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
| `Cell` | `substances` (quantités comptables UQS) | `EnvironmentGrid` **seul** écrit : `commit_reactions` puis `apply_renewal`, une mise à jour par cellule et par cycle (03, §2.C). Absence de clé = 0 UQS. `substance_id` doit exister dans le registre. Valeurs finies et ≥ 0. Les autres composants lisent uniquement. |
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

### 5.5 Contrats de quantités, taux et identifiants

Ces règles s'appliquent à toutes les structures de ce document. Elles sont cohérentes avec les conceptions 01 (V2.5.2) et 05 (V2.6.0), qui priment en cas de contradiction.

| Grandeur | Unité | Domaine | Règle |
|----------|-------|---------|-------|
| Quantité de substance (stock, `initial_stocks`, consommation, production) | UQS | fini, ≥ 0 | Jamais de valeur négative, NaN ou ±∞. Aucun clamp silencieux (01 §9.1 B). |
| Taux de renouvellement `renewal_rates[cell_id][substance_id]` | UQS/cycle | fini, ≥ 0 | Appliqué **une fois par cycle**, sans multiplication : `renew_quantity = renewal_rates[cell_id][substance_id]` (05 §7.3). Aucun facteur `cycle_duration`. |
| Avancements `xi_max`, `xi_effective` | UR (par cycle) | fini, ≥ 0 | `xi_effective ≤ xi_max ≤ limite_debit` (05 §6.2, §6.4). |
| Coefficient stœchiométrique | UQS/UR | fini, > 0 | Réactifs et produits (01 §5.1). |
| `limite_debit` | UR/cycle | fini, ≥ 0 | 0 : la réaction ne peut pas avancer pendant le cycle (05 §6.1). |
| Énergie, réserves | UE | fini ; réserves dans [0, reserves_max] | Hors allocation de substances (01 §6.5). |

Règles d'identifiants et d'absence :
- **Finitude** : toute valeur est vérifiée par `is_finite()`. Une valeur très grande mais finie (ex. 1.5e308) est valide ; aucun seuil du type `> 1e308` n'est utilisé.
- **Absence ≠ inconnu** : une clé **absente** d'un dictionnaire (`Cell.substances`, `initial_stocks`, `renewal_rates`) vaut 0 UQS ou « pas de renouvellement ». Un `substance_id` **présent mais inconnu du registre** est une erreur : rejet à la configuration (§6.1), refus à la restauration (§8.2).
- **`substance_id`** : entier déclaré dans `SubstanceRegistry`.
- **`cell_id`** : entier dans [0, N−1], avec N = grid_dims.x · grid_dims.y · grid_dims.z. Convention proposée, à valider : `cell_id = x + grid_dims.x · (y + grid_dims.y · z)`, où (x, y, z) est l'indice de cellule défini en 01 §9.1 (`cell_index`). `Environment.cells[cell_id]` désigne la cellule correspondante.
- **Aucun état RNG** : aucune de ces structures ne contient de `rng_state` (stratégie Option 2, §12).

---

## 6. Validation des données

### 6.1 Étapes de validation à l'initialisation

1. **Registre des substances** : chaque `substance_id` référencé dans les réactions doit exister dans le registre global. ID dupliqués → rejet. Chaque `substance_id` de `initial_stocks` et de `renewal_rates` doit aussi exister dans le registre global : un identifiant inconnu entraîne le **rejet** de la configuration (il n'est jamais traité comme 0). Chaque `cell_id` de ces dictionnaires doit être un entier dans [0, N−1] (§5.5).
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
- **Restauration** : création d'un `SimulationState` à partir du JSON et rechargement des ressources statiques (registre, réactions, géométrie). Aucun état RNG n'est restauré (Option 2) : les tirages dérivent de la graine et des identifiants d'événements. Les règles de cohérence du §8.2 s'appliquent (substance inconnue, cellule invalide, configuration divergente : refus). Si le format est inconnu ou incompatible, le moteur refuse la restauration et invite l'utilisateur à mettre à jour la configuration (pas de conversion automatique non prévue).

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
- une **clé absente** d'un dictionnaire vaut 0 UQS / pas de renouvellement ; un `substance_id` **présent mais inconnu du registre** entraîne le refus de restauration (§8.2) ;
- `cells` est une liste : l'indice d'une cellule dans `cells` est son `cell_id` (§5.5). Les clés JSON, toujours des chaînes, sont converties en entiers ; une clé non entière est refusée ;
- une quantité négative ou non finie, ou un taux de renouvellement négatif ou non fini, est rejetée à la restauration ;
- le stock de sortie d'une cellule (`cells[i].substances`) est l'état courant ; `initial_stocks` est la source de l'état initial.

### 8.1 Comportement attendu face à des formats inconnus/incomplets/incompatibles

- **Format inconnu** (`format_version` absent ou non reconnu) : le moteur refuse la sauvegarde et affiche un message « Format de sauvegarde inconnu ; veuillez utiliser une sauvegarde compatible ou démarrer une nouvelle simulation ».
- **Format incomplet** (champs manquants obligatoires) : restauration avortée ; moteur propose de compléter les champs manquants avec valeurs par défaut ou de démarrer à zéro.
- **Format incompatible** (version du moteur supérieure ou inférieure détectée, ou `engine_version` différent) : restauration bloquée ; affichage d'un avertissement indiquant la version du moteur ayant créé la sauvegarde et celle actuelle, avec option « Forcer la restauration » (qui peut mener à des résultats indéfinis, à utiliser uniquement à des fins de débogage).
- **Sauvegarde future** : à chaque modification structurelle des objets (ajout/suppression de champs), `format_version` est incrémenté. Le moteur peut choisir d'appliquer des migrations simples (ex. conversion de anciens formats vers le nouveau) ou simplement exiger un nouveau départ.

---

### 8.2 Règles de restauration (cohérence configuration / sauvegarde)

1. Chaque `substance_id` présent dans `cells[i].substances`, `initial_stocks` ou `renewal_rates` doit être résolu par le registre chargé. Sinon : **refus de restauration**, erreur `unknown_substance` (identifiant signalé). Aucune substitution, aucun abandon silencieux.
2. Chaque `cell_id` (indice dans `cells`, clés de `initial_stocks` et de `renewal_rates`) doit être dans [0, N−1] ; sinon refus (`invalid_cell`).
3. Toutes les valeurs restaurées (quantités, taux, positions, réserves) sont **revalidées** selon le §5 : finitude et non-négativité. Une valeur invalide entraîne le refus, jamais une correction.
4. `seed`, `initial_stocks` et `renewal_rates` du JSON doivent être identiques à ceux de la configuration chargée ; sinon refus (`config_mismatch`). La configuration ne peut pas remplacer silencieusement une sauvegarde.
5. La sérialisation doit conserver la précision nécessaire à la restauration des flottants (05 §9). Cette propriété doit être vérifiée par test, non supposée.

Point ouvert (voir `03-interfaces-composants.md`, §10) : le registre des substances n'est pas inclus dans le JSON v1 ; la restauration dépend donc d'un registre chargé séparément.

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

## 11. Interfaces entre composants M1 : renvoi

Les contrats fonctionnels (signatures, responsabilités, ordre du cycle, erreurs, déterminisme) sont définis **uniquement** dans `03-interfaces-composants.md`. Ce document définit les structures de données échangées (§3.6 à §3.8).

Les anciens contrats de cette section ont été retirés car ils contredisaient les conceptions 01 et 05 (mission corrective #8) : allocation `allocate()` dupliquée dans plusieurs composants, transmission de `initial_stocks` à l'allocateur, demandes par réactif indépendantes sans avancement commun, renouvellement multiplié par `cycle_duration`, signatures sans cohérence avec le pseudo-code. Garder deux versions des contrats dans deux documents était la cause directe de ces divergences.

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
