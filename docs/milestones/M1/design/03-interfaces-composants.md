# AIMERGENT — Mission M1 : Interfaces minimales entre composants

**Date** : 2026-12-28 (conception initiale : 2026-12-24)
**Auteur** : OpenCode
**Statut** : CORRIGÉ — NON VALIDÉ (mission corrective #8). La validation finale appartient à l'utilisateur.
**Références impératives** : `01-organisme-unicellulaire.md` (V2.5.2, validé), `05-sources-substances-environnement.md` (V2.6.0, validé). En cas de contradiction, 01 et 05 prévalent. Les structures de données sont définies dans `02-modele-donnees-et-persistance.md` (§3.6 à §3.8, §5.5).

---

## 1. Objectif

Définir les contrats techniques minimaux entre les composants du moteur M1, permettant de coder chaque module indépendamment, sans couplage inutile et sans ambiguïté sur les responsabilités.

Ce document ne contient **pas** de code d'implémentation. Il expose les signatures, responsabilités, données entrantes et sortantes, invariants, erreurs possibles et l'ordre du cycle. Les signatures sont données en GDScript 4.x typé ; le pseudo-code de la section 4 n'utilise que les signatures de la section 6.

---

## 2. Composants et contrats

### A. SubstanceRegistry

| Élément | Description |
|---|---|
| **Responsabilité** | Enregistrer les substances, garantir l'unicité des identifiants, fournir les définitions aux autres composants. |
| **Données reçues** | `substance_id: int`, `name: String`, `formula: String = ""`, `unit: String = "UQS"` |
| **Données retournées** | `bool` (succès) ou `Substance` (ou `null`). |
| **Dépendances autorisées** | Aucune autre structure. |
| **Dépendances interdites** | Stocker les stocks environnementaux. |
| **Opérations** | `register(sub: Substance) -> bool` ; `get_substance(substance_id: int) -> Substance` ; `is_declared(substance_id: int) -> bool`. |
| **Effets de bord** | Mutation interne du registre uniquement lors de l'enregistrement. |
| **Erreurs possibles** | Identifiant dupliqué (rejet), identifiant négatif (rejet). |
| **Invariants garantis** | Chaque `substance_id` est unique. `is_declared` est le seul moyen de vérifier une référence. |

### B. ReactionValidator

| Élément | Description |
|---|---|
| **Responsabilité** | Valider la configuration des réactions avant toute exécution : structure, coefficients, références, ΔG, finitude (01 §5.1, §13 T-17, T-19). |
| **Données reçues** | `MetabolicReaction` ; ensemble des réactions de la configuration. |
| **Données retournées** | `bool` (valide ou non). Les motifs de rejet sont journalisés par `push_error`. |
| **Dépendances autorisées** | `SubstanceRegistry` (lecture). |
| **Dépendances interdites** | Calculer des avancements, des demandes ou des énergies. |
| **Opérations** | `validate(reaction: MetabolicReaction) -> bool` ; `validate_all(reactions: Array[MetabolicReaction]) -> bool` (unicité des `reaction_id`, références déclarées). |
| **Effets de bord** | Aucun. |
| **Erreurs possibles** | Aucun réactif ou aucun produit ; coefficient ≤ 0 ; doublon intra-liste ; soldes nets tous nuls avec `energie_attribuee_par_UR > 0` ; ΔG incohérent avec la matrice de T-17 ; `energie_attribuee_par_UR < 0` ; valeur non finie ; `conditions` non vide ; `substance_id` non déclaré. |
| **Invariants garantis** | Une réaction validée a au moins un réactif et un produit, des coefficients strictement positifs et des références déclarées. |

### C. EnvironmentGrid

| Élément | Description |
|---|---|
| **Responsabilité** | Localiser les positions dans la grille, fournir la quantité exploitable (politique de tolérance), et être le **seul** composant qui écrit les stocks `Cell.substances`. |
| **Données reçues** | `grid: Environment` (géométrie : `world_min`, `world_max`, `grid_origin`, `cell_size`, `grid_dims`), `cells: Array[Cell]` (index = `cell_id`, voir 02 §5.5), `consumed_by_cell`, `produced_by_cell`, `renewal_rates`. |
| **Données retournées** | `cell_id: int` ; quantité exploitable (`float`) ; `bool` de succès des opérations d'écriture. |
| **Dépendances autorisées** | `Environment` (géométrie), `Cell`. Les identifiants de substances et de cellules sont validés **avant** le cycle (configuration, 02 §6.1 et §8.2) ; ce composant ne reçoit pas le registre. |
| **Dépendances interdites** | Conserver les produits d'un cycle comme disponibles dans ce même cycle ; calculer des allocations ; modifier les stocks hors des opérations ci-dessous. |
| **Opérations** | Toutes sont **statiques** (aucun état interne ; géométrie et cellules passées explicitement). `cell_for_position(p: Vector3, grid: Environment) -> int` ; `exploitable_quantity(stock: float) -> float` ; `commit_reactions(cells: Array[Cell], consumed_by_cell: Dictionary[int, Dictionary[int, float]], produced_by_cell: Dictionary[int, Dictionary[int, float]]) -> bool` ; `apply_renewal(cells: Array[Cell], renewal_rates: Dictionary[int, Dictionary[int, float]]) -> bool` ; `verify_invariants(cells: Array[Cell]) -> bool`. |
| **Effets de bord** | `commit_reactions` et `apply_renewal` modifient `cells[i].substances` **de façon atomique** : toutes les nouvelles valeurs sont calculées, validées, puis écrites ; en cas d'erreur, aucune cellule n'est modifiée (retour `false`). |
| **Erreurs possibles** | Position non finie ; `cell_id` hors de [0, N−1] ; quantité ou taux négatif, NaN ou ±∞ ; stock final négatif ou non fini (erreur explicite, jamais de clamp). |
| **Invariants garantis** | Stock comptable ≥ 0 et fini ; absence de clé = 0 UQS ; `exploitable_quantity(s) ≤ s` pour tout stock `s ≥ 0`. |

**Cellule de début de cycle** : `cell_for_position` calcule `cell_id` à partir de la position **avant** le déplacement du cycle (01 §9.1, §11.1 étape 2 ; T-11).

**Politique de tolérance** : `exploitable_quantity` est l'**unique** implémentation de la politique de quantité exploitable (01 §9.3, « politique centralisée »). Elle est appelée à la fois par `MetabolismEngine` (calcul de ξ_max) et par `ResourceAllocator` (calcul de Q(s)). Les seuils ne sont pas fixés (voir §10, point 1).

### D. MetabolismEngine

| Élément | Description |
|---|---|
| **Responsabilité** | Évaluer les réactions candidates (ξ_max), construire les demandes réactionnelles complètes, puis interpréter les avancements accordés : productions et énergie. |
| **Données reçues** | `organisms: Array[Organism]`, `cell_ids: Dictionary[int, int]` (organisme → cellule de début de cycle), `cells: Array[Cell]` (lecture seule), `reactions_by_id: Dictionary[int, MetabolicReaction]`, `AllocationResult`. |
| **Données retournées** | `Array[ReactionRequest]` ; `Dictionary[int, Dictionary[int, float]]` (`produced_by_cell`) ; `float` (gain ou dissipation d'énergie). |
| **Dépendances autorisées** | `EnvironmentGrid` (fonction `exploitable_quantity`), `MetabolicReaction`, `Organism`, `Cell` (lecture), `ReactionRequest`, `AllocationResult`. |
| **Dépendances interdites** | Résoudre la concurrence ou calculer une allocation (c'est le rôle de `ResourceAllocator`) ; écrire dans les stocks ; utiliser `initial_stocks`. |
| **Opérations** | `compute_xi_max(reaction: MetabolicReaction, cell: Cell) -> float` ; `build_request(organism_id: int, reaction: MetabolicReaction, cell_id: int, cells: Array[Cell]) -> ReactionRequest` ; `build_requests(organisms: Array[Organism], cell_ids: Dictionary[int, int], cells: Array[Cell], reactions_by_id: Dictionary[int, MetabolicReaction]) -> Array[ReactionRequest]` ; `compute_productions(result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> Dictionary[int, Dictionary[int, float]]` ; `total_energy_gain(organism_id: int, result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> float` ; `energy_dissipated(allocation: ReactionAllocation, reaction: MetabolicReaction) -> float`. |
| **Effets de bord** | Aucun sur l'état de simulation. Les résultats sont retournés, jamais écrits. |
| **Erreurs possibles** | Réaction sans produit (ne devrait pas exister après validation) ; `xi_max` négatif ou non fini (erreur, pas de clamp) ; `cell_id` absent de `cells`. |
| **Invariants garantis** | Pour chaque demande : `xi_max = 0` si `limite_debit = 0` ou si un réactif a une quantité exploitable nulle ; `required_quantity = xi_max × coefficient`. |

**Calcul de ξ_max** (05 §6.2) : pour chaque réactif `s`, `Q(s) = exploitable_quantity(cell.substances[s])` (0 si la clé est absente). Si `limite_debit ≤ 0`, `xi_max = 0`. Sinon `xi_max = min(limite_debit, min_s Q(s) / a(s))`.

**Énergie** (01 §6.2, §6.6.4) : `gain = ξ_effective × energie_attribuee_par_UR × fraction_recuperee` ; `dissipée = ξ_effective × energie_attribuee_par_UR × (1 − fraction_recuperee)`. `energy_dissipated` n'est pas stockée.

### E. ResourceAllocator

| Élément | Description |
|---|---|
| **Responsabilité** | Résoudre simultanément toutes les demandes concurrentes de chaque couple `(cell_id, substance_id)`, calculer l'avancement effectif unique de chaque réaction, déterminer les consommations, et garantir le respect des stocks. |
| **Données reçues** | `requests: Array[ReactionRequest]` (demandes complètes du cycle) ; `cells: Array[Cell]` (**stocks courants** de début de cycle, lecture seule). **Aucun `initial_stocks`.** |
| **Données retournées** | `AllocationResult` (ou `null` en cas d'erreur). |
| **Dépendances autorisées** | `ReactionRequest`, `Cell` (lecture), `EnvironmentGrid.exploitable_quantity`. |
| **Dépendances interdites** | Écrire dans les stocks ; calculer des productions ou de l'énergie ; utiliser un identifiant comme critère de priorité ; calculer ξ_max (fait par `MetabolismEngine`). |
| **Opérations** | `resolve_concurrent(requests: Array[ReactionRequest], cells: Array[Cell]) -> AllocationResult`. |
| **Effets de bord** | Aucun. La fonction est pure : elle ne modifie ni les demandes ni les cellules. |
| **Erreurs possibles** | Demande invalide (aucun réactif, réactif dupliqué, coefficient ≤ 0, `xi_max` non fini ou négatif, `cell_id` hors plage) ; somme ou produit intermédiaire non fini (dépassement numérique) ; `C_total(s) > Q(s)` au-delà de la tolérance documentée. En cas d'erreur, `null` est retourné et rien n'est écrit. |
| **Invariants garantis** | Une seule valeur `xi_effective` par réaction, identique pour tous ses réactifs ; `0 ≤ xi_effective ≤ xi_max` ; `Σ C(r,s) ≤ Q(s)` pour chaque couple `(cell_id, s)` ; `xi_max ≤ limite_debit` (propriété héritée de `MetabolismEngine`). |

**Algorithme.** Soit une demande `r` (organisme `i`, réaction `r`, cellule `c`) avec `xi_max(r)` et des réactifs `s` de coefficient `a(r,s)`, `required_quantity(r,s) = xi_max(r) × a(r,s)`.

1. **Agrégation** par couple `(c, s)` : `D(c,s) = Σ required_quantity(r,s)` sur toutes les demandes de la cellule `c` qui consomment `s`. `Q(c,s) = exploitable_quantity(stock_courant(c,s))`.
2. **Facteur commun** par couple (05 §6.3) : `f(c,s) = 1` si `D(c,s) ≤ Q(c,s)` ; `f(c,s) = Q(c,s) / D(c,s)` sinon. Si `D(c,s) = 0`, aucune demande positive ne porte sur `s` et `f(c,s)` n'intervient dans aucun calcul (voir §10, point 2).
3. **Avancement alloué** par réactif : `ξ_alloué(r,s) = xi_max(r) × f(c,s)`.
4. **Avancement effectif unique** (05 §6.4) : `xi_effective(r) = min_s ξ_alloué(r,s)`.
5. **Consommation** : `C(r,s) = xi_effective(r) × a(r,s)` ; `C_total(c,s) = Σ C(r,s)` (UQS).
6. **Contrôle** : toutes les valeurs sont finies ; `C_total(c,s) ≤ Q(c,s)`. Un dépassement hors tolérance est une erreur, jamais une correction silencieuse (01 §9.3 ; 05 §5, §6.10).

**Indépendance à l'ordre d'entrée (démonstration).**

- `D(c,s)` est une somme sur l'**ensemble** des demandes concernées ; `f(c,s)` ne dépend que de `D(c,s)` et de `Q(c,s)`.
- `xi_effective(r)` est un minimum de termes `xi_max(r) × f(c,s)` ; un minimum et un produit par un facteur ne dépendent pas de l'ordre des arguments.
- `C_total(c,s)` est une somme sur un ensemble.

Donc, en arithmétique exacte, deux ordres d'entrée donnent **les mêmes** `xi_effective` et `C_total`. En arithmétique flottante, l'addition n'est pas associative : l'ordre de sommation est donc **fixé** par un tri canonique (`cell_id`, puis `organism_id`, puis `reaction_id`) appliqué avant les sommes. Ce tri ne sert qu'à stabiliser les arrondis ; il ne modifie aucune répartition, car aucune comparaison d'identifiants n'intervient dans `f` ni dans `xi_effective`. Le tri détermine aussi l'ordre de `AllocationResult.allocations`, sans signification de priorité.

**Ce que la méthode n'est pas.** Il ne s'agit pas d'une allocation séquentielle (servir une demande après l'autre) : toutes les demandes sont prises en compte simultanément. Aucune optimisation globale n'est réalisée (05 §6.11) : les quantités non consommées restent dans le stock.

### F. MovementSystem

| Élément | Description |
|---|---|
| **Responsabilité** | Calculer le déplacement d'un organisme pendant le cycle, borner la position aux limites du monde et retourner la distance réelle. |
| **Données reçues** | `organism: Organism` (position et direction de début de cycle), `cfg: SimulationConfig` (`movement_speed`, `dt`, `grid.world_min`, `grid.world_max`). |
| **Données retournées** | `float` : `distance_réelle` (m). |
| **Dépendances autorisées** | `Organism`, `SimulationConfig`. |
| **Dépendances interdites** | Calculer les coûts énergétiques (fait par `EnergySystem`) ; gérer la mortalité ; décrémenter les compteurs de direction (fait par `SimulationEngine`). |
| **Opérations** | `move(organism: Organism, cfg: SimulationConfig) -> float` |
| **Effets de bord** | Mise à jour de `organism.position`. |
| **Erreurs possibles** | Direction non finie, nulle ou non normalisée (ne doit pas se produire : validée par configuration ou par `RandomService`) ; position hors du volume (rejet, 01 T-16). |
| **Invariants garantis** | `position` reste dans `[world_min, world_max]` (clamp de la **position tentative**, 01 §10.3) ; `distance_réelle = ‖position_finale − position_initiale‖`. |

**Étapes** (01 §10.3) : `distance_proposée = movement_speed × dt` ; `position_tentative = position + direction × distance_proposée` ; `position_finale = clamp(position_tentative, world_min, world_max)` ; `distance_réelle = ‖position_finale − position_initiale‖` ; `position = position_finale`. La direction n'est pas réfléchie.

### G. EnergySystem

| Élément | Description |
|---|---|
| **Responsabilité** | Calculer les dépenses du cycle (maintenance, déplacement), appliquer le bilan net unique des réserves et déterminer la mortalité énergétique. |
| **Données reçues** | `cfg: SimulationConfig`, `organism: Organism`, `reserves_debut: float` (réserves de l'organisme au début du cycle), `gain: float` (fourni par `MetabolismEngine.total_energy_gain`), `distance_m: float` (fourni par `MovementSystem.move`). |
| **Données retournées** | `float` : coût de maintenance ; `float` : coût de déplacement ; aucune valeur pour `apply_balance`. |
| **Dépendances autorisées** | `SimulationConfig`, `Organism`. |
| **Dépendances interdites** | Calculer les gains issus des réactions (ce serait dupliquer `MetabolismEngine`) ; calculer la reproduction ; modifier les stocks environnementaux. |
| **Opérations** | `maintenance_cost(cfg: SimulationConfig) -> float` (= `maintenance_cost_per_second × dt`) ; `displacement_cost(cfg: SimulationConfig, distance_m: float) -> float` (= `movement_cost × distance_m`) ; `apply_balance(organism: Organism, reserves_debut: float, gain: float, depense: float, reserves_max: float) -> void`. |
| **Effets de bord** | `apply_balance` met à jour `organism.reserves` et `organism.alive`. |
| **Erreurs possibles** | Valeur non finie ; coût négatif (rejet de configuration). |
| **Invariants garantis** | Un seul bornage par cycle : `reserves = clamp(reserves_debut + gain − depense, 0, reserves_max)` (01 §6.5, T-02) ; si `reserves ≤ 0`, `alive = false` (T-03). |

**Note de nomenclature.** 01 §6.2 et §6.5 écrivent « réserves_initiales » pour la réserve de début de cycle d'un organisme, alors que `reserves_initiales` désigne aussi le paramètre de création (01 §15.1). Ce document utilise `reserves_debut` pour la première grandeur. Voir §10, point 3.

### H. SimulationEngine

| Élément | Description |
|---|---|
| **Responsabilité** | Orchestrer le cycle complet, imposer l'ordre des phases, lire l'état initial, appeler les composants dans l'ordre, assurer la cohérence des mises à jour et la cohérence du compteur de cycle. |
| **Données reçues** | `initial: SimulationState` (photographie de début de cycle, **jamais modifiée**). |
| **Données retournées** | `SimulationState` (état du cycle suivant), ou `null` si le cycle est refusé. |
| **Dépendances autorisées** | Tous les composants ci-dessus, `RandomService`, `SimulationState`. |
| **Dépendances interdites** | Contenir des formules métier (réactions, allocation, déplacement, énergie) : elles sont déléguées aux composants. |
| **Opérations** | `run_cycle(initial: SimulationState) -> SimulationState` (`null` en cas d'erreur). |
| **Effets de bord** | Construit `next` par copie profonde de `initial` (`SimulationState.duplicate_state()`), puis le retourne en cas de succès. En cas d'erreur, `null` est retourné et l'état d'entrée reste intact. |
| **Erreurs possibles** | Toute erreur d'un composant (propagée : le cycle est refusé) ; `RNG_error` (vecteur de direction invalide) ; violation d'invariant de stock. |
| **Invariants garantis** | Les lectures ont lieu sur `initial` (phases 1 à 3) ; les écritures ont lieu sur `next` (phases 4 à 13) ; `absolute_cycle` est incrémenté d'exactement 1 ; ordre des organismes : `id` croissant. |

Le cycle détaillé est décrit en section 4.

### I. RandomService

| Élément | Description |
|---|---|
| **Responsabilité** | Produire les nouvelles directions lors d'un renouvellement, selon la stratégie Option 2 (aucun état persistant). |
| **Données reçues** | `seed: int` (issue de `SimulationConfig.seed`), `organism_id: int`, `cycle: int` (cycle absolu), `context_index: int`. |
| **Données retournées** | `Vector3` : direction unitaire. `Vector3.ZERO` signale un tirage invalide (`RNG_error`). |
| **Dépendances autorisées** | Aucune autre structure. |
| **Dépendances interdites** | Conserver un état entre deux tirages (`rng_state`) ; choisir une autre stratégie. |
| **Opérations** | `draw_direction(seed: int, organism_id: int, cycle: int, context_index: int) -> Vector3`. |
| **Effets de bord** | Aucun. |
| **Erreurs possibles** | Vecteur brut nul ou non fini : **aucune** direction de remplacement, signal `RNG_error` (01 §10.2, Cas B). |
| **Invariants garantis** | Identifiant d'événement : `seed + organism_id + cycle + "direction_renewal" + context_index` (01 §12.1) ; mêmes entrées → même direction. |

**Note.** La fonction de dérivation (par exemple une fonction de hachage de l'identifiant d'événement) n'est pas fixée ici ; 01 §12 la renvoie à l'implémentation et à ses tests.

### J. SimulationState / SaveService

| Élément | Description |
|---|---|
| **Responsabilité** | Représenter un état complet, le sauvegarder et le restaurer avec les contrôles de cohérence. |
| **Données reçues** | `SimulationState` (sérialisation) ; chaîne JSON, `SubstanceRegistry`, `SimulationConfig` chargés (restauration). |
| **Données retournées** | `String` (JSON) ; `SimulationState` restauré, ou `null` avec erreur. |
| **Dépendances autorisées** | `SimulationState`, `SubstanceRegistry`, `SimulationConfig`. |
| **Dépendances interdites** | Contenir de la logique biologique. |
| **Opérations** | `to_json(state: SimulationState) -> String` ; `from_json(json: String, registry: SubstanceRegistry, cfg: SimulationConfig) -> SimulationState`. |
| **Effets de bord** | Aucun sur l'état en mémoire. |
| **Erreurs possibles** | Format inconnu ; champ obligatoire absent ; `unknown_substance` ; `invalid_cell` ; `config_mismatch` ; valeur invalide ; version incompatible (02 §8.1, §8.2). |
| **Invariants garantis** | Pas de substitution silencieuse ; valeurs restaurées revalidées ; aucun `rng_state`. |

---

## 3. Diagramme des composants

```mermaid
graph TD
    SE[SimulationEngine] --> ME[MetabolismEngine]
    SE --> RA[ResourceAllocator]
    SE --> EG[EnvironmentGrid]
    SE --> EN[EnergySystem]
    SE --> MS[MovementSystem]
    SE --> RS[RandomService]
    SE --> SV[SimulationState / SaveService]
    ME --> EG
    RA --> EG
    RV[ReactionValidator] --> REG[SubstanceRegistry]
    ME -. lecture .-> CELLS[(Cell[])]
    RA -. lecture .-> CELLS
    EG -- seul écrivain --> CELLS
```

---

## 4. Séquence d'un cycle complet (ordre canonique)

Pseudo-code en GDScript simplifié. Les appels correspondent exactement aux signatures de la section 6. `initial` n'est jamais modifié ; toutes les écritures portent sur `next`.

Accesseurs utilisés sans détail : `cfg_reactions_by_id` (dictionnaire `reaction_id → MetabolicReaction`, construit une fois à partir de `cfg.reactions` après validation), `initial.alive_organisms_sorted()` (organismes vivants, `id` croissant), `next.get_organism(id)`, `initial.duplicate_state()` (copie profonde).

```gdscript
func run_cycle(initial: SimulationState) -> SimulationState:
    var cfg: SimulationConfig = initial.config
    var next: SimulationState = initial.duplicate_state()     # copie profonde
    var alive_orgs: Array[Organism] = initial.alive_organisms_sorted()   # tri par id croissant
    var cycle: int = initial.absolute_cycle

    # Phase 1 — Lecture de l'état initial : cellule de début de cycle (avant tout déplacement)
    var cell_ids: Dictionary[int, int] = {}
    for org in alive_orgs:
        cell_ids[org.id] = EnvironmentGrid.cell_for_position(org.position, cfg.grid)

    # Phase 2 — Demandes réactionnelles complètes (lecture seule de initial.environment.cells)
    var requests: Array[ReactionRequest] = metabolism.build_requests(alive_orgs, cell_ids, initial.environment.cells, cfg_reactions_by_id)

    # Phase 3 — Allocation concurrente simultanée par (cell_id, substance_id) (lecture seule)
    var result: AllocationResult = allocator.resolve_concurrent(requests, initial.environment.cells)
    if result == null:
        return null

    # Phase 4 — Consommations et productions : une seule mise à jour par cellule
    var produced: Dictionary[int, Dictionary[int, float]] = metabolism.compute_productions(result, cfg_reactions_by_id)
    if not EnvironmentGrid.commit_reactions(next.environment.cells, result.consumed_by_cell, produced):
        return null

    # Phase 5 — Renouvellement externe, après les réactions, une fois par cycle
    if not EnvironmentGrid.apply_renewal(next.environment.cells, cfg.renewal_rates):
        return null

    # Phase 6 — Invariants de stock (finitude, non-négativité)
    if not EnvironmentGrid.verify_invariants(next.environment.cells):
        return null

    # Phases 7 à 13 — par organisme vivant au début du cycle, ordre id croissant
    for org0 in alive_orgs:
        var org: Organism = next.get_organism(org0.id)

        # Phase 7 — Énergie récupérée (issue des seules réactions allouées)
        var gain: float = metabolism.total_energy_gain(org0.id, result, cfg_reactions_by_id)

        # Phase 8 — Maintenance
        var maintenance: float = EnergySystem.maintenance_cost(cfg)

        # Phase 9 — Déplacement (position mise à jour ; coût calculé ensuite)
        var distance: float = MovementSystem.move(org, cfg)
        var displacement: float = EnergySystem.displacement_cost(cfg, distance)

        # Phase 10 — Bilan net unique des réserves, puis mortalité énergétique
        EnergySystem.apply_balance(org, org0.reserves, gain, maintenance + displacement, cfg.reserves_max)

        # Phase 11 — Historique : vivant au début du cycle
        org.cycles_lived = org0.cycles_lived + 1

        # Phase 12 — Compteur de direction : uniquement pour les organismes encore vivants
        if org.alive:
            org.direction_cycles_remaining = org0.direction_cycles_remaining - 1

        # Phase 13 — Renouvellement de direction si le compteur est épuisé
        if org.alive and org.direction_cycles_remaining <= 0:
            var direction: Vector3 = RandomService.draw_direction(cfg.seed, org.id, cycle, 0)
            if direction == Vector3.ZERO:
                return null     # RNG_error : cycle refusé
            org.direction = direction
            org.direction_cycles_remaining = cfg.direction_persistence_cycles

    next.absolute_cycle = cycle + 1
    return next
```

**Justifications de l'ordre**
- Les réactions utilisent la cellule et les stocks de début de cycle ; le déplacement intervient après (01 §11.1, T-11).
- Les produits ne sont disponibles qu'au cycle suivant : ils sont écrits en phase 4, mais aucune lecture du cycle ne les voit (01 §9.4, T-10).
- Le renouvellement est appliqué après les réactions (05 §7.3, §8.3) et ne dépend d'aucune allocation.
- `cycles_lived` et la décrémentation de la direction ne concernent que les organismes vivants au début du cycle (01 §11.1, T-13).

---

## 5. Tableau des responsabilités

| Composant | Responsabilité principale | Ne fait pas |
|-----------|--------------------------|-------------|
| SubstanceRegistry | Identifiants uniques, déclarations | Stocker des quantités |
| ReactionValidator | Validation de configuration des réactions | Calculer des avancements |
| EnvironmentGrid | Localisation, quantité exploitable, **seule écriture** des stocks | Allouer |
| MetabolismEngine | ξ_max, demandes complètes, productions, énergie gagnée | Allouer, écrire les stocks |
| ResourceAllocator | Concurrence, ξ_effectif unique, consommations | Calculer les productions ou l'énergie |
| MovementSystem | Déplacement, bornes du monde, distance | Coûts énergétiques, compteurs de direction |
| EnergySystem | Dépenses, bilan net unique, mortalité | Calculer les gains des réactions |
| RandomService | Directions de renouvellement (Option 2) | Conserver un état |
| SimulationEngine | Ordre du cycle, copie `next`, compteur de cycle | Formules métier |
| SimulationState / SaveService | Sérialisation, restauration, contrôles de cohérence | Logique biologique |

---

## 6. Signatures GDScript finales

```gdscript
# SubstanceRegistry
func register(sub: Substance) -> bool
func get_substance(substance_id: int) -> Substance
func is_declared(substance_id: int) -> bool

# ReactionValidator
func validate(reaction: MetabolicReaction) -> bool
func validate_all(reactions: Array[MetabolicReaction]) -> bool

# EnvironmentGrid (fonctions statiques)
static func cell_for_position(p: Vector3, grid: Environment) -> int
static func exploitable_quantity(stock: float) -> float
static func commit_reactions(cells: Array[Cell], consumed_by_cell: Dictionary[int, Dictionary[int, float]], produced_by_cell: Dictionary[int, Dictionary[int, float]]) -> bool
static func apply_renewal(cells: Array[Cell], renewal_rates: Dictionary[int, Dictionary[int, float]]) -> bool
static func verify_invariants(cells: Array[Cell]) -> bool

# MetabolismEngine
func compute_xi_max(reaction: MetabolicReaction, cell: Cell) -> float
func build_request(organism_id: int, reaction: MetabolicReaction, cell_id: int, cells: Array[Cell]) -> ReactionRequest
func build_requests(organisms: Array[Organism], cell_ids: Dictionary[int, int], cells: Array[Cell], reactions_by_id: Dictionary[int, MetabolicReaction]) -> Array[ReactionRequest]
func compute_productions(result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> Dictionary[int, Dictionary[int, float]]
func total_energy_gain(organism_id: int, result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> float
func energy_dissipated(allocation: ReactionAllocation, reaction: MetabolicReaction) -> float

# ResourceAllocator
func resolve_concurrent(requests: Array[ReactionRequest], cells: Array[Cell]) -> AllocationResult   # null si erreur

# MovementSystem (fonction statique)
static func move(organism: Organism, cfg: SimulationConfig) -> float

# EnergySystem (fonctions statiques)
static func maintenance_cost(cfg: SimulationConfig) -> float
static func displacement_cost(cfg: SimulationConfig, distance_m: float) -> float
static func apply_balance(organism: Organism, reserves_debut: float, gain: float, depense: float, reserves_max: float) -> void

# RandomService (fonction statique)
static func draw_direction(seed: int, organism_id: int, cycle: int, context_index: int) -> Vector3

# SimulationEngine
func run_cycle(initial: SimulationState) -> SimulationState   # null si erreur

# SimulationState / SaveService
func to_json(state: SimulationState) -> String
func from_json(json: String, registry: SubstanceRegistry, cfg: SimulationConfig) -> SimulationState   # null si refus
```

**Structures transportées** (définies dans 02 §3.8) : `ReactantDemand` (`substance_id`, `coefficient` UQS/UR, `required_quantity` UQS) ; `ReactionRequest` (`organism_id`, `reaction_id`, `cell_id`, `xi_max` UR, `reactants`) ; `ReactionAllocation` (`organism_id`, `reaction_id`, `cell_id`, `xi_effective` UR) ; `AllocationResult` (`allocations`, `consumed_by_cell` UQS).

---

## 7. Décisions résolues (rappel)

1. **Stratégie RNG** → Option 2 : génération déterministe par événement, sans état persistant. Identifiant : `seed + organism_id + cycle + event_type + context_index`.
2. **Grille 3D** → confirmée ; `grid_origin = world_min` ; stocks partagés par les organismes d'une même cellule ; aucun partage entre cellules.
3. **Seuils de tolérance** → par domaine, centralisés dans `EnvironmentGrid.exploitable_quantity` ; valeurs à fixer à l'implémentation (§10).
4. **Renouvellement** → `renewal_rates[cell_id][substance_id]` en UQS/cycle, appliqué une fois par cycle, sans multiplication par `cycle_duration` (05 §7.3) ; appliqué après les réactions.
5. **Allocation** → simultanée, par couple `(cell_id, substance_id)`, facteur commun par couple, un seul `xi_effective` par réaction (05 §6). Aucune allocation séquentielle, aucune priorité par identifiant.
6. **Responsabilités** → `MetabolismEngine` évalue, construit les demandes, interprète ; `ResourceAllocator` résout et consomme ; `EnvironmentGrid` seul écrit ; `SimulationEngine` orchestre. Aucune méthode `allocate()` n'existe.
7. **Version du format de sauvegarde** → 1.

---

## 8. Audit des contrats (vérification par relecture)

Ces vérifications ont été faites par relecture croisée des signatures, du pseudo-code et des documents 01 et 05. Aucun code n'existe encore : aucun test n'a été exécuté.

| # | Critère | Résultat | Justification |
|---|---------|----------|---------------|
| 1 | Champs de configuration déclarés et cohérents | Vérifié | `grid`, `reactions`, `initial_stocks`, `renewal_rates` : mêmes noms dans 02 §1, §3.6, §4, §5.1 et 03 (02 §3.6). |
| 2 | Stocks initiaux distincts des stocks courants | Vérifié | `initial_stocks` n'apparaît dans aucune signature de la section 6 ; le cycle lit `cells` (phases 1 à 3). |
| 3 | Renouvellement en UQS/cycle, appliqué une fois | Vérifié | `apply_renewal(cells, renewal_rates)` en phase 5, sans facteur `cycle_duration` dans les signatures, le pseudo-code ni les exemples (le mot n'apparaît que dans les notes qui interdisent ce facteur). |
| 4 | Demandes = réactions complètes | Vérifié | `ReactionRequest` porte `xi_max` et **tous** les réactifs (`ReactantDemand`). |
| 5 | Un seul avancement effectif par réaction | Vérifié | `ReactionAllocation.xi_effective` est un champ unique ; `min_s` calculé une fois par réaction (E, étape 4). |
| 6 | Consommations cohérentes avec cet avancement | Vérifié | `C(r,s) = xi_effective(r) × a(r,s)` ; seul `ResourceAllocator` calcule les consommations. |
| 7 | Allocation par couple `(cell_id, substance_id)` | Vérifié | `D(c,s)`, `Q(c,s)`, `f(c,s)` ; les stocks de deux cellules ne sont jamais agrégés (exemple §9.3). |
| 8 | Indépendance à l'ordre d'entrée | Vérifié (arithmétique exacte) ; ordre de sommation fixé en flottant | Démonstration en E ; exemple §9.4. Le résultat bit à bit n'est pas promis (01 §9.3). |
| 9 | Aucun identifiant comme priorité | Vérifié | Aucune comparaison d'identifiant dans `f` ni `xi_effective` ; le tri ne sert qu'aux sommations et à l'affichage. |
| 10 | Responsabilités sans chevauchement | Vérifié | §5. Suppression de la duplication : `allocate()` (MetabolismEngine et ResourceAllocator), calcul énergétique dans EnergySystem, décrément de direction dans MovementSystem. |
| 11 | Signatures = appels du pseudo-code | Vérifié | Chaque appel de la section 4 correspond à une signature de la section 6 (nombre et types d'arguments). |
| 12 | Compatibilité avec 01 et 05 | Vérifié, avec réserves (§10) | Voir §9 : exemples 01 §9.3 et 05 §6.8 reproduits. Un point de conflit existant entre 01 et 05 est signalé (§10, point 2). |
| 13 | Aucune nouvelle contradiction | Vérifié, avec réserves | Les contradictions 01/05 et 01 (nomenclature des réserves) sont **pré-existantes** et signalées, non masquées. |

---

## 9. Exemples numériques

Ces exemples illustrent les règles de 05 et 01. Ils n'introduisent aucune règle nouvelle.

### 9.1 Compatibilité avec 01 §9.3 (réactifs limitants et cofacteur)

Réaction `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O` ; cellule : glucose = 10, O2 = 24 ; organismes A et B ; `limite_debit = 10`.

- `xi_max(A) = xi_max(B) = min(10, 10/1, 24/6) = 4`.
- `required_quantity` : glucose 4 par organisme (D = 8) ; O2 24 par organisme (D = 48).
- `f(glucose) = 1` (8 ≤ 10) ; `f(O2) = 24/48 = 0,5`.
- `ξ_alloué(O2) = 4 × 0,5 = 2` ; `ξ_alloué(glucose) = 4`.
- `xi_effective(A) = xi_effective(B) = min(4, 2) = 2`.
- `C_total(glucose) = 2 × 1 × 2 = 4` → stock 6 ; `C_total(O2) = 2 × 6 × 2 = 24` → stock 0.

Résultat identique à 01 §9.3 (`Q_final(g) = 6`, `Q_final(o) = 0`).

### 9.2 Compatibilité avec 05 §6.8 (plusieurs réactions, plusieurs réactifs)

Stock : A = 10, B = 6, C = 4. R1 : A (coefficient 1), B (coefficient 2), `xi_max = 4`. R2 : B (coefficient 1), C (coefficient 3), `xi_max = 3`.

- Demandes : R1 → A = 4, B = 8 ; R2 → B = 3, C = 9.
- `D(A) = 4 ≤ 10` → f = 1 ; `D(B) = 11 > 6` → f = 6/11 ; `D(C) = 9 > 4` → f = 4/9.
- `xi_effective(R1) = min(4 × 1, 4 × 6/11) = 24/11` ; `xi_effective(R2) = min(3 × 6/11, 3 × 4/9) = 4/3`.
- `C_total(A) = 24/11` ; `C_total(B) = 2 × 24/11 + 4/3 = 188/33` ; `C_total(C) = 3 × 4/3 = 4`.

Résultat identique à 05 §6.8 (A restant ≈ 7,818 ; B restant = 10/33 ; C restant = 0).

### 9.3 Deux cellules : pas de partage artificiel

Cellule 1 : glucose = 10, organisme A. Cellule 2 : glucose = 10, organisme B. Réaction `glucose → 2 lactate`, `limite_debit = 10`.

- Par cellule : `xi_max = 10`, demande = 10, `D = 10 ≤ Q = 10` → f = 1 ; `xi_effective = 10` pour A et pour B. Consommation : 10 dans chaque cellule.
- Si les deux demandes étaient agrégées à tort : `D = 20 > 10` → f = 0,5 ; `xi_effective = 5`. Ce cas est **interdit** par le contrat (agrégation par `(cell_id, substance_id)`).

### 9.4 Indépendance à l'ordre

Reprendre l'exemple 9.2 en présentant les demandes dans l'ordre inverse (`R2` puis `R1`, avec B puis A dans les réactifs).

- `D(A) = 4`, `D(B) = 3 + 8 = 11`, `D(C) = 9` : mêmes valeurs, car chaque agrégat est une somme sur le même ensemble.
- `f(B) = 6/11`, `f(C) = 4/9`, `f(A) = 1` : identiques.
- `xi_effective(R1) = 24/11`, `xi_effective(R2) = 4/3` : identiques.

Le tri canonique (`cell_id`, `organism_id`, `reaction_id`) fixe l'ordre des sommes ; le résultat mathématique est donc le même pour les deux ordres. Un traitement séquentiel (servir R1 puis R2 avec le stock restant) donnerait un autre résultat ; il est exclu.

---

## 10. Points non résolus et décisions requises

1. **Seuils de tolérance (bloquant pour l'implémentation de `exploitable_quantity` et des tests de seuil).** 01 §9.3 exige une politique par domaine sans fixer de valeur. Les seuils, ainsi que la convention pour une quantité égale au seuil, doivent être décidés avant implémentation. Ils conditionnent aussi le contrôle `C_total ≤ Q` et `stock ≥ 0` : un dépassement d'arrondi peut être signalé comme erreur si aucune tolérance n'est définie.
2. **Convention `D = 0` : contradiction entre 01 et 05 (pré-existante).** 01 §9.3 (étape 4) pose `f_s = 0` si `D_s = 0` ; 05 §6.3 pose `f(s) = 1` par convention. Les deux conventions donnent **le même résultat** : aucune demande positive ne porte sur `s`, donc `ξ_alloué = 0` quelle que soit la valeur de `f`. Ce document ne tranche pas (il ne peut pas modifier 01 ni 05) ; il évite de dépendre de la valeur. Une harmonisation dans 01 ou 05 est recommandée.
3. **Nomenclature des réserves (pré-existante dans 01).** 01 §6.2 et §6.5 utilisent « réserves_initiales » pour la réserve de début de cycle, nom identique au paramètre de création (01 §15.1). Ce document utilise `reserves_debut`. Une clarification dans 01 est recommandée.
4. **Convention `cell_id` (nouvelle, à valider).** La formule `cell_id = x + grid_dims.x · (y + grid_dims.y · z)` est proposée dans 02 §5.5. Elle est compatible avec 01 §9.1 et 05 §3 mais n'y figure pas explicitement.
5. **Registre dans la sauvegarde (à décider).** Le JSON v1 (02 §8) ne contient pas le registre des substances. La restauration dépend donc d'un registre chargé séparément, et refuse tout identifiant inconnu (02 §8.2). Décider si le registre doit être sauvegardé.
6. **Autorité des stocks initiaux et des taux sauvegardés (à décider).** 02 §7.2 place la configuration statique dans des ressources Godot ; 05 §9 demande que la sauvegarde contienne `initial_stocks` et `renewal_rates`. Ce document (02 §8.2) impose une égalité entre le JSON et la configuration chargée. Confirmer cette règle.
7. **Géométrie et cellules dans la configuration (à décider).** `SimulationConfig.grid` est typé `Environment`, qui contient aussi `cells`. Il est conservé vide dans la configuration. Un type de géométrie distinct éviterait cette ambiguïté ; il n'a pas été ajouté pour limiter le périmètre.
8. **Dérivation des directions RNG.** La fonction de dérivation de `draw_direction` reste à documenter à l'implémentation (01 §12).
9. **Cohérence de la chaîne d'erreur.** Les erreurs sont signalées par `null`, `false` et `push_error`, faute de mécanisme d'exception en GDScript. Le mécanisme exact de remontée (signal ou retour) reste à choisir à l'implémentation.

---

## 11. Conformité M0 / M1

- Pas de Node par organisme ✅
- Simulation indépendante du rendu ✅
- Déterminisme : ordre canonique pour les sommations, graine explicite, aucun état RNG persistant ✅
- Typage strict GDScript (types de paramètres et retours) ✅
- Aucune base de données externe ✅
- Pas de génome, mutation ni reproduction en M1 ✅
- Invariants explicites (stocks, réserves, direction) ✅
- Erreurs signalées, jamais corrigées silencieusement (aucun clamp de stock) ✅
- Une seule implémentation de la quantité exploitable, une seule écriture des stocks ✅

**Statut** : document corrigé, **non validé**. Il est prêt pour revue humaine, avec les points de la section 10 à trancher.
