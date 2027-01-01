# AIMERGENT — Mission M1 : Interfaces minimales entre composants

**Date** : 2026-12-28 (conception initiale : 2026-12-24)
**Auteur** : OpenCode
**Statut** : HARMONISÉ — revue finale M1 (2026-12-28) : décisions humaines A à D intégrées. La validation finale appartient à l'utilisateur.
**Statut de validation (2026-12-30)** : synchronisation documentaire float64 effectuée ; relecture intégrale effectuée ; validation humaine en attente ; implémentation du contrat numérique non réalisée.
**Synchronisation `commit_reactions` (2027-01-01)** : contrat CR-01 à CR-17 intégré (§2.C, contrat amont de `compute_productions` en §2.D) à partir des arbitrages explicites de l'utilisateur. Ni `commit_reactions` ni `compute_productions` ne sont implémentés. Valeur de retour `OK(n)` / `OK_EMPTY` fixée par la décision D1 (§2.C). Validation humaine de l'ensemble du contrat non accordée.
**Références impératives** : `01-organisme-unicellulaire.md` (V2.5.2, validé), `05-sources-substances-environnement.md` (V2.6.0, validé). En cas de contradiction, 01 et 05 prévalent. Les structures de données sont définies dans `02-modele-donnees-et-persistance.md` (§3.6 à §3.9, §5.5, §8).

---

## 1. Objectif

Définir les contrats techniques minimaux entre les composants du moteur M1, permettant de coder chaque module indépendamment, sans couplage inutile et sans ambiguïté sur les responsabilités.

Ce document ne contient **pas** de code d'implémentation. Il expose les signatures, responsabilités, données entrantes et sortantes, invariants, erreurs possibles et l'ordre du cycle. Les signatures sont données en GDScript 4.x typé ; le pseudo-code de la section 4 n'utilise que les signatures de la section 6.

---

### 1.1 Convention de retour (sujet D)

GDScript 4.x n'offre pas de type `Result` générique. Toute opération susceptible d'échouer retourne un `OpResult` (02 §3.9), enveloppe minimale et non un framework d'erreurs.

| Statut | Signification |
|---|---|
| `OK` | Succès ; `value` contient le résultat, lu vers le type documenté par l'opération. |
| `OK_EMPTY` | Succès prévu sans résultat (ex. écriture réussie, allocation vide). |
| `ERROR` | Échec ; `error_category` et `error_context` sont renseignés. |

Catégories : `INVALID_VALUE`, `MISSING_FIELD`, `INVALID_TYPE`, `UNKNOWN_SUBSTANCE`, `INVALID_CELL`, `INVALID_REQUEST`, `NUMERIC_OVERFLOW`, `INVARIANT_VIOLATION`, `RNG_INVALID`, `FORMAT_UNKNOWN`, `FORMAT_INCOMPATIBLE`, `INVALID_CONFIG`.

Règles :
1. Un `ERROR` n'est **jamais** converti en valeur par défaut (ni `0.0`, ni `null` implicite, ni vecteur `Vec3d` nul).
2. Les fonctions de **calcul** sont pures : elles lisent leurs arguments et ne modifient rien.
3. Les fonctions de **mutation** (`commit_reactions`, `apply_renewal`, `move`) ne modifient que l'état `next` construit par `run_cycle`. `compute_balance` est pur (D10) ; `run_cycle` applique son résultat à `next` (phase 10). Les mutations ne sont jamais réalisées sur `initial`.
4. Propagation : un appelant qui reçoit `ERROR` le retourne tel quel (`if r.status == ERROR: return r`). Notation de cette spécification : `try(r)` désigne ce motif ; il est à expliciter en GDScript.
5. `run_cycle` : si une phase échoue, `next` est abandonné. `initial` reste intact. Aucun état partiellement modifié n'est exposé. **Décision humaine B** : l'erreur est propagée au `SimulationEngine` avec sa catégorie et son contexte ; **aucune poursuite en mode dégradé** n'est autorisée.
6. Les requêtes (`get_substance`, `is_declared`) ne sont pas des opérations : elles retournent directement une valeur, `null` ou `bool`, que l'appelant doit contrôler.
7. **Décision humaine D** : `cell_id = x + grid_dims.x · (y + grid_dims.y · z)`. Cette convention est la seule utilisée (02 §5.5).

### 1.2 Unités et grandeurs (sujet C ; conforme à 01 et 05)

| Grandeur | Champ | Unité | Note |
|---|---|---|---|
| Avancement réactionnel | `xi_max`, `xi_effective` | UR/cycle | Nombre d'unités de réaction réalisées pendant le cycle. |
| Coefficient stœchiométrique | `coefficient` | UQS/UR | a(r,s) ; strictement positif. |
| Demande de substance | `required_quantity` | UQS/cycle | d = xi_max × a : quantité de substance nécessaire pour l'avancement demandé pendant le cycle. Ce n'est pas un avancement. |
| Consommation et production effectives | `consumed_by_cell`, `produced_by_cell` | UQS | C = xi_effective × a ; P = xi_effective × coefficient produit. |
| Stock comptable | `Cell.substances` (`stock_real`) | UQS | Quantité réellement présente ; finie, ≥ 0. |
| Stock exploitable | `StockReading.exploitable` | UQS | Quantité retenue par le calcul d'avancement et par l'allocateur. |
| Stock neutralisé | `StockReading.neutralized` | UQS | Quantité présente mais non prise en compte pendant le cycle. |
| Renouvellement | `renewal_rates` | UQS/cycle | Quantité ajoutée une fois par cycle, après les réactions. Aucun facteur de durée. |

Un cycle est l'unité de temps des taux. Ce contrat ne comporte aucun débit physique (UQS/s) : aucune conversion par `dt` ou `cycle_duration` n'est donc définie ni nécessaire pour les substances. Le pas `dt` n'intervient que dans les énergies de maintenance et de déplacement (01 §6.3).

## 2. Composants et contrats

Signatures : voir §6, source unique. Chaque composant renvoie à ces signatures sans les redéfinir.

### A. SubstanceRegistry

| Élément | Description |
|---|---|
| **Responsabilité** | Enregistrer les substances, garantir l'unicité des identifiants, fournir les définitions. |
| **Données reçues** | `Substance` : `id: int` (désigné `substance_id` dans les dictionnaires et les demandes), `name: String`, `formula: String`, `unit: String` (valeur `"UQS"`). Le registre est initialisé depuis `SimulationConfig.substances` (02 §3.6). |
| **Données retournées** | `OpResult` pour `register` ; requêtes `get_substance` (`Substance` ou `null`) et `is_declared` (`bool`). |
| **Dépendances autorisées** | Aucune autre structure. |
| **Dépendances interdites** | Stocker les quantités environnementales. |
| **Opérations** | `register`, requêtes `get_substance` et `is_declared`. |
| **Erreurs possibles** | `INVALID_VALUE` (identifiant négatif) ; `INVALID_CONFIG` (identifiant dupliqué). |
| **Invariants garantis** | Chaque `substance_id` est unique. `is_declared` est le seul moyen de vérifier une référence. |

### B. ReactionValidator

| Élément | Description |
|---|---|
| **Responsabilité** | Valider la configuration des réactions avant toute exécution (01 §5.1, T-17, T-19). |
| **Données reçues** | `MetabolicReaction` ; ensemble des réactions de la configuration. |
| **Données retournées** | `OpResult` (`OK_EMPTY` si valide). |
| **Dépendances autorisées** | `SubstanceRegistry` (requêtes). |
| **Dépendances interdites** | Calculer des avancements, des demandes ou des énergies. |
| **Opérations** | `validate`, `validate_all` (unicité des `reaction_id`, références déclarées). |
| **Erreurs possibles** | `INVALID_CONFIG` (aucun réactif ou produit, coefficient ≤ 0, doublon intra-liste, soldes nets nuls avec énergie > 0, ΔG incohérent avec T-17, `conditions` non vide, `energie_attribuee_par_UR < 0`) ; `INVALID_VALUE` (valeur non finie) ; `UNKNOWN_SUBSTANCE`. |
| **Invariants garantis** | Une réaction validée a au moins un réactif et un produit, des coefficients strictement positifs et des références déclarées. |

### C. EnvironmentGrid

| Élément | Description |
|---|---|
| **Responsabilité** | Localiser les positions, lire les stocks par la politique de tolérance, et être le **seul** composant qui écrit `Cell.substances`. |
| **Données reçues** | `grid: AquaticEnvironment` (géométrie ; nommée ainsi car `Environment` est une classe native de Godot 4), `cells: Array[Cell]` (index = `cell_id`, 02 §5.5), `consumed_by_cell` et `produced_by_cell` (dictionnaires **déjà agrégés** par cellule et substance, CR-02 à CR-05), `renewal_rates`. |
| **Données retournées** | `OpResult` : `int` (`cell_for_position`) ; `StockReading` (`read_stock`) ; `commit_reactions` : `OpResult.ok(n)` si au moins un couple est modifié, `OpResult.ok_empty()` sinon ; `validate_geometry`, `apply_renewal`, `verify_invariants` : `OK_EMPTY`. |
| **Dépendances autorisées** | `AquaticEnvironment` (géométrie), `Cell`. Les identifiants de substances et de cellules sont validés **avant** le cycle (configuration et restauration, 02 §6.1 et §8.2). |
| **Dépendances interdites** | Conserver les produits comme disponibles dans le même cycle ; calculer des allocations ; appliquer un seuil propre. |
| **Opérations** | Toutes statiques (aucun état interne) : `cell_for_position`, `read_stock`, `commit_reactions`, `apply_renewal`, `verify_invariants` (§6). |
| **Effets de bord** | `commit_reactions` et `apply_renewal` ne modifient que les cellules de `next` ; calcul complet des nouvelles valeurs, validation, puis écriture. En cas d'erreur, aucune cellule n'est modifiée. |
| **Erreurs possibles** | `INVALID_VALUE` (position non finie ; argument de `read_stock` négatif, NaN ou ±∞ ; taux de renouvellement négatif, NaN ou ±∞ dans `apply_renewal`) ; `INVALID_CELL` ; `INVALID_TYPE` (clé ou valeur de mauvais type dans `apply_renewal`) ; `NUMERIC_OVERFLOW` (résultat final de `commit_reactions` ou débordement de `apply_renewal` non fini, CR-14) ; `INVARIANT_VIOLATION` (stock initial invalide ; consommation, production, consommation supérieure au stock, valeur non finie dans les dictionnaires de `commit_reactions`, CR-11, CR-12, CR-15 ; stock final négatif). Jamais de clamp (CR-16). |
| **Invariants garantis** | Stock comptable fini et ≥ 0 ; absence de clé = 0 UQS ; `StockReading` : `stock_real = exploitable + neutralized`, `0 ≤ exploitable ≤ stock_real`. |

#### Contrat de `commit_reactions` (CR-01 à CR-17, synchronisé 2027-01-01)

Orientation A (CR-01) : agrégation par cellule et substance, vérification stricte, puis une seule soustraction par couple, calcul complet avant écriture, application atomique.

**Entrées (CR-02, CR-03, CR-04, CR-05).** `cells` (état `next`, avant renouvellement) ; `consumed_by_cell` (`cell_id → substance_id → C_total`, produit par `ResourceAllocator`) ; `produced_by_cell` (`cell_id → substance_id → P_total`, produit par `MetabolismEngine.compute_productions`). Les deux dictionnaires sont déjà agrégés. `commit_reactions` ne reçoit ni allocations individuelles, ni réactions, ni coefficients ; elle ne recalcule aucun flux et **ne réagrège rien** (CR-05). Toute somme de consommations ou de productions en amont est faite une seule fois, dans l'ordre canonique.

**Préconditions.**
- Aucune cellule nulle dans `cells` ; aucun `cell_id` de `consumed_by_cell` ou `produced_by_cell` hors de `cells`.
- Clés de substance entières ≥ 1 ; valeurs flottantes finies et ≥ 0 (une valeur négative ou non finie est une violation d'invariant, CR-12 et CR-15).
- Stock initial de chaque cellule touchée fini et ≥ 0 (`stock_real`, τ = 0).

**Calcul (CR-07, CR-08, CR-09, CR-06).**
- Parcourir l'**union** des clés de `consumed_by_cell` et `produced_by_cell` ; une quantité absente vaut `0`.
- Pour chaque couple `(c, s)` : `C = consumed(c,s)` ; `P = produced(c,s)` ; `Q = stock_real(c,s)`.
- Vérifier `C ≤ Q` en comparaison exacte float64 : l'égalité est acceptée ; un dépassement, même d'un ULP, est refusé (CR-11). Aucun epsilon.
- Calculer `Q_final = (Q − C) + P`, dans cet ordre exact. Contrôler la finitude de `Q − C` et de `Q_final` ; un résultat non fini donne `NUMERIC_OVERFLOW` (CR-14).
- Un produit `P` ne peut pas financer une consommation du même cycle : la vérification porte sur `Q` initial, pas sur `Q + P`. Une substance consommée et produite dans le même cycle est donc traitée par une seule clé, une seule mise à jour.
- Contrôle défensif : `Q_final < 0` est une violation d'invariant (`INVARIANT_VIOLATION`). Il ne doit pas survenir si `C ≤ Q` et `P ≥ 0` (dérivation : l'arrondi IEEE 754 au plus proche est monotone, donc `fl(Q − C) ≥ 0` dès que `Q ≥ C`, et l'ajout de `P ≥ 0` ne peut pas la rendre négative). Cette dérivation doit être vérifiée par les tests (04 §5.3.G).
- Aucun clamp, aucune tolérance, aucune correction silencieuse (CR-16).

**Application (CR-10).**
1. Validation complète de toutes les entrées et de toutes les cellules touchées.
2. Préparation de toutes les valeurs finales dans des dictionnaires temporaires.
3. Écriture de toutes les cellules touchées, une seule fois, uniquement si les étapes 1 et 2 ont réussi.
Le modèle est celui de `apply_renewal`. Aucune primitive d'écriture unitaire n'est introduite. En cas d'erreur, aucune cellule n'est modifiée.

**Résultat (CR-17).**
**Valeur de retour (décision D1 validée par l'utilisateur, 2027-01-01).**
- `OK` : au moins un couple est effectivement modifié. Retour : `OpResult.ok(n)`, où `n` est un entier égal au nombre de couples distincts `(cell_id, substance_id)` dont la valeur finale du stock diffère exactement de sa valeur initiale.
- `OK_EMPTY` : zéro couple effectivement modifié. Retour : `OpResult.ok_empty()`. `OpResult.ok()` sans valeur n'est jamais utilisé, car il exige une valeur non nulle.

**Définition de « effectivement modifié » (D1).**
- Comparaison exacte des valeurs float64 ; aucune tolérance.
- Une clé absente est interprétée comme un stock nul. Si son stock final reste nul, elle n'est pas créée et n'est pas comptée.
- Une clé existante n'est pas comptée si sa valeur finale est identique à sa valeur initiale.
- Plusieurs modifications d'une même cellule comptent séparément si elles concernent des substances différentes ; une même substance présente dans plusieurs cellules compte séparément par cellule.
- Le nombre ne compte ni les organismes, ni les réactions, ni les flux : seulement les couples distincts effectivement modifiés.

**Erreurs (§2.C, ligne « Erreurs possibles »).**
| Cas | Catégorie |
|---|---|
| Consommation supérieure au stock (`C > Q`) | `INVARIANT_VIOLATION` (CR-11) |
| Consommation ou production négative dans un dictionnaire interne | `INVARIANT_VIOLATION` (CR-12) |
| Valeur non finie dans un dictionnaire interne | `INVARIANT_VIOLATION` (CR-15) |
| Stock initial invalide (négatif, NaN, ±∞) | `INVARIANT_VIOLATION` (05 §5 ; précédent de `apply_renewal`) |
| Débordement de `(Q − C) + P` ou de tout intermédiaire | `NUMERIC_OVERFLOW` (CR-14) |
| Cellule nulle ou `cell_id` hors plage | `INVALID_CELL` |
| Clé ou valeur de type incorrect | `INVALID_TYPE` |
| Réaction inconnue | Non détectée ici : `INVALID_CONFIG`, détectée en amont par `compute_productions` ou `total_energy_gain` (CR-13) |

**Cellule de début de cycle.** `cell_for_position` est calculé à partir de la position **avant** le déplacement du cycle (01 §9.1, §11.1 étape 2 ; T-11).

**Lecture de stock et traçabilité (sujet A).** `read_stock(stock)` est l'**unique** implémentation de la politique de tolérance (01 §9.3). Elle est pure et retourne un `StockReading` :
- `stock_real` : la quantité comptable reçue, sans modification ;
- `exploitable` : la quantité utilisée par le calcul d'avancement (MetabolismEngine) **et** par l'allocation (ResourceAllocator) ;
- `neutralized` : la quantité présente mais non prise en compte pendant le cycle.

**Décision τ-01 (2026-12-30, ADR-0002)** : en M1, `τ = 0`. Toute quantité strictement positive, finie et valide est exploitable (`exploitable = stock_real`, `neutralized = 0`). Un stock nul donne `exploitable = 0`, `neutralized = 0`. Un stock négatif est une violation d'invariant, jamais corrigée silencieusement. La neutralisation des petites quantités positives est **désactivée en M1** : `neutralized` vaut donc `0` pour tout stock. Aucune quantité positive n'est ignorée par application d'un seuil.

Les règles de neutralisation binaire de 01 §9.3 et T-07/T-14 (`exploitable = 0`, `neutralized = stock_real` sous le seuil) ne s'appliquent qu'à un éventuel seuil `τ > 0` futur, non décidé. Aucune neutralisation partielle n'est définie dans les documents de référence, et ce document n'en invente pas.

Propriétés garanties :
- une quantité neutralisée reste dans `stock_real` ; elle n'est ni consommée, ni produite, ni supprimée ;
- elle n'entre dans aucune demande réactionnelle (les demandes sont calculées avec `exploitable`) ;
- `read_stock` ne modifie aucun stock et ne cumule rien : la neutralisation est recalculée à chaque cycle à partir du stock courant (01 §9.3, T-14) ;
- le bilan matière de `commit_reactions` utilise `stock_real`, les consommations et les productions effectives (ξ > 0).

**Écarts d'implémentation (Implémentation 03, à valider)** :
1. **Nom de classe** : `AquaticEnvironment` au lieu de `Environment`, car `Environment` est une classe native de Godot 4 (02 §3.5). Ce nom est celui de l'implémentation actuelle (`src/data/aquatic_environment.gd`).
2. **Collections imbriquées (contrainte Godot 4.8)** : Godot 4.8 refuse `Dictionary[int, Dictionary[int, float]]` (erreur de parse « Nested typed collections are not supported »). Le conteneur externe reste typé ; le dictionnaire interne est `Dictionary` non typé, et chaque clé et valeur est vérifiée à l'exécution (`int` ≥ 1, `float` fini ≥ 0). Le pseudo-code de §4 et les signatures de §6 suivent cette règle.
3. **`validate_geometry`** : fonction ajoutée pour porter les contrôles de géométrie de 01 §9.1 (T-18) ; elle est appelée par `cell_for_position`.
4. **Débordements (état historique de l'implémentation float32, non migrée)** : `dims × cell_size` et `grid_origin + dims × cell_size` sont calculés en float64 par composante. Le contrat cible (01 §9.0) est float64 partout, sans conversion vers `Vector3` ; cette précaution devient alors sans objet.
5. **Statut** : `read_stock` est implémenté (M-A, `origin/main`) et n'est plus bloqué par un seuil non fixé (τ = 0, décision τ-01). `commit_reactions` : contrat synchronisé (CR-01 à CR-17, ci-dessus), non implémenté. Le blocage par une tolérance sur `stock_final ≥ 0` n'existe plus : la comparaison est exacte et aucun clamp n'est appliqué (CR-06, CR-16). `C_total ≤ Q` est garanti par le recalage de §2.E (décision M-B.2). L'allocation (`ResourceAllocator`) est implémentée ; `compute_productions` ne l'est pas et bloque l'implémentation de `commit_reactions` de bout en bout.
6. **Règle d'origine (arbitrage A3)** : `grid_origin == world_min`, égalité stricte des trois composantes en float64, sans tolérance. 01 §9.1 et 02 §4 sont alignés sur cette convention. La relation `grid_origin ≤ world_min` n'est plus admise.
7. **Cellule nulle et stocks invalides (correction A et mission finale #03)** : `apply_renewal` refuse toute cellule nulle ciblée par `renewal_rates` avec `INVALID_CELL`, avant toute écriture. Un stock existant négatif, NaN ou infini est refusé avec `INVARIANT_VIOLATION` et n'est ni additionné ni réécrit. Un identifiant ou un taux de mauvais type donne `INVALID_TYPE`. Aucune cellule n'est modifiée en cas d'erreur.
8. **Couverture (état historique de l'implémentation float32)** : le code actuel compare la couverture en float64 à la composante float32 stockée de `world_max`. Ce comportement est l'état actuel du code non encore migré. Le contrat cible est la comparaison stricte des valeurs float64 représentées, sans tolérance (01 §9.0, D4) ; le point 15 du suivi est tranché pour le contrat cible par D4.
9. **Paramètres nuls typés** : refusés par le moteur Godot 4.8 avant l'appel, sans `OpResult` (M1_In_Progress, point 16). Décision requise pour un contrat non typé.

### D. MetabolismEngine

| Élément | Description |
|---|---|
| **Responsabilité** | Évaluer les réactions candidates (ξ_max), construire les demandes réactionnelles complètes, puis interpréter les avancements accordés : productions et énergie. |
| **Données reçues** | `organisms`, `cell_ids` (organisme → cellule de début de cycle), `cells` (lecture seule), `reactions_by_id`, `AllocationResult`. |
| **Données retournées** | `OpResult` : `ReactionRequest` (`build_request`), `Array[ReactionRequest]` (`build_requests`), `Dictionary` des productions (`compute_productions`), `float` d'énergie. |
| **Dépendances autorisées** | `EnvironmentGrid.read_stock`, `MetabolicReaction`, `Organism`, `Cell` (lecture), `ReactionRequest`, `AllocationResult`. |
| **Dépendances interdites** | Résoudre la concurrence ou allouer (rôle de `ResourceAllocator`) ; écrire les stocks ; lire `initial_stocks`. |
| **Opérations** | `compute_xi_max`, `build_request`, `build_requests`, `compute_productions`, `total_energy_gain`, `energy_dissipated` (§6). |
| **Erreurs possibles** | `INVALID_CONFIG` (réaction sans produit) ; `NUMERIC_OVERFLOW` ; `INVALID_CELL` (cellule nulle ; `cell_id` hors plage lors du lookup) ; `INVALID_VALUE` (xi_max négatif ou non fini ; coefficient non fini) ; `INVALID_CONFIG` (coefficient ≤ 0 ; identifiant de substance < 1 dans la réaction). Aucun clamp. Catégories des calculs énergétiques : voir « Décisions D8 et D9 » ci-dessous. |
| **Invariants garantis** | `xi_max = 0` si `limite_debit = 0` ou si un réactif a une quantité exploitable nulle ; `required_quantity` est un champ informatif égal à `xi_max × coefficient` (02 §3.8) qui n'est jamais utilisé par l'allocateur. |

**Calcul de ξ_max** (05 §6.2) : pour chaque réactif `s`, `Q(s) = read_stock(cell.substances[s]).exploitable` (0 si la clé est absente). Si `limite_debit ≤ 0`, `xi_max = 0`. Sinon `xi_max = min(limite_debit, min_s Q(s) / a(s))`.

**Énergie** (01 §6.2, §6.6.4) : `gain = xi_effective × energie_attribuee_par_UR × fraction_recuperee` ; `dissipée = xi_effective × energie_attribuee_par_UR × (1 − fraction_recuperee)`. La dissipation n'est pas stockée.

**Décision D8 — génération des demandes et agrégation énergétique.**
- `build_requests` génère, pour chaque organisme vivant, des demandes **uniquement** pour sa cellule de début de cycle (`cell_ids`, 01 §9.1, §11.1). Un même organisme ne peut pas produire de demandes réparties sur plusieurs cellules.
- `total_energy_gain(organism_id, result, reactions_by_id)` agrège les allocations de `result` appartenant à `organism_id`. Chaque triplet `(organism_id, reaction_id, cell_id)` étant unique (validation de `ResourceAllocator`), l'agrégation ne provoque aucun double comptage.
- Ces deux responsabilités sont distinctes : la contrainte porte sur la génération des demandes ; l'agrégation porte sur des allocations déjà produites.

**Décision D9 — catégories d'erreur de `total_energy_gain` et `energy_dissipated`.** `AllocationResult` est traité comme un résultat interne de confiance, produit par `ResourceAllocator`.

| Situation | Catégorie |
|---|---|
| Argument de fonction mal formé ou incohérent avec un autre argument fourni (ex. `result` nul, `organism_id` non entier ou < 1 ; `reaction.reaction_id` différent de `allocation.reaction_id` dans `energy_dissipated`) | `INVALID_REQUEST` |
| Valeur numérique invalide fournie à la frontière fonctionnelle, hors résultat d'allocation (ex. scalaire non fini fourni directement) | `INVALID_VALUE` |
| Réaction référencée introuvable dans `reactions_by_id`, ou paramètre énergétique absent/invalide | `INVALID_CONFIG` |
| Produit, somme ou autre intermédiaire arithmétique non fini résultant d'un débordement pendant le calcul | `NUMERIC_OVERFLOW` (D6) |
| Incohérence interne d'un `AllocationResult` : `xi_effective` négatif ou non fini, organisme inexistant, invariant attendu violé | `INVARIANT_VIOLATION` |

**Précisions arbitrées (validées par le propriétaire).**
- `xi_effective < 0` dans un `AllocationResult` → `INVARIANT_VIOLATION`, jamais `INVALID_VALUE`.
- `xi_effective` non fini dans un `AllocationResult` → `INVARIANT_VIOLATION`. `AllocationResult` est un résultat interne de confiance : une valeur négative ou non finie révèle une violation de ses invariants, et non une valeur externe invalide.
- `allocation.reaction_id` différent de l'identifiant de `reaction` dans `energy_dissipated(allocation, reaction)` → `INVALID_REQUEST`. L'allocation peut être interne et cohérente ; l'appelant fournit une combinaison d'arguments invalide. Cette classification ne crée aucune nouvelle catégorie.

Ces trois cas ne sont plus ouverts. Une allocation interne incohérente n'est jamais requalifiée en erreur de requête ni en valeur invalide.

Les fonctions vérifient, avant tout calcul, les invariants dont elles dépendent (D9). Aucune donnée n'est saturée ni convertie en valeur de remplacement.

**Contrat amont de `compute_productions` (CR-04, CR-13, CR-14).** Non implémenté : ce contrat fixe ce que `commit_reactions` reçoit.
- Entrées : `result: AllocationResult` (allocations déjà triées par `(cell_id, organism_id, reaction_id)`), `reactions_by_id`.
- Parcours des allocations dans l'ordre canonique `(cell_id, organism_id, reaction_id)`, puis des produits de chaque réaction dans l'ordre de sa liste `products`. Aucune itération sur l'ordre d'insertion d'un dictionnaire.
- Correspondance des réactions : chaque entrée de `reactions_by_id` associe une clé `reaction_id` à une réaction dont le champ `reaction_id` est exactement cette clé. Une entrée dont le champ ne correspond pas à sa clé est une incohérence de configuration : `INVALID_CONFIG`. Ce n'est pas le cas `INVALID_REQUEST` de `energy_dissipated(allocation, reaction)` (D9), qui concerne une réaction fournie explicitement. `compute_productions` ne reçoit aucune réaction fournie séparément : il n'existe donc pas de cas `INVALID_REQUEST` dans ce contrat.
- Pour chaque allocation : si `allocation.reaction_id` est absent de `reactions_by_id` → `INVALID_CONFIG`. Si `xi_effective` est négatif ou non fini dans l'`AllocationResult` interne → `INVARIANT_VIOLATION` (D9).
- Pour chaque produit `[s, b]` de la réaction : contribution `p = xi_effective × b` (coefficient de produit `b` strictement positif, validé par `ReactionValidator`), finitude contrôlée ; puis `P(c,s) += p` dans l'ordre canonique, finitude contrôlée après chaque addition. Débordement arithmétique → `NUMERIC_OVERFLOW` (D6).
- Sortie : `cell_id → substance_id → P_total`. Une clé apparaissant dans les produits d'une allocation figure dans le résultat, y compris avec la valeur `0.0` si `xi_effective = 0`.
- Aucune consommation n'est calculée ici : elle appartient à `ResourceAllocator`. Aucun stock n'est lu ni écrit.

### E. ResourceAllocator

| Élément | Description |
|---|---|
| **Responsabilité** | Résoudre simultanément les demandes concurrentes de chaque couple `(cell_id, substance_id)`, calculer l'avancement effectif unique de chaque réaction, déterminer les consommations, garantir le respect des stocks. |
| **Données reçues** | `requests: Array[ReactionRequest]` ; `cells: Array[Cell]` (**stocks courants** de début de cycle, lecture seule). **Aucun `initial_stocks`.** |
| **Données retournées** | `OpResult` contenant un `AllocationResult`. |
| **Dépendances autorisées** | `ReactionRequest`, `Cell` (lecture), `EnvironmentGrid.read_stock`. |
| **Dépendances interdites** | Écrire dans les stocks ; calculer productions ou énergie ; utiliser un identifiant comme priorité ; calculer ξ_max. |
| **Opérations** | `resolve_concurrent` (§6). |
| **Effets de bord** | Aucun. La fonction est pure. |
| **Erreurs possibles** | `INVALID_REQUEST` (demande nulle, aucun réactif, réactif dupliqué ou demande dupliquée, coefficient NaN, infini ou ≤ 0, `xi_max` négatif ou non fini) ; `INVALID_CELL` (cellule nulle) ; `INVALID_REQUEST` (`cell_id` hors plage dans une demande déjà construite) ; `INVALID_REQUEST` (identifiant de substance < 1 dans une demande) ; `INVARIANT_VIOLATION` (stock enregistré négatif, NaN ou infini ; `C_total > Q` non résorbé dans la borne de recalage) ; `NUMERIC_OVERFLOW` (somme, produit, facteur non fini). `INVALID_TYPE` pour un identifiant non entier est inatteignable avec le champ typé `int` de `ReactantDemand`. En cas d'erreur, rien n'est écrit. |
| **Invariants garantis** | Une seule valeur `xi_effective` par réaction, identique pour tous ses réactifs ; `0 ≤ xi_effective ≤ xi_max` ; `Σ C(r,s) ≤ Q(s)` pour chaque `(cell_id, s)`. |

**Algorithme.** Soit une demande `r` (organisme `i`, réaction `r`, cellule `c`) avec `xi_max(r)` et des réactifs `s` de coefficient `a(r,s)`, et la demande `d(r,s) = xi_max(r) × a(r,s)`, recalculée par l'allocateur. Le champ `required_quantity` est informatif et n'est jamais lu (décision M-B.1, option c).

1. **Agrégation** par couple `(c, s)` : `D(c,s) = Σ d(r,s)` sur les demandes de `c` qui consomment `s`. `Q(c,s) = read_stock(stock_courant(c,s)).exploitable` ; `N(c,s) = read_stock(...).neutralized`.
2. **Facteur commun** (01 §9.3, étape 4 ; 05 §6.3) : `f(c,s) = 0` si `D(c,s) = 0` ; `f(c,s) = 1` si `0 < D(c,s) ≤ Q(c,s)` ; `f(c,s) = Q(c,s) / D(c,s)` si `D(c,s) > Q(c,s)`. Si `D(c,s) = 0`, aucune demande positive ne porte sur `s` : `ξ_alloué = 0` et aucune division n'est effectuée (§10, point 2).
3. **Avancement alloué** : `ξ_alloué(r,s) = xi_max(r) × f(c,s)`.
4. **Avancement effectif unique** (05 §6.4) : `xi_effective(r) = min_s ξ_alloué(r,s)`.
5. **Consommation** : `C(r,s) = xi_effective(r) × a(r,s)` ; `C_total(c,s) = Σ C(r,s)`.
6. **Contrôle et recalage** (décisions M-B.1 et M-B.2, cf. 01 §9.3) : valeurs finies. Si `C_total(c,s) > Q(c,s)` après le calcul complet, le facteur `f(c,s)` est réduit par `reduce_factor` (pour un flottant normal : multiplication par `1 - 2^-52` ; pour un subnormal : soustraction de `2^-1074` ; progression stricte démontrée pour tout `f > 0`), sans jamais être augmenté, puis tout le calcul est refait. Seuls les couples en dépassement sont réduits. La borne de passes est `pass_bound = max(2·N + 4)`, `N` étant le nombre de réactifs touchant le couple `(c,s)`. Au-delà de la borne, ou sans progression, l'erreur est `INVARIANT_VIOLATION`. La sortie n'est acceptée que si `C_total(c,s) ≤ Q(c,s)` est vérifié exactement en float64, sans tolérance ni clamp. `Q(c,s) ≤ stock_real(c,s)` (τ = 0).
7. **Traçabilité** : `neutralized_by_cell[c][s] = N(c,s)` pour les substances demandées. Cette valeur est retournée dans `AllocationResult` ; elle n'est pas stockée dans l'état.

**Indépendance à l'ordre d'entrée (démonstration).**
- `D(c,s)` est une somme sur l'**ensemble** des demandes concernées ; `f(c,s)` ne dépend que de `D(c,s)` et de `Q(c,s)`.
- `xi_effective(r)` est un minimum de termes `xi_max(r) × f(c,s)` ; un minimum et un produit par un facteur ne dépendent pas de l'ordre des arguments.
- `C_total(c,s)` est une somme sur un ensemble.

En arithmétique exacte, deux ordres d'entrée donnent les mêmes `xi_effective`, `C_total` et `N`. En flottant, l'addition n'est pas associative : l'ordre de sommation est donc **fixé** par un tri canonique (`cell_id`, puis `organism_id`, puis `reaction_id`) appliqué avant les sommes. Ce tri ne stabilise que les arrondis ; il ne modifie aucune répartition, car aucune comparaison d'identifiants n'intervient dans `f` ni dans `xi_effective`. Il fixe aussi l'ordre de `AllocationResult.allocations`, sans signification de priorité.

**Sortie aval (CR-03, CR-05).** `result.consumed_by_cell` est transmis tel quel à `commit_reactions`. Aucune agrégation supplémentaire n'est faite en aval de l'allocateur. La répartition des rôles est la suivante : `ResourceAllocator` calcule et agrège les consommations ; `MetabolismEngine.compute_productions` calcule et agrège les productions ; `EnvironmentGrid.commit_reactions` valide les stocks et applique les résultats. Aucune de ces responsabilités n'est dupliquée (CR-05).

**Ce que la méthode n'est pas.** Ce n'est pas une allocation séquentielle : toutes les demandes sont prises en compte simultanément. Aucune optimisation globale n'est réalisée (05 §6.11) : les quantités non consommées restent dans le stock.

### F. MovementSystem

| Élément | Description |
|---|---|
| **Responsabilité** | Calculer le déplacement d'un organisme pendant le cycle, borner la position tentative aux limites du monde, retourner la distance réelle. |
| **Données reçues** | `organism` (position et direction de début de cycle, dans `next`), `cfg` (`movement_speed`, `dt`, `grid.world_min`, `grid.world_max`). |
| **Données retournées** | `OpResult` contenant `distance_réelle` (m). |
| **Dépendances autorisées** | `Organism`, `SimulationConfig`. |
| **Dépendances interdites** | Calculer les coûts énergétiques (`EnergySystem`) ; gérer la mortalité ; décrémenter les compteurs de direction (`SimulationEngine`). |
| **Opérations** | `move` (§6). |
| **Effets de bord** | Met à jour `organism.position` (objet de `next` uniquement). |
| **Erreurs possibles** | `INVALID_VALUE` (direction non finie, nulle ou non unitaire ; position non finie ou hors volume à l'entrée) ; `INVALID_CONFIG` (`movement_speed` ou `dt` négatif ou non fini). |
| **Invariants garantis** | `position` reste dans `[world_min, world_max]` (clamp de la **position tentative**, 01 §10.3) ; `distance_réelle = ‖position_finale − position_initiale‖`. |

**Étapes** (01 §10.3) : `distance_proposée = movement_speed × dt` ; `position_tentative = position + direction × distance_proposée` ; `position_finale = clamp(position_tentative, world_min, world_max)` ; `distance_réelle = ‖position_finale − position_initiale‖` ; `position = position_finale`. La direction n'est pas réfléchie. Toutes les opérations sont effectuées en float64 sur `Vec3d` (01 §9.0) ; aucune conversion vers `Vector3` n'intervient dans ce composant.

### G. EnergySystem

| Élément | Description |
|---|---|
| **Responsabilité** | Calculer les dépenses du cycle (maintenance, déplacement) et calculer le bilan net unique des réserves, avec la mortalité énergétique, **sans modifier aucun état** (décision D10, option B). |
| **Données reçues** | `cfg` (pour `maintenance_cost` et `displacement_cost` uniquement) ; `reserves_debut` (réserves de l'organisme au début du cycle), `gain` (fourni par `MetabolismEngine.total_energy_gain`), `depense` (somme des dépenses du cycle), `reserves_max` (`cfg.reserves_max`, source normative unique, D5), `distance_m` (fourni par `MovementSystem.move`). `compute_balance` ne reçoit **pas** d'`Organism` (D10). |
| **Données retournées** | `OpResult` : `float` (`maintenance_cost`, `displacement_cost`) ; `OpResult` dont `value` est un `EnergyBalanceResult` (`compute_balance`, voir 02 §3.10). |
| **Dépendances autorisées** | `SimulationConfig` (lecture, pour les coûts uniquement) ; `EnergyBalanceResult`. |
| **Dépendances interdites** | Recevoir ou modifier un `Organism` ; calculer les gains des réactions (duplication de `MetabolismEngine`) ; calculer la reproduction ; modifier les stocks environnementaux. |
| **Opérations** | `maintenance_cost`, `displacement_cost`, `compute_balance` (§6). Toutes sont **pures**. |
| **Effets de bord** | Aucun. L'application du résultat à l'organisme (`reserves` et `alive`) est faite par le composant appelant (`SimulationEngine.run_cycle`, phase 10), de façon atomique (D4). |
| **Erreurs possibles** | Catégories selon D6 et D9 : `INVALID_VALUE` (valeur fournie non finie, `reserves_debut` hors `[0, reserves_max]`, coût négatif) ; `INVALID_CONFIG` (`maintenance_cost_per_second`, `movement_cost` ou `reserves_max` absent ou invalide au sens de 02 §6.1) ; `NUMERIC_OVERFLOW` (somme, produit ou bilan intermédiaire non fini résultant du calcul, sans saturation). |
| **Invariants garantis** | Un seul bornage par cycle : `reserves_finales = clamp(reserves_debut + gain − depense, 0, reserves_max)` (01 §6.5, T-02) ; `alive = false` si et seulement si `reserves_finales ≤ 0` (T-03, comparaison exacte float64, D1) ; `reserves_finales` et `alive` sont finis et respectent les bornes avant retour (D4). |

**Décision D10 — contrat de `compute_balance`.** Le calcul est intégralement réalisé et validé avant tout retour. En cas d'erreur, aucun résultat partiel n'est retourné. Le composant appelant n'applique le résultat que si l'opération a réussi, puis écrit `reserves` et `alive` sur l'organisme de `next` (D4). Une erreur de phase invalide le cycle complet (décision B, 03 §1.1 règle 5). Le surplus dissipé n'est pas exposé dans le résultat, faute de justification (D10).

**Décision D1 — comparaisons énergétiques.** Toutes les comparaisons énergétiques (`reserves_finales ≤ 0`, bornage à `reserves_max`, validations de domaine) sont exactes en float64, sans epsilon ni tolérance implicite. Cette décision ne s'étend ni à la matière (la vérification du stock final de `commit_reactions` est exacte et sans tolérance, CR-06, CR-16 ; les autres tolérances matière restent ouvertes, §10.1) ni à la géométrie (comparaisons strictes, 06 §2).

**Décision D2 — valeurs de paramètres.** Aucune valeur de production n'est fixée. Les tests utilisent des fixtures locales explicites, non normatives. Les paramètres `maintenance_cost_per_second`, `movement_cost`, `reserves_max`, `reserves_initiales`, `energie_attribuee_par_UR` et `fraction_recuperee` restent sans valeur de production validée (01 §15.1-15.2).

**Décision D3 — mortalité (règle existante conservée).** `reserves_finales ≤ 0` implique `alive = false` (01 §8.2, T-03). Aucun mécanisme direct d'asphyxie en M1 ; les causes environnementales directes restent hors périmètre M1 (M1_In_Progress, point 2, non arbitré).

**Note de nomenclature.** 01 §6.2 et §6.5 écrivent « réserves_initiales » pour la réserve de début de cycle, alors que `reserves_initiales` désigne aussi le paramètre de création (01 §15.1). Ce document utilise `reserves_debut` (§10, point 3).

### H. SimulationEngine

| Élément | Description |
|---|---|
| **Responsabilité** | Orchestrer le cycle, imposer l'ordre des phases, lire l'état initial, écrire uniquement dans `next`, assurer la cohérence du compteur de cycle. |
| **Données reçues** | `initial: SimulationState` (photographie de début de cycle, **jamais modifiée**). |
| **Données retournées** | `OpResult` contenant le `SimulationState` suivant, ou `ERROR`. |
| **Dépendances autorisées** | Tous les composants ci-dessus, `RandomService`, `SimulationState`. |
| **Dépendances interdites** | Contenir des formules métier : elles sont déléguées aux composants. |
| **Opérations** | `run_cycle` (§6). |
| **Effets de bord** | Construit `next` par copie profonde de `initial` ; retourne `next` seulement si toutes les phases réussissent. |
| **Erreurs possibles** | Toute erreur d'un composant, propagée sans modification ; `RNG_INVALID` (direction brute invalide) ; `INVARIANT_VIOLATION`. Décision B : aucun `next` publié en cas d'erreur ; `initial` reste intact. |
| **Invariants garantis** | Lectures sur `initial` (phases 1 à 3) ; écritures sur `next` (phases 4 à 13) ; `absolute_cycle` augmenté de exactement 1 ; organismes traités par `id` croissant. |

### I. RandomService

| Élément | Description |
|---|---|
| **Responsabilité** | Produire les nouvelles directions lors d'un renouvellement, selon la stratégie Option 2 (aucun état persistant). |
| **Données reçues** | `seed: int` (`SimulationConfig.seed`), `organism_id: int`, `cycle: int` (cycle absolu), `context_index: int`. |
| **Données retournées** | `OpResult` contenant un `Vec3d` unitaire (float64, 01 §9.0). |
| **Dépendances autorisées** | Aucune autre structure. |
| **Dépendances interdites** | Conserver un état entre deux tirages (`rng_state`) ; choisir une autre stratégie. |
| **Opérations** | `draw_direction` (§6). |
| **Effets de bord** | Aucun. |
| **Erreurs possibles** | `RNG_INVALID` : vecteur brut nul ou non fini. Aucune direction de remplacement (01 §10.2, Cas B). |
| **Invariants garantis** | Identifiant d'événement : tuplet `(seed, organism_id, cycle, "direction_renewal", context_index)` (01 §12.1) ; mêmes entrées, même direction. |

La fonction de dérivation (par exemple une fonction de hachage de l'identifiant d'événement) n'est pas fixée ici : 01 §12 la renvoie à l'implémentation et à ses tests.

### J. SimulationState / SaveService

| Élément | Description |
|---|---|
| **Responsabilité** | Sauvegarder et restaurer un état **autonome** avec les contrôles de cohérence de 02 §8.2. |
| **Données reçues** | `SimulationState` (sauvegarde) ; chaîne JSON (restauration). |
| **Données retournées** | `OpResult` : `String` (`to_json`), `SimulationState` (`from_json`). |
| **Dépendances autorisées** | `SimulationState`, `SubstanceRegistry`, `ReactionValidator`, `EnvironmentGrid` (`verify_invariants`). |
| **Dépendances interdites** | Logique biologique ; valeurs par défaut pour les champs manquants. |
| **Opérations** | `to_json`, `from_json` (§6). |
| **Encodage** | Les `float` autoritaires sont encodés en hexadécimal float64 (02 §8.3). La saisie décimale suit la règle normative de 02 §6.1 (référence unique). `to_json` et `from_json` appliquent cet encodage et refusent les encodages invalides (02 §8.1). Les chaînes JSON ne sont jamais relues comme valeurs décimales autoritaires. |
| **Effets de bord** | Aucun sur l'état en mémoire. |
| **Erreurs possibles** | `FORMAT_UNKNOWN`, `FORMAT_INCOMPATIBLE`, `MISSING_FIELD`, `INVALID_TYPE`, `UNKNOWN_SUBSTANCE`, `INVALID_CELL`, `INVALID_VALUE`, `INVALID_CONFIG`, `INVARIANT_VIOLATION` (02 §8.1). |
| **Invariants garantis** | Aucun état restauré sans passer tous les contrôles ; un état invalide n'est jamais sérialisé ; aucun `rng_state` ; aucune restauration forcée. |

**Restauration refusée** : l'`OpResult` est en `ERROR`, la catégorie et le contexte désignent la donnée concernée, aucun état n'est exposé et le fichier source n'est pas modifié.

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

Pseudo-code GDScript simplifié. `try(r)` désigne : « si `r` est `ERROR`, retourner `r` ; sinon utiliser `r.value` ». Les appels correspondent exactement aux signatures de la section 6. `initial` n'est jamais modifié ; toutes les mutations portent sur `next`.

Accesseurs utilisés sans détail : `cfg_reactions_by_id` (dictionnaire `reaction_id → MetabolicReaction`, construit une fois à partir de `cfg.reactions` après validation), `initial.alive_organisms_sorted()` (organismes vivants, `id` croissant), `next.get_organism(id)`, `initial.duplicate_state()` (copie profonde).

```gdscript
func run_cycle(initial: SimulationState) -> OpResult:
    var cfg: SimulationConfig = initial.config
    var next: SimulationState = initial.duplicate_state()     # seul objet modifié
    var alive_orgs: Array[Organism] = initial.alive_organisms_sorted()
    var cycle: int = initial.absolute_cycle

    # Phase 1 — Lecture de l'état initial : cellule de début de cycle (avant déplacement)
    var cell_ids: Dictionary[int, int] = {}
    for org in alive_orgs:
        cell_ids[org.id] = try(EnvironmentGrid.cell_for_position(org.position, cfg.grid))

    # Phase 2 — Demandes réactionnelles complètes (lecture seule de initial)
    var requests: Array[ReactionRequest] = try(metabolism.build_requests(alive_orgs, cell_ids, initial.environment.cells, cfg_reactions_by_id))

    # Phase 3 — Allocation concurrente par (cell_id, substance_id) (pure)
    var result: AllocationResult = try(allocator.resolve_concurrent(requests, initial.environment.cells))

    # Phase 4 — Consommations et productions : une écriture par cellule, dans next
    var produced: Dictionary = try(metabolism.compute_productions(result, cfg_reactions_by_id))   # imbriqué non typé (§2.C, note 2)
    try(EnvironmentGrid.commit_reactions(next.environment.cells, result.consumed_by_cell, produced))

    # Phase 5 — Renouvellement externe, après les réactions, une fois par cycle
    try(EnvironmentGrid.apply_renewal(next.environment.cells, cfg.renewal_rates))

    # Phase 6 — Invariants de stock
    try(EnvironmentGrid.verify_invariants(next.environment.cells))

    # Phases 7 à 13 — par organisme vivant au début du cycle, id croissant
    for org0 in alive_orgs:
        var org: Organism = next.get_organism(org0.id)

        # Phase 7 — Énergie récupérée (issue des seules réactions allouées)
        var gain: float = try(metabolism.total_energy_gain(org0.id, result, cfg_reactions_by_id))

        # Phase 8 — Maintenance
        var maintenance: float = try(EnergySystem.maintenance_cost(cfg))

        # Phase 9 — Déplacement (position mise à jour dans next)
        var distance: float = try(MovementSystem.move(org, cfg))
        var displacement: float = try(EnergySystem.displacement_cost(cfg, distance))

        # Phase 10 — Bilan net unique des réserves et mortalité énergétique (D10, D4).
        # compute_balance est pur ; l'application ci-dessous n'est exécutée qu'après succès complet du calcul.
        var balance: EnergyBalanceResult = try(EnergySystem.compute_balance(org0.reserves, gain, maintenance + displacement, cfg.reserves_max))
        org.reserves = balance.reserves_finales
        org.alive = balance.alive

        # Phase 11 — Historique : vivant au début du cycle
        org.cycles_lived = org0.cycles_lived + 1

        # Phase 12 — Compteur de direction : organismes encore vivants uniquement
        if org.alive:
            org.direction_cycles_remaining = org0.direction_cycles_remaining - 1

        # Phase 13 — Renouvellement de direction si le compteur est épuisé
        if org.alive and org.direction_cycles_remaining <= 0:
            var direction: Vec3d = try(RandomService.draw_direction(cfg.seed, org.id, cycle, 0))
            org.direction = direction
            org.direction_cycles_remaining = cfg.direction_persistence_cycles

    next.absolute_cycle = cycle + 1
    return OpResult.ok(next)
```

**Justifications de l'ordre**
- Les réactions utilisent la cellule et les stocks de début de cycle ; le déplacement intervient après (01 §11.1, T-11).
- Les produits sont écrits en phase 4 mais ne sont lus par aucune phase du cycle (01 §9.4, T-10).
- Le renouvellement est appliqué après les réactions (05 §7.3, §8.3) et ne dépend d'aucune allocation.
- `cycles_lived` et la décrémentation de la direction ne concernent que les organismes vivants au début du cycle (01 §11.1, T-13).
- Une erreur à n'importe quelle phase retourne `ERROR` : `next` est abandonné, `initial` est intact. Décision humaine B : le cycle complet est invalidé, sans poursuite dégradée.

## 5. Tableau des responsabilités

| Composant | Responsabilité principale | Ne fait pas |
|-----------|--------------------------|-------------|
| SubstanceRegistry | Identifiants uniques, déclarations | Stocker des quantités |
| ReactionValidator | Validation de configuration des réactions | Calculer des avancements |
| EnvironmentGrid | Localisation, quantité exploitable, **seule écriture** des stocks | Allouer |
| MetabolismEngine | ξ_max, demandes complètes, productions, énergie gagnée | Allouer, écrire les stocks |
| ResourceAllocator | Concurrence, ξ_effectif unique, consommations | Calculer les productions ou l'énergie |
| MovementSystem | Déplacement, bornes du monde, distance | Coûts énergétiques, compteurs de direction |
| EnergySystem | Dépenses, calcul pur du bilan net unique, mortalité énergétique | Calculer les gains des réactions ; modifier un `Organism` |
| RandomService | Directions de renouvellement (Option 2) | Conserver un état |
| SimulationEngine | Ordre du cycle, copie `next`, compteur de cycle | Formules métier |
| SimulationState / SaveService | Sérialisation, restauration, contrôles de cohérence | Logique biologique |

---

## 6. Signatures GDScript finales

Source unique des signatures. Toute opération susceptible d'échouer retourne `OpResult` (§1.1). Les requêtes retournent une valeur directe.

```gdscript
# SubstanceRegistry
func register(sub: Substance) -> OpResult                     # value : rien (OK_EMPTY)
func get_substance(substance_id: int) -> Substance            # requête : null si absent
func is_declared(substance_id: int) -> bool                   # requête

# ReactionValidator
func validate(reaction: MetabolicReaction, registry: SubstanceRegistry) -> OpResult        # OK_EMPTY si valide ; registre requis pour T-19
func validate_all(reactions: Array[MetabolicReaction], registry: SubstanceRegistry) -> OpResult   # OK_EMPTY si toutes valides et reaction_id uniques

# EnvironmentGrid (fonctions statiques)
static func validate_geometry(env: AquaticEnvironment) -> OpResult                # OK_EMPTY si valide (T-18) ; ajout Implémentation 03
static func cell_for_position(p: Vec3d, env: AquaticEnvironment) -> OpResult    # value : int ; géométrie validée d'abord
static func read_stock(stock: float) -> OpResult                                  # value : StockReading (pur) ; implémentée (M-A) ; τ = 0 (décision τ-01)
static func commit_reactions(cells: Array[Cell], consumed_by_cell: Dictionary[int, Dictionary], produced_by_cell: Dictionary[int, Dictionary]) -> OpResult   # NON IMPLÉMENTÉ ; contrat CR-01 à CR-17 (§2.C)
static func apply_renewal(cells: Array[Cell], renewal_rates: Dictionary[int, Dictionary]) -> OpResult   # OK_EMPTY ; atomique ; INVALID_CELL si cellule nulle, INVARIANT_VIOLATION si stock existant invalide
static func verify_invariants(cells: Array[Cell]) -> OpResult                     # OK_EMPTY ; ne corrige jamais

# MetabolismEngine
func compute_xi_max(reaction: MetabolicReaction, cell: Cell) -> OpResult                              # value : float
func build_request(organism_id: int, reaction: MetabolicReaction, cell_id: int, cells: Array[Cell]) -> OpResult   # value : ReactionRequest
func build_requests(organisms: Array[Organism], cell_ids: Dictionary[int, int], cells: Array[Cell], reactions_by_id: Dictionary[int, MetabolicReaction]) -> OpResult   # value : Array[ReactionRequest]
func compute_productions(result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> OpResult   # value : Dictionary imbriqué non typé cell_id → substance_id → float (§2.C, note 2) ; NON IMPLÉMENTÉ ; contrat amont §2.D
func total_energy_gain(organism_id: int, result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> OpResult   # value : float
func energy_dissipated(allocation: ReactionAllocation, reaction: MetabolicReaction) -> OpResult   # value : float

# ResourceAllocator
func resolve_concurrent(requests: Array[ReactionRequest], cells: Array[Cell]) -> OpResult   # value : AllocationResult

# MovementSystem (fonction statique)
static func move(organism: Organism, cfg: SimulationConfig) -> OpResult                     # value : float (distance réelle, m)

# EnergySystem (fonctions statiques)
static func maintenance_cost(cfg: SimulationConfig) -> OpResult                              # value : float
static func displacement_cost(cfg: SimulationConfig, distance_m: float) -> OpResult          # value : float
static func compute_balance(reserves_debut: float, gain: float, depense: float, reserves_max: float) -> OpResult   # value : EnergyBalanceResult (02 §3.10) ; pur, D10

# RandomService (fonction statique)
static func draw_direction(seed: int, organism_id: int, cycle: int, context_index: int) -> OpResult   # value : Vec3d unitaire (float64)

# SimulationEngine
func run_cycle(initial: SimulationState) -> OpResult                                         # value : SimulationState

# SimulationState / SaveService (fonctions statiques)
static func to_json(state: SimulationState) -> OpResult                                      # value : String
static func from_json(json: String) -> OpResult                                              # value : SimulationState
```

**Structures transportées** (02 §3.8 et §3.9) : `ReactantDemand` (`substance_id`, `coefficient` UQS/UR, `required_quantity` UQS/cycle) ; `ReactionRequest` (`organism_id`, `reaction_id`, `cell_id`, `xi_max` UR/cycle, `reactants`) ; `ReactionAllocation` (`organism_id`, `reaction_id`, `cell_id`, `xi_effective` UR/cycle) ; `AllocationResult` (`allocations`, `consumed_by_cell` UQS, `neutralized_by_cell` UQS) ; `StockReading` (`stock_real`, `exploitable`, `neutralized`) ; `OpResult`.

---

## 7. Décisions résolues (rappel)

1. **Stratégie RNG** → Option 2 : génération déterministe par événement, sans état persistant. Identifiant : tuplet `(seed, organism_id, cycle, event_type, context_index)`.
2. **Grille 3D** → confirmée ; `grid_origin = world_min` ; stocks partagés par les organismes d'une même cellule ; aucun partage entre cellules.
3. **Seuils de tolérance** → par domaine, centralisés dans `EnvironmentGrid.read_stock` ; valeurs à fixer à l'implémentation (§10).
4. **Renouvellement** → `renewal_rates[cell_id][substance_id]` en UQS/cycle, appliqué une fois par cycle, sans multiplication par `cycle_duration` (05 §7.3) ; appliqué après les réactions.
5. **Allocation** → simultanée, par couple `(cell_id, substance_id)`, facteur commun par couple, un seul `xi_effective` par réaction (05 §6). Aucune allocation séquentielle, aucune priorité par identifiant.
6. **Responsabilités** → `MetabolismEngine` évalue, construit les demandes, interprète ; `ResourceAllocator` résout et consomme ; `EnvironmentGrid` seul écrit ; `SimulationEngine` orchestre. Aucune méthode `allocate()` n'existe.
7. **Version du format de sauvegarde** (`save_format_version`) → 1.
8. **Erreurs** (décision humaine B) → convention `OpResult` homogène (§1.1) ; cycle complet invalidé en cas d'erreur ; aucune poursuite dégradée ; aucune valeur par défaut masquant un échec.
9. **Neutralisation** → traçabilité par `StockReading` et `neutralized_by_cell` ; calcul pur ; aucun cumul entre cycles (01 §9.3). *Conforme à 01 ; aucun seuil ajouté.*
10. **Persistance** (décision humaine A) → sauvegarde JSON autonome (02 §7.2, §8).
11. **Restauration forcée** (décision humaine C) → supprimée en M1 (02 §8.1).
12. **Indexation des cellules** (décision humaine D) → `cell_id = x + grid_dims.x · (y + grid_dims.y · z)` (02 §5.5).

---

## 8. Audit des contrats (vérification par relecture)

Vérifications faites par relecture croisée des signatures (§6), du pseudo-code (§4) et des documents 01 et 05. Aucun code n'existe : aucun test n'a été exécuté.

| # | Critère | Résultat | Justification |
|---|---------|----------|---------------|
| 1 | Champs de configuration cohérents | Vérifié | `grid`, `reactions`, `initial_stocks`, `renewal_rates` : mêmes noms dans 02 §1, §3.6, §4, §5.1, §8 et 03. |
| 2 | Stocks initiaux distincts des courants | Vérifié | `initial_stocks` n'apparaît dans aucune signature de §6 ; le cycle lit `cells` (phases 1 à 3). |
| 3 | Renouvellement UQS/cycle, une fois | Vérifié | `apply_renewal(cells, renewal_rates)` en phase 5 ; aucun facteur de durée dans les signatures, le pseudo-code ni les exemples. |
| 4 | Demandes = réactions complètes | Vérifié | `ReactionRequest` porte `xi_max` et tous les réactifs (`ReactantDemand`). |
| 5 | Un seul avancement effectif par réaction | Vérifié | `ReactionAllocation.xi_effective` est un champ unique. |
| 6 | Consommations cohérentes | Vérifié | `C(r,s) = xi_effective(r) × a(r,s)`, calculé uniquement par `ResourceAllocator`. |
| 7 | Allocation par `(cell_id, substance_id)` | Vérifié | `D`, `Q`, `f`, `N` indexés par `(c, s)` (§2.E, §9.3). |
| 8 | Indépendance à l'ordre | Vérifié (exact) ; ordre de sommation fixé en flottant | §2.E et §9.4. Pas de promesse bit à bit (01 §9.3). |
| 9 | Aucun identifiant comme priorité | Vérifié | Aucune comparaison d'identifiant dans `f` ni `xi_effective`. |
| 10 | Responsabilités sans chevauchement | Vérifié | §5 ; `resolve_concurrent()` et le calcul énergétique n'existent qu'à un seul endroit ; `allocate()` n'existe plus. |
| 11 | Signatures = appels du pseudo-code | Vérifié | Chaque appel de §4 correspond à une signature de §6 (nombre et types d'arguments). |
| 12 | Erreurs homogènes | Vérifié | Toute opération faillible retourne `OpResult` ; `try(r)` propage l'erreur sans valeur par défaut. |
| 13 | Calcul pur / mutation limitée | Vérifié | Seules `commit_reactions`, `apply_renewal`, `move` et `run_cycle` mutent, et seulement `next`. `compute_balance` (D10) est pur ; `run_cycle` applique son résultat à `next` (phase 10). |
| 14 | Neutralisation traçable, sans perte | Vérifié | §2.C, §2.E, §9.5 ; `StockReading` ; `neutralized` jamais cumulé ni stocké. |
| 15 | Restauration sans état silencieux | Vérifié | §2.J, 02 §8.1 et §8.2 ; aucune valeur par défaut ; aucune restauration forcée. |
| 16 | Compatibilité avec 01 et 05 | Vérifié, avec réserves | §9.1 et §9.2 ; conflits pré-existants signalés (§10). |
| 17 | Indexation des cellules unique | Vérifié | Formule identique dans 02 §5.5, 03 §1.1 (règle 7), 05 §3 ; décision D. |
| 18 | Aucun mode dégradé après erreur | Vérifié | §1.1 règle 5, §4 ; décision B. |
| 19 | Agrégation unique des flux (CR-03 à CR-05) | Vérifié (documentaire) | Consommations agrégées par `ResourceAllocator`, productions par `compute_productions` ; `commit_reactions` ne réagrège pas. Aucun des deux agrégats n'est implémenté côté productions. |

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

### 9.5 Stock exploitable et absence de neutralisation en M1 (τ = 0, décision τ-01)

Stock réel `s` dans une cellule, en M1 (`τ = 0`).

- Cas `s > 0` : `read_stock(s) = {stock_real: s, exploitable: s, neutralized: 0}`.
- Cas `s = 0` : `read_stock(s) = {stock_real: 0, exploitable: 0, neutralized: 0}`. Aucune ressource disponible.
- Cas `s < 0` (argument négatif) : `read_stock` retourne `ERROR` avec `INVALID_VALUE` (décision M-A.1, catégorie d'argument). Un stock enregistré négatif relève de `verify_invariants` ou de `compute_xi_max` (`INVARIANT_VIOLATION`) ; il n'est jamais corrigé.

Cas `s > 0`, pendant N cycles sans renouvellement et sans consommation :
- chaque cycle : `exploitable = s`, `neutralized = 0` ; aucune perte ;
- après N cycles : stock `s`, perte cumulée `0`.

Les cas de neutralisation sous un seuil (01 T-07, T-14) relèvent d'un éventuel `τ > 0` futur et ne sont pas exemplifiés ici.

### 9.6 Demande réactionnelle à plusieurs réactifs

Reprendre §9.2 : `R1` demande `A = 4` et `B = 8` ; `R2` demande `B = 3` et `C = 9`. `R1` a `xi_max = 4` et deux réactifs ; `xi_effective(R1) = 24/11` est **unique** et s'applique aux deux réactifs : `C(R1, A) = 24/11`, `C(R1, B) = 48/11`. La demande de `A` (4) n'est pas consommée en totalité : le reliquat reste dans le stock (05 §6.8).

### 9.7 Erreur d'allocation (sans écriture)

Une demande `R3` a un coefficient `a = 0` pour `B` (valeur hors contrat, 05 §6.2 : coefficients strictement positifs). `resolve_concurrent` retourne `ERROR` `INVALID_REQUEST` avec `error_context = "R3"`. Aucune cellule n'est écrite, aucune allocation partielle n'est exposée.

### 9.8 Restauration refusée (sans état créé)

- JSON avec `substances` = `[{"id": 201, ...}]` et une valeur `config.initial_stocks["0"]["999"]` → `ERROR` `UNKNOWN_SUBSTANCE`, `error_context = "999"`.
- Clé de cellule `"25"` avec N = 20 → `ERROR` `INVALID_CELL`.
- Stock `-0.5` dans `cells[3].substances` → `ERROR` `INVARIANT_VIOLATION` (décision utilisateur : stock interne corrompu, catégorie d'invariant).
- Champ `renewal_rates` absent → `ERROR` `MISSING_FIELD` ; **aucun** dictionnaire vide n'est injecté.
- `save_format_version = 2` → `ERROR` `FORMAT_UNKNOWN`.

Dans chaque cas, le fichier source n'est pas modifié et aucun `SimulationState` n'est retourné.

## 10. Points non résolus et décisions requises

Les points suivants ne peuvent pas être tranchés par les références. Aucun n'est présenté comme une décision.

1. **Tolérances d'arrondi (ne bloquent plus `commit_reactions`).** La valeur de `τ` est fixée à `0` (décision τ-01, ADR-0002), ce qui résout la convention `s = τ` pour les stocks. `C_total ≤ Q` est résolu sans tolérance par recalage déterministe borné (§2.E, 01 §9.3, décision M-B.2). La tolérance sur `stock_final ≥ 0` n'existe pas : elle est exclue par CR-06 et CR-16 (comparaison exacte, aucun clamp). Les autres domaines de tolérance (01 §9.3, notamment les bilans matière du domaine UQS) restent à définir.
2. **Convention `D = 0` — résolue.** Alignée sur 01 §9.3 (`f = 0`) ; 05 §6.3 est harmonisé. Sans effet sur les résultats (`ξ_alloué = 0`).
3. **Nomenclature des réserves dans 01 (pré-existante).** `réserves_initiales` désigne la réserve de début de cycle dans 01 §6.2 et §6.5, et le paramètre de création dans 01 §15.1. Clarification recommandée dans 01.
4. **Convention `cell_id` — résolue (décision humaine D).** `cell_id = x + grid_dims.x · (y + grid_dims.y · z)` (02 §5.5), appliquée à l'indice `(x, y, z)` de 01 §9.1 et à 05 §3.
5. **Persistance autonome — résolue (décision humaine A).** Sauvegarde JSON autonome (02 §7.2, §8).
6. **Restauration forcée — supprimée en M1 (décision humaine C).** 02 §8.1. Un futur outil de diagnostic sera conçu séparément.
7. **Écart numérique d'opération (non tranché).** 01 §9.3 demande de tracer séparément les écarts numériques réels, distincts des neutralisations. Ce document les traite comme erreurs au-delà de la tolérance, sans les enregistrer en dessous. Décider s'il faut une trace de ces écarts, et où.
8. **`SimulationConfig.grid` typé `AquaticEnvironment`**, qui contient aussi `cells`. Il est conservé vide dans la configuration. Un type de géométrie distinct serait préférable ; non introduit pour limiter le périmètre.
9. **Dérivation des directions RNG.** Fonction de dérivation à documenter à l'implémentation (01 §12).
10. **Mécanisme de propagation.** `OpResult` et `try(r)` sont une convention de spécification. Leur écriture exacte en GDScript (fonctions, helpers) reste à choisir à l'implémentation, et doit rester minimale.
11. **Catégorie d'erreur d'une référence de réaction inconnue.** 02 §8.1 utilise `INVALID_CONFIG`, catégorie existante. Aucune catégorie dédiée n'a été ajoutée à `ErrorCategory` ; à confirmer.
12. **Dérivation RNG et tirage de direction (01 §12.5 ; arbitrages A4 et A5).** La conversion `u = n × 2^-53` est définie. Restent ouverts : sélection des bits de `n` à partir de l'identifiant d'événement ; ordre des tirages et attribution aux composantes ; règle de rejet et nombre maximal de tirages ; normalisation et rejet du vecteur nul (`RNG_INVALID`) ; fonction de dérivation de l'identifiant. Aucune de ces règles n'est spécifiée ici.
13. **FMA et reproductibilité entre plateformes.** La contraction FMA (`a × b + c`) et son effet sur les résultats sont **à vérifier**. Aucune reproductibilité multiplateforme n'est garantie. Les fonctions transcendantes ne sont pas utilisées pour les directions (A5) ; leur usage éventuel ailleurs aura son propre contrat.
14. **Frontières Godot (vérifications nécessaires).** Les conversions `Vec3d` → `Vector3` (rendu, API de physique, `Transform3D`, export) sont explicites et à sens unique. Elles ne sont ni implémentées ni vérifiées à ce stade. Elles devront faire l'objet de tests vérifiant que la valeur de référence float64 n'est jamais remplacée.
15. **Nom du composant de localisation.** La section 2.C décrit le composant `EnvironmentGrid`. Le nom `CellLookupSystem`, employé dans la mission de synchronisation, ne figure dans aucun document ; il n'a pas été introduit. Un arbitrage de nommage reste possible.
16. **Nom de la structure `Vec3d`.** Nom de travail, à confirmer à l'implémentation.
17. **Entiers supérieurs à 2^53 (par exemple `seed`).** L'exactitude de leur relecture par le lecteur JSON de Godot n'est pas vérifiée (02 §8.3). Une borne sur les entiers reste à décider.
18. **Valeur transportée par `OK` (`commit_reactions`, CR-17) — résolu (décision D1, 2027-01-01).** `OK` transporte `n`, nombre de couples `(cell_id, substance_id)` effectivement modifiés (`OpResult.ok(n)`) ; `OK_EMPTY` si `n = 0`. Voir §2.C.
19. **Définition de « stock effectivement modifié » (CR-17) — résolu (décision D1, 2027-01-01).** Valeur finale différente de la valeur initiale, comparaison exacte float64, sans tolérance ; clé absente traitée comme `0`, non créée si le résultat reste nul. Voir §2.C.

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

**Statut** : harmonisé à la revue finale M1 ; contrat numérique float64 synchronisé en documentation (contrat cible, non implémenté). Validation humaine de ce document : non effectuée. Points ouverts : section 10.
