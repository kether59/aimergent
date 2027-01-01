# AIMERGENT — Mission M1 : Conception du modèle de données GDScript et de persistance

**Statut** : HARMONISÉ — revue finale M1 (2026-12-28) : décisions humaines A à D intégrées ; références 01 V2.5.2 (validé) et 05 V2.6.0 (validé). La validation finale du document appartient à l'utilisateur.
**Statut de validation (2026-12-30)** : synchronisation documentaire float64 effectuée ; relecture intégrale effectuée ; validation humaine en attente ; implémentation du contrat numérique non réalisée.
**Date** : 2026-12-28 (conception initiale : 2026-12-24)
**Auteur** : OpenCode

---

## 1. Inventaire des objets

Cette section recense toutes les structures de données nécessaires au fonctionnement minimum du simulateur M1.

| Objet | Description | Champs clés |
|-------|-------------|------------|
| **Substance** | Identité d'une matière chimique dans le registre global. | `id: int`, `name: String`, `formula: String = ""`, `unit: "UQS"` |
| **MetabolicReaction** | Réaction métabolique configurable, consommant/produisant des substances. | `reaction_id: int`, `reactants: Array[Array]`, `products: Array[Array]`, `has_delta_g_reaction: bool = false`, `delta_g_reaction: float = 0.0`, `delta_g_type: DeltaGType = DeltaGType.ABSENT`, `delta_g_conditions: String = ""`, `energie_attribuee_par_UR: float`, `fraction_recuperee: float`, `conditions: Array<String>`, `limite_debit: float` |
| **Organism** | État vivant d'un individu unicellulaire. | `id: int`, `alive: bool`, `cycles_lived: int`, `position: Vec3d`, `direction: Vec3d`, `direction_cycles_remaining: int`, `reserves: float`, `reactions: Array[int]` (références vers `MetabolicReaction`). `reserves_max` n'est pas un champ de `Organism` (D5) : la borne est `SimulationConfig.reserves_max`. |
| **Cell** | Stockage local des quantités de substances dans une grille discrète. | `substances: Dictionary[int, float]` (clé : substance_id ; valeur : quantité comptable en UQS ; absence de clé = 0 UQS ; valeurs finies et ≥ 0 ; substance_id doit exister dans le registre) |
| **AquaticEnvironment** | Description du volume aquatique et de sa grille spatiale. | `world_min: Vec3d`, `world_max: Vec3d`, `grid_origin: Vec3d`, `cell_size: float`, `grid_dims: Vector3i`, `cells: Array[Cell]` |
| **SimulationConfig** | Paramètres statiques de la simulation (déterminisme, physiques, etc.). | `dt: float`, `movement_speed: float`, `movement_cost: float`, `direction_persistence_cycles: int`, `maintenance_cost_per_second: float`, `reserves_initiales: float`, `reserves_max: float`, `seed: int`, `substances: Array[Substance]` (registre), `grid: AquaticEnvironment` (géométrie seule), `reactions: Array[MetabolicReaction]`, `initial_stocks: Dictionary[int, Dictionary]`, `renewal_rates: Dictionary[int, Dictionary]` |
| **SimulationState** | Instantané complet d'une simulation à un cycle donné, pour sauvegarde/restoration. | `absolute_cycle: int`, `organisms: Array[Organism]`, `environment: AquaticEnvironment`, `config: SimulationConfig`, `save_format_version: int`, `engine_version: String` |
| **ReactantDemand** | Demande d'un réactif pour une réaction (§3.8). | `substance_id`, `coefficient`, `required_quantity` |
| **ReactionRequest** | Demande réactionnelle complète d'une réaction d'un organisme (§3.8). | `organism_id`, `reaction_id`, `cell_id`, `xi_max`, `reactants: Array[ReactantDemand]` |
| **ReactionAllocation** | Résultat d'allocation d'une réaction : un seul avancement effectif (§3.8). | `organism_id`, `reaction_id`, `cell_id`, `xi_effective` |
| **AllocationResult** | Résultat global d'allocation d'un cycle (§3.8). | `allocations: Array[ReactionAllocation]`, `consumed_by_cell`, `neutralized_by_cell` |
| **OpResult** | Enveloppe de résultat d'une opération : succès, succès sans résultat, ou erreur catégorisée (§3.9). | `status`, `value`, `error_category`, `error_context` |
| **StockReading** | Lecture pure d'un stock par la politique de tolérance (§3.9). | `stock_real`, `exploitable`, `neutralized` |

> **Note** : GDScript 4.x n'a pas de types nullables (`String?`, `float?` n'existent pas). Les champs optionnels utilisent une valeur sentinelle documentée (`String = ""`, `float = 0.0`) ; la présence/absence réelle est tranchée par les règles de validation §5.1 et §6.1. Note : pour le champ `delta_g_reaction` du `MetabolicReaction`, la présence est quant à elle explicitée via le booléen `has_delta_g_reaction` (voir §3.2). Les énumérations sont décrites dans la section 4.

---

## 2. Diagramme des relations

Le diagramme suivant (Mermaid) montre les dépendances principales entre les objets.

```mermaid
subgraph Config [Configuration de simulation autonome]
  SimulationConfig -->|registre| Substance
  SimulationConfig -->|réactions| MetabolicReaction
  SimulationConfig -->|géométrie| AquaticEnvironment
end

subgraph Runtime [Mémoire vive par cycle]
  Organism --> MetabolicReaction [*] (références lisibles)
  Organism --> Cell (celle de la position de début de cycle)
  Cell --> Substance (quantités UQS)
end

subgraph State [État de simulation sauvegardé]
  SimulationState --> Organism [*]
  SimulationState --> AquaticEnvironment
  SimulationState --> SimulationConfig

end

style Config fill:#e8f5e9,stroke:#388e3c
style Runtime fill:#fff3e0,stroke:#fb8c00
style State fill:#f3e5f5,stroke:#8e24aa
```

**Liaisons importantes** :

- `SimulationConfig` référence le registre `substances`, toutes les `MetabolicReaction` et la géométrie de l'`AquaticEnvironment` ; ces éléments sont immuables après validation.
- Chaque `Organism` possède une liste de `reaction_id` qu'il peut exécuter. Ces références sont **stockées** dans la sauvegarde (`organisms[].reactions`) et doivent exister dans `config.reactions` ; une référence inconnue est refusée (§8.2).
- L'`AquaticEnvironment` (grille, world bounds) est partagé par tous les organismes.
- `SimulationState` capture une photographie complète (organismes, environnement) pour reprise.

---

## 3. Structures GDScript proposées

Toutes les classes ci‑dessous utilisent le typage statique de GDScript 4.x. `class_name` est précisé là où cela apporte une aide à la compilation.

**Contrainte Godot 4.8 (Implémentation 03)** : les collections typées imbriquées ne sont pas acceptées (`Dictionary[int, Dictionary[int, float]]` provoque une erreur de parse « Nested typed collections are not supported »). Les dictionnaires imbriqués sont donc déclarés `Dictionary[int, Dictionary]`. Le dictionnaire interne est vérifié à l'exécution : clé `int` ≥ 1 pour une substance, valeur `float` finie et ≥ 0 pour une quantité ou un taux. Les contrats de valeurs de ce document ne changent pas.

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
# - ABSENT : aucune valeur ΔG (valeur par défaut ; obligatoire si has_delta_g_reaction == false).
# - STANDARD_BIOCHEMICAL : ΔG°' (référence standard).
# - CONDITIONAL : ΔG dans des conditions précises.
# Contrat (décision de conception, Implémentation 02) :
#   has_delta_g_reaction == false -> delta_g_type == ABSENT et delta_g_conditions absentes ;
#   has_delta_g_reaction == true  -> delta_g_type == STANDARD_BIOCHEMICAL ou CONDITIONAL.
enum DeltaGType { ABSENT, STANDARD_BIOCHEMICAL, CONDITIONAL }
var delta_g_type: DeltaGType = DeltaGType.ABSENT

# Conditions descriptives (obligatoires si delta_g_type == CONDITIONAL).
var delta_g_conditions: String = ""

# Energie abstraite attribuée par unité de réaction (UE/UR).
# Doit être ≥ 0 ; négatif invalide → rejet config.
var energie_attribuee_par_UR: float

# Fraction d'énergie effectivement capturée par l'organisme ([0,1]).
var fraction_recuperee: float

# Conditions de fonctionnement (M1 : liste vide obligatoire).
var conditions: Array[String] = []

# Limite de réaction par cycle (UR/cycle), fini, ≥ 0 (décision de conception, Implémentation 02) :
# - 0 : la réaction ne peut pas progresser pendant le cycle (xi_max = 0, 03 §2.D) ;
# - > 0 : réaction potentiellement réalisable, plafonnée par les réactifs disponibles ;
# - < 0 ou non fini : configuration invalide. Aucun débit illimité en M1.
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
var position: Vec3d

# Direction actuelle du mouvement (unitaire).
var direction: Vec3d

# Cycles restants avant renouvellement de direction.
var direction_cycles_remaining: int

# Réserves énergétiques courantes (UE).
var reserves: float

# Pas de champ `reserves_max` (D5) : la seule source normative est `SimulationConfig.reserves_max`,
# passée en paramètre au calcul du bilan (03 §2.G, `compute_balance`).

# IDs des réactions que l'organisme peut exécuter.
# Ces références sont résolues via SimulationConfig.
var reactions: Array[int] = []
```

Statut Vec3d : **implémentée** (Implémentation Vec3d/Organism, `src/core/vec3d.gd`, float64, 2027-01-01). Les opérations produit scalaire, norme, distance, normalisation, clamp et finitude retournent un `OpResult` ; aucune tolérance ni valeur de remplacement. La norme suit le contrat A : `NUMERIC_OVERFLOW` si et seulement si `‖v‖ > F` (décision mathématique exacte, chemin rapide flottant avec repli exact entier) ; valeur finie, `≥ max|composante|`, non garantie correctement arrondie. `AquaticEnvironment` et `EnvironmentGrid` ne sont pas encore migrés vers `Vec3d`.

Statut Organism : **implémentée** (`src/data/organism.gd`, 2027-01-01). Le constructeur exige toutes les valeurs (aucun défaut biologique) et copie position, direction et réactions. Aucune validation de position ou de direction n'y est effectuée : elle relève des composants de création (ε_dir reste ouvert).

### 3.4 `class_name Cell`

```gdscript
class_name Cell

# Identifiant de la cellule : égal à son indice dans AquaticEnvironment.cells (décision D, 02 §5.5).
# Constructeur : _init(p_cell_id: int = 0).
var cell_id: int = 0

# Dictionnaire {substance_id: quantité_disponible} (UQS).
# Les clés sont les substance_id déclarés dans le registre.
var substances: Dictionary[int, float] = {}
```

Statut Cell : **implémentée** (Implémentation 03, `src/data/cell.gd`).

### 3.5 `class_name AquaticEnvironment`

```gdscript
class_name AquaticEnvironment

var world_min: Vec3d
var world_max: Vec3d
var grid_origin: Vec3d
var cell_size: float
var grid_dims: Vector3i
var cells: Array[Cell] = []
```

Statut AquaticEnvironment : **implémentée** (Implémentation 03, `src/data/aquatic_environment.gd`). Le nom `AquaticEnvironment` remplace `Environment` : `Environment` est une classe native de Godot 4, et une déclaration `class_name Environment` la masquerait. Ce renommage est à valider (suivi M1, point 12). Règle de configuration M1 : `grid_origin` doit être **exactement** égal à `world_min`, composante par composante (convention 05 V2.6.0, correction B ; aucune tolérance).

### 3.6 `class_name SimulationConfig`

```gdscript
class_name SimulationConfig

var dt: float = 1.0 / 30.0                 # Δt en secondes (>0, fini)
var movement_speed: float                  # m/s (≥0)
var movement_cost: float                   # UE/m (≥0)
var direction_persistence_cycles: int      # cycles (≥1)
var maintenance_cost_per_second: float     # UE/s (≥0)
var reserves_initiales: float              # UE (>0, ≤ reserves_max)
var reserves_max: float                    # UE (>0, fini) ; source normative unique de la capacité de stockage (D5)
var seed: int                              # graine de simulation
var substances: Array[Substance]           # registre des substances (identifiants uniques) ; restauré depuis config.substances (§8)
var grid: AquaticEnvironment                      # géométrie (world_min, world_max, grid_origin, cell_size, grid_dims) ; AquaticEnvironment.cells reste vide dans la configuration
var reactions: Array[MetabolicReaction]    # configuration métabolique (remplace l'ancien nom reaction_configs)
var initial_stocks: Dictionary[int, Dictionary]  # cell_id → substance_id → UQS (stock initial ; jamais utilisé pour l'allocation)
var renewal_rates: Dictionary[int, Dictionary]   # cell_id → substance_id → UQS/cycle (apport externe, §5.5)
```

Statut SimulationConfig : **non implémentée** (composant ultérieur ; seule la géométrie `AquaticEnvironment` existe).

### 3.7 `class_name SimulationState`

```gdscript
class_name SimulationState

var absolute_cycle: int
var organisms: Array[Organism]
var environment: AquaticEnvironment               # en sauvegarde : seules les cellules sont persistées ; la géométrie est celle de config.grid (invariant §8)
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
# Champ informatif : l'allocateur recalcule d à partir de xi_max et coefficient et n'utilise jamais ce champ (décision M-B.1).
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
var consumed_by_cell: Dictionary[int, Dictionary]

# cell_id → substance_id → quantité neutralisée lue pour ce cycle (UQS), uniquement pour les substances demandées.
# Information de traçabilité : elle n'est jamais consommée, jamais cumulée entre cycles, jamais stockée dans l'état.
var neutralized_by_cell: Dictionary[int, Dictionary]
```

Unités distinctes : avancements en UR (`xi_*`), quantités de substance en UQS (`required_quantity`, `consumed_by_cell`), coefficients en UQS/UR (`coefficient`).

### 3.9 Résultats d'opération et lecture de stock

Convention de retour commune à toutes les opérations susceptibles d'échouer (détaillée dans `03-interfaces-composants.md`, §1.1). GDScript 4.x n'offre pas de type `Result` générique : `OpResult` est une structure minimale.

```gdscript
class_name OpResult

enum OpStatus { OK, OK_EMPTY, ERROR }   # OK : succès avec valeur ; OK_EMPTY : succès prévu sans résultat ; ERROR
enum ErrorCategory { INVALID_VALUE, MISSING_FIELD, INVALID_TYPE, UNKNOWN_SUBSTANCE, INVALID_CELL, INVALID_REQUEST, NUMERIC_OVERFLOW, INVARIANT_VIOLATION, RNG_INVALID, FORMAT_UNKNOWN, FORMAT_INCOMPATIBLE, INVALID_CONFIG }

var status: OpStatus
# Résultat typé par l'opération ; lisible uniquement si status == OK. Seul usage de Variant, confiné à cette enveloppe.
var value: Variant
var error_category: ErrorCategory        # renseigné si status == ERROR
var error_context: String                # identifiant, champ, cellule ou cycle concerné
```

```gdscript
class_name StockReading

# Lecture pure d'un stock comptable par la politique de tolérance centralisée (01 §9.3).
var stock_real: float    # UQS : quantité comptable reçue (finie, ≥ 0)
var exploitable: float   # UQS : quantité utilisée par le calcul d'avancement et par l'allocateur
var neutralized: float   # UQS : stock_real − exploitable ; ∈ {0, stock_real} selon la politique (01 T-07, T-14)

# Invariants : stock_real = exploitable + neutralized ; 0 ≤ exploitable ≤ stock_real ; neutralized ≥ 0.
```

### 3.10 Résultat du bilan énergétique (contrat D10, proposition documentaire)

Traduction documentaire de la décision D10 (option B) : `EnergySystem` effectue un calcul pur et ne modifie aucun `Organism`. Le calcul retourne un `OpResult` dont `value` est un `EnergyBalanceResult`. Ce nom est une proposition de traduction documentaire, non un nom de code existant. Le `OpResult` porte déjà le statut et la catégorie d'erreur, donc `EnergyBalanceResult` ne contient que les valeurs du bilan et ne duplique pas `OpResult`.

```gdscript
class_name EnergyBalanceResult

# Réserves finales après le bilan unique et le bornage à [0, reserves_max] (UE, float64).
var reserves_finales: float

# État vivant final : false si reserves_finales <= 0 (règle de mortalité 01 §8.2, T-03 ; comparaison exacte, D1).
var alive: bool
```

- Le surplus au-delà de `reserves_max` n'est pas exposé (non justifié par D10 à ce stade).
- `compute_balance` ne reçoit pas `Organism` : il reçoit `reserves_debut`, `gain`, `depense` et `reserves_max` (03 §2.G).
- Le composant appelant applique le résultat à l'organisme de façon atomique (D4, 03 §4).
- Erreurs et classification : voir 03 §2.G et D9 (`INVALID_VALUE`, `INVALID_CONFIG`, `NUMERIC_OVERFLOW`).
- Statut : **documenté, non implémenté**.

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
| `delta_g_type` | `DeltaGType enum` | — | Défaut `ABSENT`. `ABSENT` si `has_delta_g_reaction == false` ; `STANDARD_BIOCHEMICAL` ou `CONDITIONAL` obligatoire si `has_delta_g_reaction == true`. |
| `delta_g_conditions` | `String = ""` | — | Obligatoire si `delta_g_type == CONDITIONAL` (chaîne vide = absent). |
| `energie_attribuee_par_UR` | `float` | UE/UR | ≥ 0 ; négatif invalide. |
| `fraction_recuperee` | `float` | [0,1] | Sans dimension. |
| `limite_debit` | `float` | UR/cycle | Fini, ≥ 0. `0` : la réaction ne peut pas progresser (xi_max = 0). Aucun débit illimité. |
| `alive` | `bool` | — | Immuable après décès. |
| `cycles_lived` | `int` | cycles | Incrémenté chaque cycle pour organismes vivants au début. |
| `position` | `Vec3d` (float64) | m | Doit rester finie ; clamp aux bornes monde (§10.3). |
| `direction` | `Vec3d` (float64) | unitaire | Norme ≈ 1 tolérée (ε_dir). |
| `direction_cycles_remaining` | `int` | cycles | Décrémenté chaque cycle. |
| `reserves` | `float` | UE | Borné dans [0, reserves_max] via clamp unique (§6.5). |
| `dt` | `float` | s | >0, finie ; `1.0 / 30.0` s par défaut (expression conforme à §6.1). |
| `movement_speed` | `float` | m/s | ≥ 0. |
| `movement_cost` | `float` | UE/m | ≥ 0. |
| `direction_persistence_cycles` | `int` | cycles | ≥ 1. |
| `maintenance_cost_per_second` | `float` | UE/s | ≥ 0. |
| `reserves_initiales` | `float` | UE | >0, ≤ reserves_max. |
| `seed` | `int` | — | Graine globale, dérivée aux sous-systèmes. |
| `grid_origin`, `world_min`, `world_max` | `Vec3d` (float64) | m | Finis, non NaN/∞. `grid_origin` == `world_min` (égalité stricte, arbitrage A3). |
| `cell_size` | `float` | m | >0, finie. |
| `grid_dims` | `Vector3i` | cellules | ≥1 par axe. Entiers : représentation JSON habituelle. |
| *Tout `float`* | *float64 (IEEE 754 binary64)* | — | *Encodage de persistance autoritaire : hexadécimal (§8.3).* |
| `initial_stocks` | `Dictionary[int, Dictionary]` | UQS | Stock initial par cellule et substance ; clé absente = 0 UQS. |
| `renewal_rates` | `Dictionary[int, Dictionary]` | UQS/cycle | Apport externe appliqué une fois par cycle ; clé absente = pas de renouvellement. |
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
| `SimulationConfig` | Tous les champs initiaux (`dt`, `movement_speed`, `movement_cost`, `direction_persistence_cycles`, `maintenance_cost_per_second`, `reserves_initiales`, `reserves_max`, `seed`, `substances`, `grid`, `reactions`, `initial_stocks`, `renewal_rates`) |
| `AquaticEnvironment` | `world_min`, `world_max`, `grid_origin`, `cell_size`, `grid_dims`, structure des `cells` (après initialisation) |

**Responsabilité** : La validation complète de ces structures s'effectue une fois au démarrage (phase d'initialisation) via un validateur de configuration (non inclus dans le périmètre M1 mais attendu). Toute modification post‑validation doit lever une erreur ; aucune correction silencieuse n'est effectuée.

### 5.2 Données évolutives pendant la simulation

| Structure | Champs évolutifs | Qui peut les modifier |
|-----------|------------------|-----------------------|
| `Organism` | `position`, `direction`, `direction_cycles_remaining`, `reserves`, `alive` (devient `false` au décès), `cycles_lived` (incrémenté) | Moteur de simulation, à chaque cycle. |
| `Cell` | `substances` (quantités comptables UQS) | `EnvironmentGrid` **seul** écrit : `commit_reactions` puis `apply_renewal`, une mise à jour par cellule et par cycle (03, §2.C). Absence de clé = 0 UQS. `substance_id` doit exister dans le registre. Valeurs finies et ≥ 0. Les autres composants lisent uniquement. |
| `SimulationState` | `absolute_cycle` | Lors sauvegarde/restoration. |

### 5.3 Protection des invariants

- **Aucune correction silencieuse** : une valeur invalide (NaN, ∞, négative là où ≥0 requis) doit provoquer une erreur catégorisée (`OpResult` en `ERROR`), propagée et entraînant l'abandon du cycle (§6.3), jamais un clamp automatique.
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
- **`cell_id`** : entier dans [0, N−1], avec N = grid_dims.x · grid_dims.y · grid_dims.z. Convention validée (décision humaine D), seule convention admise : `cell_id = x + grid_dims.x · (y + grid_dims.y · z)`, où (x, y, z) est l'indice de cellule défini en 01 §9.1 (`cell_index`). `AquaticEnvironment.cells[cell_id]` désigne la cellule correspondante.
- **Quantité neutralisée** : `StockReading.neutralized` est un état observable du stock à un instant donné. Il est recalculé à chaque cycle à partir du stock courant ; il n'est jamais additionné entre cycles et n'est jamais une consommation ni une perte de matière (01 §9.3, T-14). Le stock comptable reste la seule quantité persistée.
- **Aucun état RNG** : aucune de ces structures ne contient de `rng_state` (stratégie Option 2, §12).

---

### 5.6 Contrat float64 (D1, D4)

- Toute grandeur `float` est un float64 (IEEE 754 binary64).
- Positions, directions, `world_min`, `world_max` et `grid_origin` sont représentées par une structure dédiée `Vec3d` (composantes `x`, `y`, `z` de type `float`). « `Vec3d` » est un nom de travail. Les entiers (`grid_dims`) restent en `Vector3i`.
- La couverture géométrique est comparée strictement sur les valeurs float64 représentées, sans tolérance géométrique implicite (D4). Les tolérances numériques de §5.5 ne s'appliquent pas à la géométrie.
- Les `Vector3` de Godot (float32) ne sont utilisés qu'aux frontières explicites (rendu, API natives). Ils ne sont jamais une source de vérité.
- Détails et statut : 01 §9.0.

## 6. Validation des données

### 6.1 Étapes de validation à l'initialisation

**Règle normative des entrées décimales (validée, non implémentée ; seule définition normative, 01 §9.0 et 03 §2.J y renvoient)** : (1) **entrée décimale directe** : maximum **15 chiffres significatifs** ; au-delà, saisie rejetée explicitement (`INVALID_VALUE`) ou saisie en hexadécimal (§8.3). (2) **Expression arithmétique composée de littéraux conformes** : autorisée ; exemple `const SIMULATION_DT: float = 1.0 / 30.0`, chaque littéral respectant la règle. (3) **Résultat d'un calcul float64** : autorisé, même si sa représentation décimale dépasse 15 chiffres. (4) **Restauration exacte depuis une sauvegarde** : encodage hexadécimal IEEE 754 obligatoire (§8.3). **Comptage** : les zéros de tête et les zéros de fin de mantisse ne sont pas comptés ; l'exposant n'est pas compté. Cette règle s'applique à la configuration, aux littéraux numériques du code source et aux tests.


1. **Registre des substances** : chaque `substance_id` référencé dans les réactions doit exister dans le registre global. ID dupliqués → rejet. Chaque `substance_id` de `initial_stocks` et de `renewal_rates` doit aussi exister dans le registre global : un identifiant inconnu entraîne le **rejet** de la configuration (il n'est jamais traité comme 0). Chaque `cell_id` de ces dictionnaires doit être un entier dans [0, N−1] (§5.5).
2. **Chaque réaction** :
   - Au moins un réactif **et** au moins un produit. Rejet si absent.
   - Coefficients strictement positifs (`> 0`). Rejet sinon.
   - Aucun doublon intra‑liste de `substance_id` dans réactifs ni dans produits. Rejet sinon.
   - Chevauchement réactif/produit autorisé, mais solde net calculé (`coefficient_produit − coefficient_réactif`). Si tous les soldes nets sont nuls **et** `energie_attribuee_par_UR > 0` → rejet (énergie attribuée sans transformation nette).
   - `delta_g_reaction` :
     - Absent → `delta_g_type` et `delta_g_conditions` doivent être absents.
     - Présent → `delta_g_type` **obligatoire**.
     - `delta_g_type == CONDITIONAL` → `delta_g_conditions` **obligatoire et non vide**.
     - `delta_g_type == STANDARD_BIOCHEMICAL` → `delta_g_conditions` doit être absent (champ renseigné alors rejet).
   - `energie_attribuee_par_UR ≥ 0`. Valeur négative → rejet `INVALID_CONFIG` (D7). Valeur non finie → `INVALID_VALUE` (rejet de saisie).
   - `fraction_recuperee ∈ [0, 1]`. Hors intervalle → rejet `INVALID_CONFIG` (D7).
   - `limite_debit ≥ 0`. Négatif → rejet `INVALID_CONFIG` (D7) ; non fini → `INVALID_VALUE`.
   - `conditions` liste doit être vide en M1. Non vide → rejet.
3. **AquaticEnvironment** : contraintes géométriques (§9.1) et numériques (finies, `world_min < world_max`, `grid_origin = world_min` exactement (convention M1), couverture vérifiée). Tout débordement intermédiaire (`NaN`, `±∞`) → rejet avant simulation.
4. **SimulationConfig** : vérification de cohérence (ex. `reserves_initiales ≤ reserves_max`, `dt > 0`, etc.) ; `initial_stocks` et `renewal_rates` : quantités/taux finies et ≥ 0 ; `initial_stocks` : quantité absente = 0 UQS ; `renewal_rates` : taux en UQS/cycle, 0 = absence de renouvellement.
5. **AquaticEnvironment** (données des cellules) : chaque `Cell.substances` : `substance_id` doit exister dans le registre global ; quantité (si présente) finie et ≥ 0 ; absence de clé = 0 UQS.

### 6.2 Validation pendant l'exécution (invariants)

À chaque cycle, après les phases d'allocation et de mise à jour :

- Aucune `reserve` ne sort de `[0, reserves_max]` (clamp unique). Si le solde net hors clamp est hors bornes, le clamp est appliqué ; la valeur dépassant `reserves_max` est dissipée (identifiée comme simplification).
- Aucune quantité UQS dans une cellule n'est négative ni NaN/∞. Le cas échéant, erreur `INVARIANT_VIOLATION` propagée (cycle abandonné, §6.3) ; pas de correction silencieuse.
- La direction d'un organisme conserve sa norme dans la tolérance `ε_dir` après normalisation, ou signale erreur si tentative de normalisation d'un vecteur nul.
- Aucun état RNG persistant n'est conservé ; la reproductibilité repose sur la graine et les identifiants d'événements (cf. §12).

### 6.3 Gestion des erreurs

- **Décision humaine B** : toute erreur d'une phase du cycle invalide le cycle complet. Un `OpResult` en `ERROR` (catégorie et contexte renseignés) est propagé jusqu'au `SimulationEngine` ; aucun état partiellement calculé n'est publié ; l'état précédent reste intact ; **aucune poursuite en mode dégradé**.
- Les violations de configuration sont rejetées avant la simulation. Les violations d'exécution (`INVARIANT_VIOLATION`, `NUMERIC_OVERFLOW`) abandonnent le cycle.
- Aucune modification de la donnée incriminée n'est effectuée (ni clamp, ni valeur de substitution).

---

## 7. Stratégie de persistance recommandée

### 7.1 Évaluation des options

| Option | Facilité implémentation | Compatibilité Godot 4.x | Lisibilité/débogage | Performances (peu d'organismes) | Volume données | Versionnement | Sauvegarde/Restauration RNG | Reprise exacte simulation | Migrations futures | Dépendances externes |
|--------|------------------------|-------------------------|----------------------|-----------------------------------|----------------|---------------|----------------------------|--------------------------|--------------------|----------------------|
| **Sérialisation native Godot `Resource`** | Élevée (types Godot, auto‑save) | Non vérifiée pour les float64 (aucune mesure) | Élevée (format texte lisible via `ResourceSaver`) | Bonne | Faible à modéré (ressources files) | Possible via `class_name` + numéro de version | État RNG stocké dans ressource fille | Oui, si état RNG inclus | Facile (ajout de champs) | Aucun |
| **Sauvegarde JSON structurée** | Moyenne (besoin d’écrire/lecture manuelle) | Non exacte pour les float64 en nombres JSON (mesure : écarts de round-trip sous Godot 4.8) ; exacte pour les float64 encodés en hexadécimal (§8.3) | Moyenne (texte, mais schema explicite) | Très bonne (textuel, léger) | Modéré (texte) | Possible via `save_format_version` | Reproductibilité par graine + identifiants d’événements | Oui, si identifiants d’événements inclus | Possible (ajout de nouveaux champs) | Aucun |
| **Sauvegarde binaire dédié** | Faible (code personnalisé) | Bonne (format propriétaire) | Faible (non lisible sans outils) | Excellente (compact) | Faible (binaire) | Personnalisé (magic number + version) | Doit être reproduit manuellement | Possible mais complexe | Difficile (schéma changeant) | Aucun |
| **Base SQLite / DB externe** | Faible à moyenne (bibliothèque tierce) | Nécessite plugin ou gestion manuelle | Faible (requêtes SQL) | Juste (surhead DB) | Élevé (overhead) | Via migrations SQL | RNG difficile à mapper | Reprise complexe (queries) | Possible mais **surdimensionné** M1 | Oui (bibliotheque SQLite) |

*Correction de cette évaluation* : la ligne « Parfaite (JSON de Godot) » de l'évaluation initiale était fausse pour les float64. Une mesure sous Godot 4.8 montre des écarts de round-trip pour les float64 écrits en nombres JSON. Le format retenu encode donc les float64 autoritaires en hexadécimal (§8.3) ; le choix de JSON comme format de sauvegarde reste inchangé.

**Conclusion** : Pour M1, la **sauvegarde JSON structurée** offre le meilleur équilibre (révisé par la décision humaine A, §7.2 : sauvegarde autonome ; les `Resource` Godot ne servent qu'à éditer les scénarios) : lisibilité, pas de dépendance externe, versionnage natif via `save_format_version`, et reproductibilité assurée par la graine et les identifiants d'événements (stratégie RNG Option 2, sans état RNG persistant). Une base de données n'est justifiée que pour des scénarios d'exploitation grand public hors portée M1.

### 7.2 Persistance : comparaison et décision (décision humaine A)

**Question tranchée** : une sauvegarde doit-elle permettre de restaurer la simulation sans retrouver les ressources externes d'origine ?

| Critère | Option 1 — Sauvegarde autonome | Option 2 — Sauvegarde référentielle |
|---|---|---|
| Contenu | État dynamique + snapshot de la configuration : registre, réactions, géométrie, `dt`, paramètres, `seed`, `initial_stocks`, `renewal_rates` | État dynamique + identifiant et empreinte de la configuration |
| Ressources externes requises pour restaurer | Aucune | La configuration exacte, retrouvée puis vérifiée par empreinte |
| Intégrité | Revalidation de chaque valeur et de chaque référence (§8.2) | Empreinte + revalidation |
| Dérive de configuration | Impossible : la sauvegarde porte sa propre configuration | Détectée seulement si l'empreinte est vérifiée et si la configuration d'origine existe encore |
| Taille | Quelques Ko en M1 (peu de substances, réactions, cellules) | Minime |
| Portabilité | Totale (un seul fichier) | Dépend d'un dépôt de configurations |
| Infrastructure | Aucune | Gestion de configurations versionnées, non nécessaire en M1 |

**Recommandation : Option 1.** Elle supprime toute dépendance externe, supprime la classe d'erreur « configuration divergente », et rend la restauration vérifiable sans infrastructure supplémentaire. Son coût (duplication de quelques Ko) est négligeable en M1. Les `Resource` Godot restent l'outil d'édition des scénarios, pas la source de vérité d'une restauration.

**Statut** : **décision humaine A — Option 1 validée** : sauvegarde JSON autonome. Elle remplace le principe précédent (configuration en ressources, état en JSON) pour la restauration ; l'édition des scénarios en `Resource` reste possible, mais aucune ressource externe n'est requise pour restaurer.

## 8. Format de sauvegarde proposé (JSON v1)

Statut : format retenu par la décision humaine A (§7.2). Une sauvegarde est **autonome** : elle contient la configuration complète nécessaire à sa restauration (registre `substances`, `reactions`, géométrie, paramètres, `seed`, `initial_stocks`, `renewal_rates`) ainsi que l'état dynamique. Aucun état RNG n'y figure. Aucune ressource externe n'est requise. Les `float` autoritaires sont encodés en hexadécimal float64 (§8.3).

```json
{
  "save_format_version": 1,
  "engine_version": "AIMERGENT-M1",
  "absolute_cycle": 42,
  "config": {
    "seed": 12345,
    "dt": "3fa1111111111111",
    "movement_speed": "3ff0000000000000",
    "movement_cost": "3ff0000000000000",
    "direction_persistence_cycles": 30,
    "maintenance_cost_per_second": "3fb999999999999a",
    "reserves_initiales": "406f400000000000",
    "reserves_max": "407f400000000000",
    "grid": {
      "world_min": {"x": "c014000000000000", "y": "0000000000000000", "z": "c014000000000000"},
      "world_max": {"x": "4014000000000000", "y": "4024000000000000", "z": "4014000000000000"},
      "grid_origin": {"x": "c014000000000000", "y": "0000000000000000", "z": "c014000000000000"},
      "cell_size": "4024000000000000",
      "grid_dims": {"x": 1, "y": 1, "z": 1}
    },
    "substances": [{"id": 201, "name": "glucose", "formula": "", "unit": "UQS"}, {"id": 301, "name": "lactate", "formula": "", "unit": "UQS"}],
    "reactions": [
      {"reaction_id": 101, "reactants": [[201, "3ff0000000000000"]], "products": [[301, "4000000000000000"]],
       "energie_attribuee_par_UR": "3ff0000000000000", "fraction_recuperee": "3fe0000000000000", "limite_debit": "4024000000000000",
       "has_delta_g_reaction": false, "conditions": []}
    ],
    "initial_stocks": {"0": {"201": "402e000000000000"}},
    "renewal_rates": {"0": {"201": "3fe0000000000000"}}
  },
  "organisms": [
    {
      "id": 1,
      "alive": true,
      "cycles_lived": 15,
      "position": {"x": "3ff3be76c8b43958", "y": "0000000000000000", "z": "c00d6c8b43958106"},
      "direction": {"x": "0000000000000000", "y": "3ff0000000000000", "z": "0000000000000000"},
      "direction_cycles_remaining": 5,
      "reserves": "407561999999999a",
      "reactions": [101]
    }
  ],
  "environment": {
    "cells": [
      {"substances": {"201": "402e000000000000"}}
    ]
  }
}
```

**Sémantique :**
- `cell_id` d'une cellule = son indice dans `environment.cells` (§5.5). Le nombre de cellules doit être N = `grid_dims.x · grid_dims.y · grid_dims.z`.
- Une **clé absente** d'un dictionnaire de substances vaut 0 UQS (stock) ou « pas de renouvellement ». Une clé **présente** doit référencer un `substance_id` déclaré dans `config.substances`.
- Les clés JSON sont des chaînes : elles sont converties en entiers ; une clé non entière est refusée.
- `config.substances` est le registre de la sauvegarde ; `config.reactions` est la configuration métabolique, validée à la restauration.
- `environment` ne contient que `cells` : la géométrie est celle de `config.grid` (invariant : `AquaticEnvironment` en mémoire = `config.grid` + `cells`).
- `Vec3d` est sérialisé en objet `{"x", "y", "z"}` dont chaque composante est une chaîne hexadécimale float64 (§8.3). `Vector3i` (`grid_dims`) est sérialisé en objet `{"x", "y", "z"}` d'entiers JSON. Les entiers, booléens et chaînes gardent leur représentation JSON habituelle.
- `delta_g_reaction`, `delta_g_type` et `delta_g_conditions` sont absents si `has_delta_g_reaction` vaut `false` et obligatoires sinon ; ils ne sont jamais injectés par défaut.
- Chaque substance contient `formula` (chaîne vide si la donnée n'a pas de formule) et `unit` (obligatoire, valeur `"UQS"`).
- Chaque identifiant de `organisms[].reactions` doit exister dans `config.reactions`.
- `environment.cells[i].substances` est l'état courant (stock comptable). `config.initial_stocks` est l'état initial du scénario et n'est jamais utilisé pour un cycle.

### 8.3 Encodage float64 canonique (arbitrages A1 et A2)

- **Périmètre (A1)** : toute valeur `float` autoritaire de l'état et de la configuration est encodée en hexadécimal float64. Sont concernés : la géométrie (`world_min`, `world_max`, `grid_origin`, `cell_size`), les positions et directions, les réserves, les stocks, les taux de renouvellement, les paramètres de configuration (`dt`, vitesses, coûts, seuils, coefficients, `energie_attribuee_par_UR`, `fraction_recuperee`, `limite_debit`, `maintenance_cost_per_second`, `reserves_initiales`, `reserves_max`), et tout autre `float` intervenant dans l'état ou le calcul.
- **Hors périmètre** : entiers (identifiants, compteurs, `seed`, `grid_dims`, `save_format_version`, `absolute_cycle`), booléens et chaînes (noms, formules, unités). Ils conservent leur représentation JSON habituelle.
- **Format canonique (A2)** : chaque float64 est une chaîne de exactement 16 caractères hexadécimaux minuscules (`0`-`9`, `a`-`f`), représentant directement son motif de bits IEEE 754 binary64. Le chiffre le plus significatif est écrit en premier. La convention ne dépend pas de l'endianness de la machine. Exemple : `1.0` s'écrit `"3ff0000000000000"`.
- **Zéros** : `+0.0` s'écrit `"0000000000000000"` ; `-0.0` s'écrit `"8000000000000000"`. Le signe de zéro est préservé.
- **Valeurs non finies** : NaN et ±∞ ne sont jamais encodés. Un encodage dont les trois premiers caractères valent `7ff` ou `fff` (signe compris, exposant à 1 sur ses 11 bits) représente NaN ou ±∞ ; il est refusé à la lecture.
- **Décodage** : le décodage restaure exactement le motif de bits. Une chaîne de longueur différente de 16, contenant un caractère hors de `0-9a-f` (y compris une majuscule), ou un champ qui n'est pas une chaîne, est refusé.
- **Représentation décimale** : la version 1 n'écrit aucun champ décimal. Une représentation décimale lisible pourra être ajoutée ultérieurement ; elle sera purement informative et jamais relue comme valeur autoritaire.
- **Saisie manuelle** : la règle de saisie est définie en §6.1 (référence normative). Exemple de restauration : le pas de temps `dt` est sauvegardé `"3fa1111111111111"`.
- **Point ouvert** : les entiers supérieurs à 2^53, comme `seed`, ne sont pas garantis exacts par le lecteur JSON de Godot. Ce point reste à vérifier avant d'imposer une borne sur les entiers.

### 8.1 Catégories de refus

Toute restauration ou sauvegarde non conforme est **refusée** : `OpResult` en `ERROR`, catégorie et contexte renseignés, aucun état exposé, fichier source non modifié.

| Cas | Catégorie | Comportement |
|---|---|---|
| `save_format_version` absent ou différent de 1 | `FORMAT_UNKNOWN` | Refus |
| `engine_version` différent de `AIMERGENT-M1` | `FORMAT_INCOMPATIBLE` | Refus |
| Champ obligatoire absent | `MISSING_FIELD` | Refus. **Aucune valeur par défaut n'est injectée.** |
| Type incorrect (ex. texte à la place d'un nombre) | `INVALID_TYPE` | Refus |
| Quantité ou taux négatif, NaN, ±∞ | `INVALID_VALUE` | Refus, aucune correction |
| Encodage float64 mal formé : longueur différente de 16, caractère hors de `0-9a-f`, majuscules (§8.3) | `INVALID_VALUE` | Refus |
| Champ float64 écrit comme nombre JSON, ou encodage qui n'est pas une chaîne (§8.3) | `INVALID_TYPE` | Refus |
| Encodage représentant NaN ou ±∞ (§8.3) | `INVALID_VALUE` | Refus |
| Position non finie ou hors volume | `INVALID_VALUE` | Refus |
| `substance_id` présent mais inconnu du registre sauvegardé | `UNKNOWN_SUBSTANCE` | Refus, identifiant signalé |
| `cell_id` hors de [0, N−1], ou nombre de cellules ≠ N | `INVALID_CELL` | Refus |
| Référence de réaction (`organisms[].reactions`) absente de `config.reactions` | `INVALID_CONFIG` | Refus, identifiant signalé (catégorie existante retenue ; 03 §10, point 11) |
| Champ ΔG conditionnel incohérent avec `has_delta_g_reaction` | `INVALID_CONFIG` | Refus |
| Identifiant d'organisme dupliqué | `INVARIANT_VIOLATION` | Refus |
| Réaction invalide (règles de 01 §5.1, T-17) | `INVALID_CONFIG` | Refus |
| Stock final négatif ou non fini, bilan incohérent | `INVARIANT_VIOLATION` | Refus |

**Restauration forcée : supprimée pour M1.** Aucune option ne contourne finitude, non-négativité, validité des identifiants, cohérence structurelle ou validation des réactions. Un futur outil de diagnostic devrait être distinct, explicite, journalisé, et ne jamais modifier la sauvegarde d'origine. Il ne garantirait en aucun cas un fonctionnement correct.

**Sauvegarde future** (`save_format_version` > 1) : refus `FORMAT_UNKNOWN`. Aucune migration automatique n'est prévue en M1.

### 8.2 Règles de restauration (ordre de contrôle)

1. En-tête : `save_format_version == 1` et `engine_version == "AIMERGENT-M1"`.
2. Présence et types de tous les champs obligatoires. Aucune valeur par défaut n'est ajoutée.
3. Registre : identifiants uniques.
4. Réactions : validation complète (01 §5.1, T-17) ; chaque référence `substance_id` est dans `config.substances` ; chaque `organisms[].reactions` est dans `config.reactions`.
5. Géométrie : validée selon 01 §9.1 ; `environment.cells` a exactement N entrées.
6. Dictionnaires `initial_stocks`, `renewal_rates`, `cells[i].substances` : `cell_id` dans [0, N−1] ; `substance_id` dans le registre ; valeurs finies et ≥ 0.
7. Organismes : identifiants uniques ; positions finies et dans le volume ; réserves dans [0, reserves_max] avec `reserves_max = config.reserves_max` (D5, source unique : aucun champ `reserves_max` n'est stocké dans l'organisme) ; direction unitaire.
8. Invariants d'état : chaque stock fini et ≥ 0 (`verify_invariants`).
9. Si toutes les étapes réussissent, l'état est construit. Sinon : refus.

**Décodage float64 (§8.3)** : appliqué à chaque champ float64 avant les contrôles qui utilisent sa valeur (étapes 4 à 8). Un encodage invalide est refusé avec la catégorie de §8.1 ; aucune valeur par défaut n'est injectée.

**Sauvegarde (`to_json`)** : les contrôles 3 à 8 sont appliqués à l'état avant écriture. Un état invalide n'est jamais sérialisé.

**Précision des flottants** : le sérialiseur doit conserver la précision nécessaire à la restauration (05 §9). Cette propriété doit être vérifiée par test, non supposée.

## 9. Décisions résolues (suite)

| Décision | État | Impact sur le modèle de données |
|----------|------|---------------------------------|
| **Stratégie RNG** (Option 1 : générateurs avec état courants / Option 2 : génération déterministe par événement) | **Résolue : Option 2** (génération déterministe par événement) | Pas de champ `rng_state` dans `SimulationState` ; reproductibilité via graine et identifiants d'événements. |
| **Niveau de détail de la grille spatiale** (grille 3D régulière vs zone = position exacte sans partage) | **Résolue : grille 3D régulière confirmée** | Confirme la présence et la structure du champ `environment.cells`. |
| **Seuils de tolérance numériques** (par domaine UQS, UE, direction) | Politique à documenter à l'implémentation | Définit les ε valeurs utilisées pour la comparaison de norms, tests de quasi‑zéro, etc. |
| **Cartographie des IDs RNG par organism/cycle** | **Résolue** : identifiant en tuplet `(seed, organism.id, cycle, event_type, context_index)` | Détermine les identifiants d'événements ; aucune clé dans un état RNG persistant. |
| **Versionnement initial du format de sauvegarde** | **Résolue : version 1** | Impact sur la gestion des sauvegardes anciennes ; incrémenté à chaque changement structurel. |
| **Persistance autonome** (décision humaine A) | **Résolue : Option 1** | Sauvegarde JSON autonome ; aucune ressource externe requise pour restaurer (§7.2, §8). |
| **Gestion des erreurs** (décision humaine B) | **Résolue** | Abandon complet du cycle ; aucun mode dégradé (§6.3, 03 §1.1). |
| **Restauration forcée** (décision humaine C) | **Résolue : supprimée en M1** | Sauvegarde invalide, incomplète ou incompatible refusée (§8.1). |
| **Indexation des cellules** (décision humaine D) | **Résolue** | `cell_id = x + grid_dims.x · (y + grid_dims.y · z)` (§5.5). |
| **Périmètre de l'encodage exact (arbitrage A1)** | **Arbitré lors de la synchronisation M1** | Tout `float` autoritaire est encodé en hexadécimal float64 (§8.3). |
| **Format hexadécimal canonique (arbitrage A2)** | **Arbitré lors de la synchronisation M1** | 16 caractères minuscules, chiffre le plus significatif en premier, signe de zéro préservé, NaN et ±∞ refusés (§8.3). |
| **Origine de la grille (arbitrage A3)** | **Arbitré lors de la synchronisation M1** | `grid_origin == world_min`, égalité stricte, sans tolérance (§4, §5.6). |
| **Contrat numérique D1 à D5 et règle des 15 chiffres** | **Validés, non implémentés** | Positions et géométrie en float64 (§5.6) ; couverture stricte (D4) ; entrées décimales (§6.1). |
| **Conversion RNG et transcendantes (arbitrages A4 et A5)** | **Arbitrés lors de la synchronisation M1 ; détails ouverts** | Voir 01 §12.5. |

Les décisions restantes (tolérances numériques) n'empêchent pas la définition actuelle du modèle de données ; elles seront finalisées avant l'implémentation M1 proprement dite.

---

## 10. Conséquences pour les futures interfaces

- **Interface rendu / simulation** : les structures de données proposées sont totalement dissociées des `Node` Godot. Un système de visualisation pourra lire les `Organism` et `AquaticEnvironment` pures et créer des instances de `MeshInstance` ou de `Sprite` en fonction des valeurs `reserves` (taille sphère), `direction` (orientation), etc.
- **Interface IA / observation** : le modèle `SimulationState` complet, sérialisable en JSON, peut être sérialisé pour alimenter des modèles locaux (Ollama) de manière asynchrone, sans impacter la boucle de simulation déterministe.
- **Interface de chargement / sauvegarde** : l'utilisateur voit un fichier JSON autonome (décision humaine A) ; la sérialisation est encapsulée dans `SaveService` et le parseur JSON du moteur.
- **Extensions futures (M2‑M5)** : l'ajout de génome, mutations, ou base de données externe pourra se faire en prolongeant les classes existantes (ex. `Organism` peut acquérir un champ `genome: Array[int]`) sans casser la sérialisation JSON tant que `save_format_version` est incrémenté. La sauvegarde autonome (configuration statique et état dynamique dans un seul JSON versionné) garantit une évolutivité limitée aux changements apportés.

---

**Fin du document** — Ce modèle de données GDScript et stratégie de persistance constitue la référence technique pour la phase d'implémentation M1, sous réserve des tolérances numériques (§9, §12 décision 3) ; les décisions humaines A à D sont intégrées (§12).

## 11. Interfaces entre composants M1 : renvoi

Les contrats fonctionnels (signatures, responsabilités, ordre du cycle, erreurs, déterminisme) sont définis **uniquement** dans `03-interfaces-composants.md`. Ce document définit les structures de données échangées (§3.6 à §3.8).

Les anciens contrats de cette section ont été retirés car ils contredisaient les conceptions 01 et 05 (mission corrective #8) : allocation `allocate()` dupliquée dans plusieurs composants, transmission de `initial_stocks` à l'allocateur, demandes par réactif indépendantes sans avancement commun, renouvellement multiplié par `cycle_duration`, signatures sans cohérence avec le pseudo-code. Garder deux versions des contrats dans deux documents était la cause directe de ces divergences.

---

## 12. Décisions résolues (arbitrage M1)

Cette section consigne les décisions ouvertes de §9, arbitrées pour le lancement M1. Les critères de rejet (option inadaptée) et les justifications sont fournis.

### Décision 1 — Stratégie RNG : **Option 2** (génération déterministe par événement, sans état supplémentaire)

- **Option 1** (générateurs avec état courant, sauvegardés dans `rng_state`) a été écartée : elle introduit la complexité de la sérialisation d'état (moteur de PRNG, format, restauration exacte) pour un besoin M1 encore limité (renouvellement de direction uniquement).
- **Option 2** (génération déterministe par événement, identifiant en tuplet `(seed, org.id, cycle, type événement, contexte)`) est retenue : reproductibilité garantie par la sérialisation des identifiants des événements, pas par la restauration d'état.
- Conséquence : `SimulationState` ne contient plus de champ `rng_state` ; seuls les identifiants d'événements aléatoires sont persistés si nécessaire.

### Décision 2 — Niveau de détail de la grille spatiale : **grille 3D régulière confirmée**

- Le modèle « zone = position exacte, sans partage » n'est pas retenu pour M1 : il empêche la sémantique de partage de stocks entre organismes de même cellule (§9.1/§9.2) et alourdit le modèle. La grille 3D régulière (§9.1) est confirmée, avec `grid_origin = world_min` (convention M1 imposée, correction B ; 05 V2.6.0).

### Décision 3 — Tolérances numériques : politique par domaine, valeurs non fixées

- Le document maintient la politique de tolérances par domaine (§9.3 du design organismique, §9.3 de ce document) sans fixer de valeurs arbitraires.
- Aucune valeur de tolérance n'est fixée dans ce document : ni le seuil de neutralisation UQS, ni le seuil de normalité des directions `ε_dir`. Ces valeurs seront documentées dans la spécification d'implémentation et couvertes par les tests (cas proches des seuils). Toute valeur proposée ultérieurement sera présentée comme une proposition à valider.

### Décision 4 — Cartographie des IDs RNG : confirmée par identifiant d'événement

- Identifiant d'événement aléatoire : tuplet `(seed, organism.id, cycle (numéro absolu), type d'événement, indice/contexte le cas échéant)` (01 §12.1). La notation « + » n'est pas une somme arithmétique. Ce mapping est confirmé et applicable aux deux options de RNG.

### Décision 5 — Versionnement initial du format de sauvegarde : **1**

- Au lancement M1, `save_format_version = 1`. Tout changement structurel des objets incrémente `save_format_version` (§8.1) et bloque la restauration des formats incompatibles.

### Décision 6 — Persistance autonome (décision humaine A)

- Option 1 validée : sauvegarde JSON autonome contenant l'état dynamique et la configuration complète (registre `substances`, `reactions`, géométrie, paramètres de simulation, `seed`, `initial_stocks`, `renewal_rates`).
- Aucune dépendance à des ressources externes pour restaurer une sauvegarde autonome.
- Les Resource Godot peuvent servir à éditer les scénarios ; elles ne sont pas une dépendance obligatoire à la restauration.

### Décision 7 — Gestion des erreurs (décision humaine B)

- Toute erreur d'une phase du cycle invalide le cycle complet.
- Aucun état partiellement calculé n'est publié ; l'état précédent reste intact ; aucune poursuite en mode dégradé.
- L'erreur est propagée au `SimulationEngine` avec sa catégorie et son contexte (03 §1.1, §4).

### Décision 8 — Restauration forcée (décision humaine C)

- Supprimée en M1. Toute sauvegarde invalide, incomplète ou incompatible est refusée.
- Aucun champ obligatoire n'est complété silencieusement par une valeur par défaut.
- Un futur outil de diagnostic pourra être conçu séparément.

### Décision 9 — Indexation des cellules (décision humaine D)

- Convention : `cell_id = x + grid_dims.x * (y + grid_dims.y * z)`, où `(x, y, z)` est l'indice de cellule de 01 §9.1.
- Cette convention est identique dans 02, 03 et 05. Aucune autre convention n'est proposée. 
