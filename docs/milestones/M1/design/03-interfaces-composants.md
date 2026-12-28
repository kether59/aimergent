# AIMERGENT — Mission M1 : Interfaces minimales entre composants

**Date** : 2026-12-24
**Auteur** : OpenCode

---

## 1. Objectif

Définir les contrats techniques minimaux entre les composants du moteur M1, permettant de coder chaque module indépendamment, sans couplage inutile et sans ambiguïté sur les responsabilités.

Ce document ne contient **pas** de code d'implémentation ; il expose uniquement les signatures, responsabilités, données entrantes/sortantes, dépendances, invariants et erreurs possibles.

---

## 2. Composants et contrats

### A. SubstanceRegistry

| Élément | Description |
|---|---|
| **Responsabilité** | Enregistrer les substances, garantir l’unicité des ID, fournir les définitions aux autres composants. |
| **Données reçues** | `substance_id: int`, `name: String`, `formula: String = ""`, `unit: String = "UQS"` |
| **Données retournées** | Rien (mutation interne du registre). |
| **Dépendances autorisées** | Lecture seule du registre ; accès aux autres structures via ID. |
| **Dépendances interdites** | Stocker les stocks environnementaux. |
| **Opérations** | `register(sub: Substance) -> bool`, `get_substance(id: int) -> Substance = null`, `validate_reference(org_id: int, rxn_id: int, sub_id: int) -> bool`. |
| **Effets de bord** | Mutation interne du dictionnaire de registre. |
| **Erreurs possibles** | ID non entier/négatif, référence vers substance inconnue. |
| **Invariants garantis** | Chaque `substance_id` unique ; toute référence dans une réaction pointe vers un `substance_id` déclaré. |

### B. ReactionValidator

| Élément | Description |
|---|---|
| **Responsabilité** | Valider la structure d’une réaction avant utilisation ; contrôler coefficients, références, champs ΔG, valeurs finies. |
| **Données reçues** | Tableau complet de la `MetabolicReaction` (voir Mission 2). |
| **Données retournées** | `bool` (valide) ou `null` (invalide) ; GDScript 4.x n'a pas de mécanisme d'exception. |
| **Dépendances autorisées** | Registres `Substance`, `MetabolicReaction`. |
| **Dépendances interdites** | Calculer les avancées ou demandes. |
| **Opérations** | `validate(reaction: MetabolicReaction) -> bool`, `check_delta_g(reaction: MetabolicReaction) -> void`. |
| **Effets de bord** | Mutation interne du champ `reaction` (marquage invalide). |
| **Erreurs possibles** | Coefficients ≤ 0, doublons intra‑liste, `delta_g_reaction` sans `delta_g_type`, `delta_g_type == CONDITIONAL` sans `delta_g_conditions` non vide, `energie_attribuee_par_UR < 0`. |
| **Invariants garantis** | Après validation, la réaction est cohérente et prête à être utilisée par `MetabolismEngine`. |

### C. EnvironmentGrid

| Élément | Description |
|---|---|
| **Responsabilité** | Gérer la grille 3D, déterminer la cellule d’une position, fournir les stocks locaux, appliquer consommations/produits, vérifier invariants. |
| **Données reçues** | `world_min`, `world_max`, `grid_origin`, `cell_size`, `grid_dims`, `cells: Array[Cell]`, `renewal_rates: Dictionary[int, Dictionary[int, float]]` (cell_id → substance_id → taux UQS/cycle, absent = 0). |
| **Données retournées** | `Cell` index d’une position (`cell_index(Vector3) -> int`), dictionnaire local `Cell.substances`. |
| **Dépendances autorisées** | Registre `Substance`, `Environment`, `Organism` (position). |
| **Dépendances interdites** | Stocker les produits avant le cycle suivant. |
| **Opérations** | `cell_for_position(p: Vector3) -> int` ; `get_cell_stock(cell_id: int, substance_id: int) -> float` (absence de substance = 0 UQS) ; `set_cell_stock(cell_id: int, substance_id: int, quantity: float) -> void` (rejette quantité négative/NaN/∞) ; `renew_quantity(cell_id: int, substance_id: int, delta: float) -> void` (applique le renouvellement `delta = renewal_rates[cell_id][substance_id] × cycle_duration`, taux 0 = pas de renouvellement) ; `verify_invariants(stocks) -> bool`. |
| **Effets de bord** | Modification atomique de `Cell.substances` ; aucun stock négatif ; les produits ne sont disponibles qu'au cycle suivant. |
| **Erreurs possibles** | Position hors volume → clamp, cellule hors range, quantité négative/NaN/∞, substance inconnue (hors registre) → rejet. |
| **Invariants garantis** | `quantité_exploitable` dérivée des tolérances ; stock comptable conserve la quantité réelle ; stock ≥ 0, finie, absent = 0 UQS ; substance_id ∈ registre. |

### D. MetabolismEngine

| Élément | Description |
|---|---|
| **Responsabilité** | Examiner les réactions candidates, calculer les avancements maximaux, produire les demandes, recevoir allocations, calculer produits et gains énergétiques. |
| **Données reçues** | `reaction_id`, `reactants`, `products`, `has_delta_g_reaction`, `delta_g_reaction`, `delta_g_type`, `delta_g_conditions`, `energie_attribuee_par_UR`, `fraction_recuperee`, `limite_debit`, `organism`, `cycle`. |
| **Données retournées** | `ξ_effectif`, `demande_i,r,s`, `produits`, `E_récupérée`, `E_dépensée`, `réserves_finales`. |
| **Dépendances autorisées** | `Substance`, `MetabolicReaction`, `Organism`, `Cell`, `Environment`, `SimulationConfig`. |
| **Dépendances interdites** | Modifier directement les stocks de l’environnement pendant le calcul. |
| **Opérations** | `evaluate(candidate: MetabolicReaction, org: Organism, cycle: int) -> float` ; `build_requests(candidate, org, cycle) -> Request` (calcul des demandes à partir du même état initial) ; `allocate(requests: Array[Request], cells: Array[Dictionary[int, float]], initial_stocks: Dictionary) -> allocation_result` (appel au ResourceAllocator pour l'allocation globale proportionnelle) ; `apply_allocation(allocation_result: Dictionary, cells: Array[Dictionary[int, float]]) -> void`. |
| **Effets de bord** | Résultats temporaires (`_temp_results`) ; pas de mutation des stocks. |
| **Erreurs possibles** | Réaction sans produit (rejet), `ξ_max` négatif, allocation dépasse `limite_debit`. |
| **Invariants garantis** | Conservation comptable des réactifs/produits ; bilan énergétique via `E_récupérée − E_dépensée`. |

### E. ResourceAllocator

| Élément | Description |
|---|---|
| **Responsabilité** | Collecter les demandes, résoudre les concurrences par substance et par cellule, appliquer l’allocation proportionnelle, prendre en compte plusieurs réactions du même organisme, respecter l’ordre canonique. |
| **Données reçues** | L'ensemble des demandes du cycle, chacune identifiée par `request_index`, `reaction_id`, `organism_id`, `cell_id`, `substance_id`, `requested_quantity` et `stoichiometric_coefficient` ; ainsi que l'état courant des stocks des cellules (`Cell.substances` par `cell_id`) et le plannings de renouvellement (`renewal_rates[cell_id][substance_id]`, taux UQS/cycle). |
| **Données retournées** | `allocation_result` : pour chaque demande (indexée par `request_index`) : `xi_accorde` (avancement effectif ξ_effectif de la réaction), `xi_max` (avancement maximal théorique), `consommations` (`substance_id → quantité consommée`), `limitations` (contrainte rencontrée ou `none`). |
| **Dépendances autorisées** | `Cell`, `Environment`, `MetabolicReaction`, `Organism`, `SimulationConfig`. |
| **Dépendances interdites** | Prioriser aucune réaction ; ne pas précalculer les consommations avant allocation ; ne pas produire de consommation indépendante par substance sans passer par l'avancement effectif. |
| **Opérations** | `collect_requests(organisms: Array[Organism], reactions: Array[MetabolicReaction], cycle: int) -> Array[Request]` (demandes calculées depuis le même état initial) ; `resolve_concurrent(demands: Array[Request], cells: Array[Dictionary[int, float]], initial_stocks: Dictionary) -> Dictionary` (allocation globale proportionnelle) ; `apply_allocation(allocation_result: Dictionary, cells: Array[Dictionary[int, float]]) -> void` (application atomique des consommations et des produits). |
| **Ordre canonique** | Tri organismes par `id` croissant ; tri réactions par `reaction_id` croissant. |
| **Effets de bord** | Mutation atomique de `Cell.substances` ; pas de propagation avant cycle suivant. |
| **Erreurs possibles** | Cellule hors plage, stock négatif après allocation, résultat dépendant de l’ordre d’entrée (rejet si ordre change). |
| **Invariants garantis** | Total alloué ≤ total disponible ; respect de `limite_debit` par réaction. |

### F. MovementSystem

| Élément | Description |
|---|---|
| **Responsabilité** | Calculer le déplacement, appliquer les limites du monde, distance réelle, coût énergétique, gérer les compteurs de persistance de direction. |
| **Données reçues** | `position_init: Vector3`, `direction: Vector3`, `movement_speed: float`, `movement_cost: float`, `direction_persistence_cycles: int`, `dt: float`. |
| **Données retournées** | `position_finale: Vector3`, `distance_réelle: float`, `E_déplacement: float`, `direction_after: Vector3`. |
| **Dépendances autorisées** | `Organism`, `MovementParams` (paramètres de mouvement). |
| **Dépendances interdites** | Gérer la mortalité ou la respiration. |
| **Opérations** | `move(cycle: int) -> void` : lire direction, proposer distance, tentative, clamp aux bornes, calculer distance réelle, coût, mettre à jour `position`, décrémenter `direction_cycles_remaining`. |
| **Comportement aux limites** | Clamp par mur ; direction non réfléchie ; renouvellement régi par `direction_persistence_cycles`. |
| **Effets de bord** | Mutation `position`, `direction_cycles_remaining`. |
| **Erreurs possibles** | Direction non finie/nulle (rejet Cas A/B), norme hors tolérance, position initiale hors volume, `distance_réelle` nulle contre mur → `E_déplacement = 0` mais maintenance continue. |
| **Invariants garantis** | `position` reste dans `[world_min, world_max]` ; `direction_cycles_remaining` décrémente chaque cycle pour organismes vivants. |

### G. EnergySystem

| Élément | Description |
|---|---|
| **Responsabilité** | Calculer les gains issus des réactions effectivement allouées, la maintenance, le coût du déplacement, appliquer le bilan net unique, borner les réserves, déterminer la mortalité énergétique. |
| **Données reçues** | `organisms: Array[Organism]`, `environment: Environment`, `simulation_config: SimulationConfig`, `reaction_results`, `allocations: Dictionary[int, float]`, `displacements: Array[DisplacementResult]`. |
| **Données retournées** | `reserves_finales: Array[float]`, `energy_gained: Array[float]`, `energy_spent: Array[float]`, `mortality_count: int`, `total_reserves: float`. |
| **Dépendances autorisées** | `MetabolismEngine`, `MovementSystem`, `Organism`, `Cell`, `Environment`, `SimulationState`. |
| **Dépendances interdites** | Dupliquer le calcul énergétique ailleurs ; ne pas calculer la reproduction. |
| **Opérations** | `gain(organism, reaction, ξ, energie_attribuee, fraction) -> float`, `maintenance(dt) -> float`, `displacement(... ) -> float`, `net_balance(reserves_initiales, gain, maintenance, displacement) -> float`, `mortality_if(reserves_finales <= 0) -> bool`. |
| **Effets de bord** | Mise à jour des `reserves` de l’organisme ; pas de modification des stocks. |
| **Erreurs possibles** | Réserve finale < 0 → mort énergétique (`alive = false`). |
| **Invariants garantis** | Bilan net unique ; réserves bornées `[0, reserves_max]`. |

### H. SimulationEngine

| Élément | Description |
|---|---|
| **Responsabilité** | Coordonner le cycle complet, imposer les phases globales, garantir la lecture de l’état initial, appeler les composants dans le bon ordre, assurer la cohérence des mises à jour. |
| **Données reçues** | `initial_state: SimulationState`, `config: SimulationConfig`, `organisms: Array[Organism]`, `environment: Environment`, `reaction_configs: Array[MetabolicReaction]`. |
| **Données retournées** | `next_simulation_state: SimulationState`, `log: Array[String]` (événements). |
| **Dépendances autorisées** | `MetabolismEngine`, `ResourceAllocator`, `MovementSystem`, `EnergySystem`, `RandomService`, `SubstanceRegistry`, `ReactionValidator`, `EnvironmentGrid`, `SimulationState`. |
| **Dépendances interdites** | Contenir les détails métier des réactions, d’allocation ou de déplacement. |
| **Opérations** | `run_cycle(cycle: int) -> SimulationState` : étapes 1‑14 (voir §4). `read_initial(state) -> SimulationState`, `write_state(state) -> void`. |
| **Ordre d’appel** (par cycle) | 1. Lecture état initial ; 2. Évaluation candidates (`ξ_max`) ; 3. Calcul des demandes ; 4. Allocation globale concurrente (resolve_concurrent(demands, cell_states, initial_stocks)) ; 5. Application consommations/produits ; 6. Application du renouvellement (appliquer renewal_rates[cell_id][substance_id] × cycle_duration ; taux 0 = pas de renouvellement) ; 7. Calcul énergie récupérée ; 8. Maintenance ; 9. Déplacement ; 10. Bilan reserves unique ; 11. Mortalité (`alive = false` si réserves ≤ 0) ; 12. Mise à jour historique (`cycles_lived++`) ; 13. Décrémentation compteurs direction ; 14. Gestion RNG & renouvellement direction. |
| **Effets de bord** | Mutation des champs `position`, `direction`, `reserves`, `alive`, `direction_cycles_remaining`, `cycles_lived`. |
| **Erreurs possibles** | Organismes morts ignorés des cycles suivants ; RNG invalide → signal `RNG_error` ; état RNG non persistant (stratégie Option 2) : reproductibilité par graine et identifiants d'événements. |
| **Invariants garantis** | Ordre canonique (tri `id` puis `reaction_id`) ; calcul simultané sur état initial ; produits marqués indisponibles jusqu’au cycle suivant. |

### I. RandomService

| Élément | Description |
|---|---|
| **Responsabilité** | Fournir les tirages nécessaires, respecter la stratégie RNG retenue (Option 2), garantir des événements identifiables par `seed + organism.id + cycle + event_type + context_index`. |
| **Données reçues** | `seed: int`, `event_type: String`, `organism_id: int`, `cycle: int`, `organism: Organism` (optionnel). |
| **Données retournées** | Structure (pseudo-code `EventInfo`) : `direction_normalized: Vector3`, `new_direction: Vector3` (ou `null` si non renouvellement), `event_key: String`. |
| **Dépendances autorisées** | Générateur interne, `Organism`, `SimulationState`. |
| **Dépendances interdites** | Choisir la stratégie RNG ; générer vecteurs aléatoires pour chaque organisme/cycle ; reset(organism_id, cycle) (stratégie avec état). | |
| **Opérations** | `draw_event(event_type: String, organism_id: int, cycle: int)` → structure `EventInfo` (pseudo-code). |
| **Effets de bord** | Mutation des états internes du générateur ; pas de propagation vers les autres composants. |
| **Erreurs possibles** | Génération d’un vecteur nul/non fini → événement `RNG_error` (rejet) ; identifiant d’événement insuffisant (uniquement graine+id+cycle+type) → rejet. |
| **Invariants garantis** | Identifiant d'événement unique ; même graine → mêmes tirages. |

### J. SimulationState / SaveService

| Élément | Description |
|---|---|
| **Responsabilité** | Représenter un état complet de simulation, permettre sa sauvegarde, permettre sa restauration, conserver les données nécessaires à la reproductibilité. |
| **Données reçues** | `absolute_cycle`, liste des organismes, environnement, config, `save_format_version`, `engine_version`. |
| **Données retournées** | `SimulationState` restauré (identique si format reconnu). |
| **Dépendances autorisées** | `SimulationEngine`, `ResourceAllocator`, `MetabolismEngine`, `MovementSystem`, `EnergySystem`, `RandomService`, `SubstanceRegistry`, `ReactionValidator`, `EnvironmentGrid`. |
| **Dépendances interdites** | Mélanger logique biologique et sérialisation. |
| **Opérations** | `to_json() -> String` (sérialisation), `from_json(json_string: String) -> SimulationState` (restauration), `update(cycle: int) -> void` (avance d’un cycle). |
| **Effets de bord** | Mutation des champs `organisms`, `environment`, `config`, `save_format_version`. |
| **Erreurs possibles** | Format non compréhensible → refus de la sauvegarde, message d’avertissement ; champs manquants obligatoires → restauration avortée ; version moteur incompatible → blocage, option « Forcer ». |
| **Invariants garantis** | Après restauration, l’état reproduit exactement si format compatible (aucun état RNG persistant avec la stratégie Option 2). |

---

## 3. Diagramme des composants (Mermaid)

```mermaid
graph TD
    %% Registres
    RS[SubstanceRegistry] --> Config[SimulationConfig]
    RC[ReactionValidator] --> Req[MetabolicReaction]
    %% Grille & Environnement
    EG[EnvironmentGrid] --> Pos[Organism.position]
    %% Moteurs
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
    %% RNG
    IR[RandomService] --> IRGen[RNG Generator]
    SJ[SimulationState/SaveService] --> ME
    %% Styles
    style RS fill:#e3f2fd
    style RC fill:#e8f5e9
    style EG fill:#fff3e0
    style ME fill:#fff3e0
```

> *(Mermaid syntax simplifiée ; voir le document complet 02‑modele‑données‑et‑persistance.md pour les types et invariants sous-jacents.)*

---

## 4. Séquence d’un cycle complet (ordre canonique)

```
for cycle in 1..N:
    # Phase 1 – Lecture état initial
    init_states()
    # Phase 2 – Évaluation candidates
    for each organism sorted by id asc:
        for each reaction in organism.reactions sorted by reaction_id asc:
            evaluate_candidate(organism, reaction, cycle)   # calc ξ_max
    # Phase 3 – Demandes
    requests = compute_demands(all organisms, all reactions)
    # Phase 4 – Allocation globale concurrente (resolve_concurrent(demands, cell_states, initial_stocks))
    allocations = resolve_concurrent(requests, cells_of_positions)
    # Phase 5 – Application consommations/produits
    apply_consumption(allocations)
    # Phase 5' – Application du renouvellement (appliquer renewal_rates[cell_id][substance_id] × cycle_duration ; taux 0 = pas de renouvellement)
    apply_renewal(allocations, cells, renewal_rates)
    # Phase 6 – Calcul énergie récupérée
    energy_recovered = Σ(ξ * energie_attribuee * fraction_recuperee)
    # Phase 7 – Maintenance
    maintenance = maintenance_cost_per_second * Δt
    # Phase 8 – Déplacement
    displacement = move(...)
    # Phase 9 – Bilan réserves unique
    reserves_final = clamp(reserves_initiales + energy_recovered - maintenance - displacement, 0, reserves_max)
    # Phase 10 – Mortalité
    if reserves_final <= 0: alive = false
    # Phase 11 – Historique
    if alive: cycles_lived += 1
    # Phase 12 – Compteurs direction
    for organism still alive: direction_cycles_remaining -= 1
    # Phase 13 – RNG & nouvelle direction si besoin
    handle_rng_and_direction()
    absolute_cycle += 1
```

---

## 5. Tableau des responsabilités

| Composant | Responsabilité principale |
|-----------|--------------------------|
| SubstanceRegistry | ID uniques, références valides |
| ReactionValidator | Validation structure/coefficients/ΔG |
| EnvironmentGrid | Grille, cell_index, stocks locaux, consommation/production |
| MetabolismEngine | Avancement, demande, produit, gain énergie |
| ResourceAllocator | Collecte, concurrence, allocation proportionnelle, ordre canonique |
| MovementSystem | Déplacement, limites monde, distance, coût, compteurs direction |
| EnergySystem | Gains, maintenance, déplacement, bilan, mortalité énergétique |
| SimulationEngine | Orchestration du cycle, phases, lecture/écriture état |
| RandomService | Tirages, événements identifiables (pas d'état RNG persistant, stratégie Option 2) |
| SimulationState/SaveService | État complet, sauvegarde JSON, restauration |

---

## 6. Exemples de signatures GDScript (extraits)

```gdscript
# SubstanceRegistry
func register(sub: Substance) -> String:
    var exists = get_substance(sub.id)
    if exists: return "ID duplicate"
    else:    self._registry[sub.id] = sub; return "OK"

func get_substance(id: int) -> Substance:
    return self._registry.get(id)

func validate_reference(org_id: int, rxn_id: int, sub_id: int) -> bool:
    return sub_id in self._registry

# ReactionValidator
func validate(reaction: MetabolicReaction) -> bool:
    if reaction.reactants.size() == 0 or reaction.products.size() == 0: return false
    for r in reaction.reactants:
        if not check_coeff(r) or not check_duplicates(r): return false
    …
    return true

# EnvironmentGrid
func cell_for_position(p: Vector3) -> int:
    var idx = floor((p - grid_origin) / cell_size)
    return clamp(idx, 0, grid_dims.x - 1)   # par composante

# MetabolismEngine
func evaluate(candidate: MetabolicReaction, org: Organism, cycle: int) -> float:
    …

# ResourceAllocator
func resolve_concurrent(demands: Array[Dictionary], cells: Array[Dictionary], initial_stocks: Dictionary) -> Dictionary:
    """
    Résout une allocation globale proportionnelle à partir de l'ensemble des demandes du cycle.

    Entrées :
    - `demands` : tableau de dictionnaires, un par demande réactionnelle, chacun contenant :
        * `reaction_id` : identifiant de la réaction,
        * `organism_id` : identifiant de l'organisme demandeur,
        * `substance_id` : identifiant du réactif/produit concerné,
        * `requested_quantity` : quantité demandée (UR),
        * `stoichiometric_coefficient` : coefficient stœchiométrique de la demande,
        * `cell_id` : identifiant de la cellule où la demande émane.
    - `cells` : tableau de dictionnaires décrivant l'état actuel des cellules (stocks, paramètres de renouvellement).
    - `initial_stocks` : dictionnaire d'état initial des stocks par cellule/substance (pour référence, non modifié).

    Sortie :
    - `allocation_result` : dictionnaire contenant, pour chaque demande d'origine, les résultats :
        * `request_index` : indice dans le tableau `demands` (correspondance 1:1),
        * `xi_accorde` : avancement effectif ξ_effectif accordé à la réaction (UR),
        * `consommations` : dictionnaire `substance_id → quantité consommée (UR)`,
        * `limitations` : chaîne décrivant la contrainte rencontrée (ex. "stock insuffisant", "none"),
        * `xi_demande` : avancement maximal théorique ξ_max calculé.

    Responsabilité : calculer une allocation globale cohérente respectant simultanément
    les stocks disponibles de toutes les cellules, appliquer les proportions stœchiométriques
    et garantir ξ_effectif = min_s (ξ_alloué_i,r,s) par réactif limitant. L'ordre de parcours
    des demandes n'influence pas le résultat final (ordre canonique garanti par tri par
    `reaction_id` puis `organism_id` avant appel).
    """

# MovementSystem
func move(organism: Organism, cycle: int) -> void:
    …

# EnergySystem
func update_organism(org: Organism, env: Environment, config: SimulationConfig) -> void:
    …

# SimulationEngine
func run_cycle(initial_state: SimulationState, config: SimulationConfig) -> SimulationState:
    …

# RandomService
func draw_event(event_type: String, organism_id: int, cycle: int) -> Dictionary:
    …

# SimulationState/SaveService
func save_to_file(path: String) -> void:
    …
func load_from_file(path: String) -> SimulationState:
    …
```

---

## 7. Décisions résolues (rappel)

1. **Stratégie RNG** → **Option 2 retenue** : génération déterministe par événement, sans état RNG persistant. Identifiant d'événement : `seed + organism.id + cycle + event_type + context_index`. Pas de champ `rng_state` persistant (les données nécessaires à la reproductibilité sont la graine et les identifiants d'événements).
2. **Grille 3D** → **confirmée** (grille 3D régulière, `grid_origin = world_min`, stocks partagés par organismes de la même cellule).
3. **Seuils de tolérance numériques** → **par domaine**, valeurs non fixées arbitrairement (à documenter à l'implémentation).
4. **Cartographie des IDs RNG** → identifiant d'événement : `seed + organism.id + cycle + event_type + context_index` (cycle = numéro absolu).
5. **Versionnement initial du format de sauvegarde** → version 1.

Aucune de ces décisions bloque la définition actuelle des interfaces.

---

## 8. Conformité M0 / M1

- Pas de Node par organisme ✅
- Simulation indépendante du rendu ✅
- Déterminisme (ordre canonique, graine) ✅
- Typage strict GDScript ✅
- Aucune base de données externe ✅
- Pas de génome / mutation / reproduction M1 ✅
- Invariants explicites (stocks, réserves, direction) ✅
- Erreurs signalées, jamais corrigées silencieusement ✅

**Le document est prêt à être utilisé comme spécification d’interfaces pour l’implémentation M1.** 
