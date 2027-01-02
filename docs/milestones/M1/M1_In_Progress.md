# AIMERGENT — CONCEPTION ET SUIVI M1

**Date** : 2027-01-01 (dernière mise à jour : synchronisation documentaire du contrat `commit_reactions`, CR-01 à CR-17 ; historique précédent : clôture documentaire de la synchronisation float64, commits `622f1e3` et `e75041c` ; historique précédent : stabilisation après l'Implémentation 03, commit `e556073`)
**Étape** : Implémentation 03 — environnement : géométrie, indexation, renouvellement et invariants (`AquaticEnvironment`, `Cell`, `EnvironmentGrid`). Implémentation 02 clôturée. `read_stock` est implémenté (M-A) et n'est plus bloqué par le seuil de neutralisation (τ = 0, ADR-0002, décision τ-01). `ResourceAllocator` est implémenté (M-B). `MetabolismEngine.compute_productions` est implémenté (PR #9). `EnvironmentGrid.commit_reactions` est implémenté selon son contrat synchronisé (section 5, point 21) ; validation humaine de ce contrat non accordée. Dernier commit de l'Implémentation 03 : `e556073` (corrections et CI), présent sur `origin/main`. CI `ci.yml` **réussie** sur ce commit (run 52779120203). Implémentation 03 **réalisée, non déclarée validée** : validation humaine en attente.
**Implémentation** : 01 à 03 réalisées ; Implémentation 03 commitée (`8bf7c77`, puis `e556073` avec les corrections et la CI). Aucune implémentation n'est déclarée validée. Synchronisation documentaire du contrat float64 : modifications et relecture intégrale effectuées sur 01, 02, 03 et 04 (points 19 et 20), commitées (`622f1e3`, puis corrections finales de 04 dans `e75041c`) ; validation humaine non accordée ; migration du code non commencée. Le code de production des Implémentations 01, 02 et 03 existe dans `src/` (`src/core/op_result.gd`, `src/data/substance.gd`, `src/data/substance_registry.gd`, `src/data/metabolic_reaction.gd`, `src/validation/reaction_validator.gd`). Implémentés depuis la mise à jour précédente : `MetabolismEngine.compute_xi_max` et `build_request`, `ResourceAllocator.resolve_concurrent`, `EnvironmentGrid.read_stock`. Implémentés depuis : `MetabolismEngine.compute_productions` (PR #9) et `EnvironmentGrid.commit_reactions`. Restent non implémentés : `build_requests`, énergie, cycle, persistance, etc. Les fixtures de `tests/` restent inchangées.

---

## 1. Décisions humaines validées (définitives pour M1)

| Décision | Contenu | Où c'est appliqué |
|----------|---------|-------------------|
| **A — Persistance autonome** | Option 1 : sauvegarde JSON autonome contenant l'état dynamique et la configuration complète (registre `substances`, `reactions`, géométrie, paramètres, `seed`, `initial_stocks`, `renewal_rates`). Aucune dépendance à des ressources externes pour restaurer. Les Resource Godot ne servent qu'à éditer les scénarios. | 02 §7.2, §8 ; 03 §2.J |
| **B — Gestion des erreurs** | Toute erreur d'une phase du cycle invalide le cycle complet. Aucun état partiel publié, état précédent intact, aucune poursuite en mode dégradé, erreur propagée au `SimulationEngine` avec catégorie et contexte. | 02 §6.3 ; 03 §1.1, §4 |
| **C — Restauration forcée supprimée** | Toute sauvegarde invalide, incomplète ou incompatible est refusée. Aucun champ obligatoire n'est complété par une valeur par défaut. Un futur outil de diagnostic sera conçu séparément. | 02 §8.1, §8.2 ; 03 §2.J |
| **D — Indexation des cellules** | `cell_id = x + grid_dims.x * (y + grid_dims.y * z)`, identique partout. Aucune autre convention. | 02 §5.5, §12 ; 03 §1.1 (règle 7) ; 05 §3 |

### 1 bis. Décisions énergétiques M1 (synchronisation M-C.DOC, 2026-12-31)

Validées par le propriétaire du projet ; reportées dans 02 §3.10, 03 §2.D, §2.G, §4, §6 et 04 §5.3.1 ; formalisées dans `docs/ADR/0003-contrats-energetiques-m1.md` (ACCEPTED).

| Décision | Contenu | Où c'est appliqué |
|----------|---------|-------------------|
| **D1 — Tolérance énergétique** | Comparaisons énergétiques exactes en float64, sans epsilon (seuil de mortalité, bornage). Ne s'étend ni à la matière ni à la géométrie. | 03 §2.G ; 04 §5.3.1 point 6 ; 06 §2 |
| **D2 — Paramètres énergétiques** | Aucune valeur de production fixée. Fixtures locales non normatives. `dt = 1/30 s` inchangé. | 03 §2.G ; 04 §5.3.1 |
| **D4 — Atomicité du bilan** | Calcul et validation complets avant toute mutation ; application atomique par l'appelant ; erreur = cycle abandonné. | 03 §2.G, §4 phase 10 |
| **D5 — `reserves_max` unique** | `SimulationConfig.reserves_max` seule source normative ; `Organism.reserves_max` supprimé. | 02 §3.3, §3.6, §6.2 ; 03 §2.G, §6 |
| **D6 — Débordements énergétiques** | `NUMERIC_OVERFLOW` pour tout intermédiaire non fini ; aucune saturation. | 03 §2.G, §2.D ; 04 §5.3.1 point 6 |
| **D7 — Paramètres de réaction en configuration** | `INVALID_CONFIG` pour énergie négative, `fraction_recuperee` hors `[0, 1]`, `limite_debit` négative. | 02 §6.1 ; 03 §2.B |
| **D8 — Cellule de début de cycle** | Demandes uniquement pour la cellule de début de cycle ; `total_energy_gain` agrège sans double comptage. | 03 §2.D |
| **D9 — Catégories des calculs métaboliques** | Argument mal formé ou incohérent avec un autre argument `INVALID_REQUEST` (dont `reaction_id` discordant dans `energy_dissipated`) ; valeur invalide à la frontière `INVALID_VALUE` ; configuration `INVALID_CONFIG` ; débordement `NUMERIC_OVERFLOW` ; incohérence interne de `AllocationResult`, dont `xi_effective` négatif ou non fini, `INVARIANT_VIOLATION`. | 03 §2.D |
| **D10 — Calcul pur de `EnergySystem`** | `compute_balance(reserves_debut, gain, depense, reserves_max) -> OpResult` (valeur : `EnergyBalanceResult`) ; aucun `Organism` en entrée ; application par l'appelant. | 02 §3.10 ; 03 §2.G, §6 |

Règle existante conservée : **D3 — mortalité** (01 §8.2, T-03) : `reserves_finales ≤ 0` ⇒ `alive = false`. Pas d'asphyxie directe en M1.

Décisions de conception antérieures, confirmées :

| Décision | Contenu |
|----------|---------|
| RNG : Option 2 | Génération déterministe par événement (`seed + organism_id + cycle + event_type + context_index`), sans état RNG persistant (01 §12.1). |
| Grille 3D régulière | Confirmée ; `grid_origin = world_min` (01 §9.1). |
| Version de sauvegarde | `save_format_version = 1` au lancement de M1 (02 §3.7, §8). |
| Conception 01 | **V2.5.2, validée**. Lecture seule dans cette mission. |
| Conception 05 | **V2.6.0, validée** : règles d'allocation, de renouvellement et de sources. Les règles scientifiques et mathématiques n'ont pas été modifiées. |

---

## 2. Statut des documents de conception

| Document | Version | Statut |
|----------|---------|--------|
| `design/01-organisme-unicellulaire.md` | V2.5.2 | Validé en V2.5.2 ; modifié par la synchronisation float64 (2026-12-30), à revalider (point 20 g). |
| `design/02-modele-donnees-et-persistance.md` | Harmonisé (revue finale) ; synchronisation float64 relue | Validation humaine non effectuée (point 20 g). |
| `design/03-interfaces-composants.md` | Harmonisé (revue finale) ; synchronisation float64 relue | Validation humaine non effectuée (point 20 g) ; points de la section 10 ouverts. |
| `design/04-strategie-tests-tdd.md` | Synchronisée float64 (`622f1e3`), corrigée (`e75041c`) | Validation humaine **non accordée**. Tests float64 non écrits et non exécutés ; migration non implémentée. |
| `design/05-sources-substances-environnement.md` | V2.6.0 | Validé par l'utilisateur. Références et statuts harmonisés. |

---

## 3. Suivi des sujets M1

Légende des statuts de conception : **validée** (décision ou document validé) ; **prête pour validation** (harmonisée, en attente de validation humaine finale) ; **décision ouverte** (à trancher).

| # | Sujet | Conception | Implémentation | Tests existants | Tests à écrire |
|---|-------|------------|----------------|-----------------|----------------|
| 1 | Structure d'un organisme | **Validée** (01 V2.5.2 ; structure `Organism` en 02 §3.3) | **Implémentée** (`Vec3d` : `src/core/vec3d.gd` ; `Organism` : `src/data/organism.gd`, 2027-01-01) ; non migrée vers `AquaticEnvironment` | `TestVec3d` (219), `TestOrganism` (24) | T-01, T-12, T-13 (01) |
| 2 | Sources nutritives et substances (stocks, renouvellement, allocation) | **Validée** (05 V2.6.0) ; registre et persistance **prêts pour validation** (02, 03) | **Partielle** : `Substance`, `SubstanceRegistry`, `OpResult` implémentés (Implémentation 01, §3 bis). Stocks (`Cell`, `EnvironmentGrid`), renouvellement, `read_stock` et allocation concurrente (`ResourceAllocator`) : implémentés ; `commit_reactions` non implémenté | `TestOpResult`, `TestSubstances`, `TestSubstanceRegistry` : 77 assertions au total pour les trois suites, PASS, sur les classes de production | Stocks (`Cell`, `EnvironmentGrid`), renouvellement, allocation (04 §5.3) |
| 3 | Modèle énergétique (`ΔR = gain − dépense`, maintenance, déplacement, seuil de mortalité) | **Validée** (01 §6, T-02 à T-05) ; contrat **révisé** par D1, D4, D5, D6, D10 (`compute_balance` pur, 02 §3.10, 03 §2.G) ; **prêt pour validation** après synchronisation M-C.DOC | Non commencée (`EnergySystem`, `total_energy_gain`, `energy_dissipated` non implémentés) | Aucun | Bilan énergétique, mortalité (04 §5.3.1 point 6) |
| 4 | Modèle simplifié de matière (absorbée, assimilée, perdue) | **Validée** (01 §9.3, 05 §6) | Non commencée | Aucun | Bilan matière, neutralisation (04 §5.3) |
| 5 | Cycle fixe à 30 Hz | Ordre du cycle **validé** (01 §11.1) ; pseudo-code `run_cycle` **prêt pour validation** (03 §4) | Non commencée | Aucun | Abandon atomique, déterminisme (04 §5.3) |
| 6 | Règles de mouvement | **Validée** (01 §10, T-05, T-16) ; `MovementSystem` **prêt pour validation** (03 §2.F) | Non commencée | Aucun | `MovementSystem.move` (04 §5.3) |
| 7 | Mortalité et asphyxie | Mortalité énergétique **validée** (01 §6.5, T-03). **Décision ouverte** pour l'asphyxie : périmètre et seuil non arbitrés (hors moteur générique). | Non commencée | Aucun | Mortalité énergétique (04 §5.3) ; asphyxie après décision |
| 8 | Déterminisme et sauvegarde | Décisions **A, C, D** et RNG Option 2 **validées** ; format JSON v1 et contrats de restauration **prêts pour validation** (02 §7–§8) | Non commencée | Aucun | Déterminisme, sauvegarde autonome, restauration invalide (04 §5.3) |
| 9 | Tests unitaires et tests de simulation | Stratégie **harmonisée** (04) | Infrastructure de test en place (runner, harness) | **15 suites, 1089 assertions, PASS** (exécution vérifiée le 2027-01-01, runners officiel et alternatif), dont `TestComputeProductions` (93), `TestCommitReactions` (142), `TestVec3d` (219) et `TestOrganism` (24) | Voir 04 §5.1 et §6 |
| 10 | Visualisation Godot | **Non conçue** en M1 | Non commencée | Aucun | Hors périmètre de cette revue |
| 11 | Benchmark | **Non conçu** en M1 | Non commencée | Aucun | Hors périmètre de cette revue |

Le sujet 2 n'est plus traité comme « zone d'influence par rayon » : cette formulation est supplantée par la grille 3D régulière (05 §3).

---

## 3 bis. Implémentation 01 — Substance, SubstanceRegistry, OpResult

Mission conduite en TDD : tests écrits avant le code, échec constaté avant implémentation (runner : code de sortie 1), puis succès.

| Composant | Fichier | Implémenté | Testé | Validé techniquement |
|-----------|---------|------------|-------|----------------------|
| `OpResult` | `src/core/op_result.gd` | Oui | `TestOpResult` : 21 assertions, PASS | Oui |
| `Substance` | `src/data/substance.gd` | Oui | `TestSubstances` : 19 assertions, PASS | Oui |
| `SubstanceRegistry` | `src/data/substance_registry.gd` | Oui | `TestSubstanceRegistry` : 37 assertions, PASS | Oui |

- **Implémenté** : les trois composants ci-dessus, et le retrait des stubs `Substance` / `SubstanceRegistry` (remplacés par la production).
- **Testé** : tests sur les vraies classes de production ; contrôle de sensibilité réalisé (désactivation temporaire du contrôle de doublon : 6 échecs détectés, puis restauration).
- **Validé techniquement** : runner officiel `tests/run_tests.ps1` (Godot 4.8.stable) : 85 assertions, 0 échec, code de sortie 0 ; `test_runner.gd` (second runner) : 85 assertions, code de sortie 0 ; aucun avertissement GDScript dans les sorties.
- **Choix d'implémentation** (non tranchés par 02/03, à valider) :
  - identifiant : entier ≥ 1 (02 §4 : « entier positif »), 0 et négatifs refusés en `INVALID_VALUE` ;
  - nom non vide exigé (`MISSING_FIELD`) : règle de validité ajoutée, absente de 02/03 ;
  - unité : seule `"UQS"` admise (`INVALID_VALUE`) ;
  - le registre stocke une copie de la substance validée (données figées après enregistrement) ;
  - `get_substance()` retourne une copie indépendante, jamais l'instance interne (correctif d'encapsulation, voir ci-dessous) ;
  - `OpResult` : construction par fabriques `ok`, `ok_empty`, `error` ; `ok(null)` est requalifié en `ERROR` ; `OpResult.new()` seul est un `ERROR` ; catégorie absente hors `ERROR` représentée par `OpResult.NO_CATEGORY` (-1) ;
  - propagation : vérification explicite `if r.is_error(): return r` (pas de helper `try`).
- **Note de procédure** : après ajout d'un `class_name`, Godot doit reconstruire son cache de classes (`godot --headless --path <projet> --import`) avant que les scripts de test puissent les résoudre.
- **Constat de démarrage** : `godot --headless --path <projet>` charge le projet sans erreur de parsing, mais signale « no main scene defined » : le projet ne contient encore aucune scène, ce qui est attendu à ce stade.
- **En attente** : validation humaine de cette implémentation et des choix ci-dessus.
- **Non implémenté** (hors périmètre de cette mission) : `Cell`, `Environment`/`EnvironmentGrid`, `Organism`, `SimulationConfig`, `OpResult`-based `StockReading`, métabolisme, allocation, renouvellement, cycle, persistance, RNG, déplacement, rendu.

---

## 3 ter. Implémentation 02 — MetabolicReaction, ReactionValidator

Mission conduite en TDD : tests écrits avant le code, échec constaté avant implémentation (runner : code de sortie 1), puis succès. Aucune réaction réelle n'est définie : les tests utilisent des substances abstraites (ids 1, 2, 3).

| Composant | Fichier | Implémenté | Testé | Validé techniquement |
|-----------|---------|------------|-------|----------------------|
| `MetabolicReaction` | `src/data/metabolic_reaction.gd` | Oui (données seules, sans calcul) | `TestMetabolicReaction` : 10 assertions, PASS | Oui |
| `ReactionValidator` | `src/validation/reaction_validator.gd` | Oui : `validate(reaction, registry)`, `validate_all(reactions, registry)` | `TestReactionValidator` : 111 assertions, PASS | Oui |

- **Implémenté** : les deux composants ci-dessus. Remplacement des stubs `tests/stubs/metabolic_reaction.gd` et `tests/stubs/reaction_validator.gd` (retirés).
- **Règles de validation implémentées** (01 §5.1, T-17, T-19 ; 02 §6.1) : au moins un réactif et un produit ; entrées `[substance_id, coefficient]` bien formées ; `substance_id` entier ; coefficients numériques, finis, strictement positifs ; pas de doublon intra-liste ; substances déclarées dans le registre (`UNKNOWN_SUBSTANCE`) ; chevauchement réactif/produit autorisé ; rejet si tous les soldes nets sont nuls avec `energie_attribuee_par_UR > 0` ; `energie_attribuee_par_UR ≥ 0` finie ; `fraction_recuperee ∈ [0, 1]` finie ; `limite_debit ≥ 0` finie ; matrice ΔG complète (présence, type, conditions, signe strict pour CONDITIONAL avec énergie > 0) ; `conditions` vide en M1 ; unicité des `reaction_id` dans `validate_all`. Registre nul et réaction nulle refusés.
- **Catégories utilisées** : `INVALID_VALUE`, `INVALID_TYPE`, `INVALID_CONFIG`, `UNKNOWN_SUBSTANCE`. Aucune catégorie ajoutée.
- **Décisions de conception appliquées** (arbitrage post-implémentation 02) :
  - **D1 — ΔG** : `DeltaGType` contient `ABSENT` (défaut), `STANDARD_BIOCHEMICAL`, `CONDITIONAL`. Contrat : `has_delta_g_reaction == false` ⇒ type `ABSENT` et conditions absentes ; `has_delta_g_reaction == true` ⇒ type `STANDARD_BIOCHEMICAL` ou `CONDITIONAL`. Matrice T-17 testée en exhaustivité (2 présences × 3 types × 2 états de conditions = 12 combinaisons). 02 §3.2, §4 et le tableau de 02 §3.2 mis à jour.
  - **D2 — Signatures** : `validate(reaction, registry)` et `validate_all(reactions, registry)`, conformes à 03 §2.B et §6 (03 §6 mis à jour).
  - **D3 — `limite_debit`** : `0` = la réaction ne peut pas progresser (xi_max = 0, 03 §2.D) ; `> 0` = potentiellement réalisable ; `< 0` ou non fini = invalide. Aucun débit illimité. La formulation contradictoire de 02 §3.2 est corrigée ; 02 §4 aussi.
- **Choix d'implémentation** :
  - valeurs numériques requises initialisées à `NAN` : une valeur jamais renseignée est refusée, sans valeur par défaut injectée (02 §8.1) ;
  - soldes nets comparés exactement à 0.0 (un seuil de tolérance UQS n'est pas fixé, §5 point 1) ;
  - `validate_all([])` retourne `OK_EMPTY` ;
  - `conditions` et `delta_g_conditions` : une chaîne ne contenant que des espaces est traitée comme vide.
- **Contrôle de sensibilité** (arbitrage) : quatre contrôles essentiels désactivés un par un lors de l'Implémentation 02 (solde net, type ΔG absent, doublon de substance, coefficient NaN/INF) : 2, 2, 4 et 4 échecs. Pour l'arbitrage, trois nouvelles règles sont vérifiées par la même méthode (voir rapport de mission).
- **Historique — Implémentation 02 (valeurs de cette époque)** : validé techniquement (arbitrage) : runner officiel `tests/run_tests.ps1` (Godot 4.8.stable) : 198 assertions, 0 échec, code 0 ; second runner `test_runner.gd` : 198 assertions, code 0 ; parsing `--check-only` des scripts modifiés : aucun avertissement.
- **Écarts 1 à 3 de l'Implémentation 02** : tranchés (décisions D1 à D3 ci-dessus). (État historique de l'Implémentation 02 : aucun commit ni push à cette étape ; commit `32fdba1` ensuite.)
- **Non implémenté** (hors périmètre) : tout calcul métabolique (avancement, demandes, énergie), `MetabolismEngine`, `ResourceAllocator`, `EnvironmentGrid`, `SimulationEngine`, ΔG évalué par le moteur (jamais en M1 : 01 §5.1.1).

---

## 3 quater. Implémentation 03 — Environnement : géométrie, indexation, renouvellement, invariants

- **Périmètre implémenté** : `AquaticEnvironment` (`src/data/aquatic_environment.gd`), `Cell` (`src/data/cell.gd`), `EnvironmentGrid` (`src/environment/environment_grid.gd`) avec `validate_geometry`, `cell_for_position`, `read_stock` (M-A, non bloqué par le seuil de neutralisation, τ = 0, ADR-0002), `apply_renewal`, `verify_invariants`.
- **Implémenté** : `EnvironmentGrid.commit_reactions`, selon le contrat 03 §2.C (CR-01 à CR-17, D1) ; 142 assertions dans `TestCommitReactions`. Sa dépendance amont, `MetabolismEngine.compute_productions`, est implémentée (PR #9). Aucune tolérance matière ne la bloque pour `stock_final ≥ 0` (CR-06, CR-16).
- **Validation humaine** : non accordée pour le contrat `commit_reactions` (section 5, point 21).
- **Distinction** : implémentation présente (ci-dessus), contrat documenté (point 21), validation humaine non accordée.
- **Écarts avec la conception** (à valider) : nom `AquaticEnvironment` au lieu de `Environment` (point 12) ; dictionnaires internes non typés, car Godot 4.8 refuse les collections typées imbriquées (point 13).
- **Contrôle de sensibilité** : couverture de grille désactivée (2 échecs), borne haute d'indexation élargie (1 échec), stocks négatifs acceptés (2 échecs). Restaurés.
- **Corrections de la mission corrective (commit `e556073`)** :
  - A : `apply_renewal` refuse une cellule nulle ciblée (`INVALID_CELL`) avant toute mutation ; trois tests dédiés.
  - B : `grid_origin` doit être exactement égal à `world_min`, composante par composante, sans tolérance ; sept tests de rejet et d'égalité.
  - C : `design/02` harmonisé (`AquaticEnvironment`, `Dictionary` imbriqués, règle d'origine).
  - D : suivi corrigé (ce document).
- **Validation technique (exécutée après corrections)** : runner officiel et second runner à 348 assertions, 0 échec, code 0 ; `--check-only` des fichiers `src/environment/` et `src/data/cell.gd`, `aquatic_environment.gd` : code 0, sans avertissement.
- **Contrôle de sensibilité des corrections** : règle `≤` réintroduite → 10 échecs ; garde de cellule nulle retirée → erreurs runtime sur déréférencement nul. Fichier restauré à l'identique.
- **Démarrage headless** : non concluant. `--quit-after 5` affiche « no main scene defined » (attendu : aucune scène), mais le processus ne se termine pas dans 60 s et doit être tué. Ce n'est pas une validation de démarrage.
- **Mission finale #03** (sécurisation et clôture) :
  - stock existant négatif ou NaN : auparavant réécrit silencieusement (négatif) ou classé « débordement » ; désormais `INVARIANT_VIOLATION`, sans écriture ;
  - types incorrects dans le dictionnaire interne (clé texte, taux entier) : `INVALID_TYPE` (auparavant `INVALID_VALUE`) ;
  - limites flottantes caractérisées (1 ulp float32 sur chaque axe) : comportement conforme à la valeur stockée, aucun epsilon ;
  - tests : 150 assertions pour `TestEnvironmentGrid` ; 348 au total ; garde de stock existant mutée : 4 échecs, restaurée.
  - Non testable : `null` passé comme paramètre typé ou valeur de dictionnaire typé est refusé par le moteur **avant** la fonction (voir point 16) ; `Cell.substances = null` est refusé à l'affectation : état non constructible.
- **Commits** : `8bf7c77` (Implémentation 03 initiale) et `e556073` (corrections, CI), présents sur `origin/main`.

---

## 3 quinquies. Synchronisation documentaire énergétique (M-C.DOC, 2026-12-31)

Périmètre : documentaire uniquement. Aucun code ni test modifié. Aucune implémentation M-C.1 ou M-C.2 démarrée.

- **Décisions validées et reportées** : D1, D2, D4, D5, D6, D7, D8, D9, D10 (section 1 bis) ; D3 conservée.
- **Règles déjà spécifiées (documentées, non implémentées)** : bilan `reserves = clamp(reserves_debut + gain − dépense, 0, reserves_max)` (T-02) ; mortalité `reserves ≤ 0` (T-03) ; ordre des phases 7 à 10 (03 §4) ; dissipation non stockée.
- **Fonctionnalités implémentées (relevant de l'énergie)** : `MetabolicReaction` (champs énergétiques) ; `ReactionValidator` (validation énergétique, catégories à harmoniser, point 20 bis d) ; `MetabolismEngine.compute_xi_max` et `build_request` ; `ResourceAllocator` (branche `m1-impl-03-allocation`, fusionnée dans `origin/main` via PR #6 selon le propriétaire du projet).
- **Documentées mais non implémentées** : `EnergySystem` (`maintenance_cost`, `displacement_cost`, `compute_balance`) ; `MetabolismEngine.total_energy_gain`, `energy_dissipated`, `build_requests`, `compute_productions` ; `Organism` ; `SimulationConfig` ; `MovementSystem` ; `SimulationEngine` ; `commit_reactions` ; `RandomService` ; `SaveService` ; `EnergyBalanceResult` (02 §3.10).
- **Dépendances bloquantes** : `EnergySystem.maintenance_cost` et `displacement_cost` dépendent de `SimulationConfig` (non implémenté) ; `compute_balance` ne dépend d'aucun composant absent (scalaires seuls, D10) ; `total_energy_gain` dépend de `ResourceAllocator` et `MetabolicReaction` ; `run_cycle` dépend de `build_requests`, `compute_productions`, `commit_reactions` (contrat synchronisé, non implémenté), `RandomService` (01 §12.5), `SaveService`, `Organism` et `SimulationConfig`.
- **Points ouverts** : section 5, point 1 (tolérances des bilans matière) et point 20 bis (énergie).

---

## 4. Tests

- **Tests existants et exécutés** (Godot 4.8.stable, `tests/run_tests.ps1`, code de sortie 0 ; second runner également à 0) : `TestOpResult` (21), `TestSubstances` (19), `TestSubstanceRegistry` (37), `TestMetabolicReaction` (10), `TestReactionValidator` (111), `TestEnvironmentGrid` (150), `TestStockReading` (26), `TestMetabolismEngine` (76), `TestBuildRequest` (34), `TestResourceAllocator` (90), `TestRecalage` (37), soit 611 assertions (exécution du 2027-01-01, les deux runners à 0), toutes sur les classes de production. Les 150 assertions de `TestEnvironmentGrid` caractérisent encore le code float32.
- **Stubs retirés** : `tests/stubs/substance.gd` et `tests/stubs/substance_registry.gd` (Implémentation 01) ; `tests/stubs/metabolic_reaction.gd` et `tests/stubs/reaction_validator.gd` (Implémentation 02). Leurs `class_name` entraient en conflit avec la production, et leurs API retournaient des `String`/`bool`, non conformes à 03 §1.1.
- **Note de procédure** : après ajout de `class_name`, `godot --headless --path <projet> --import` reconstruit le cache de classes. Sans cela, les scripts de test ne résolvent pas les nouvelles classes.
- **Tests présents mais non exécutés** : `tests/fixtures/default_grid.gd` ne compile pas (`Vector3.new` introuvable en Godot 4.8).
- **Tests à écrire** : voir `design/04-strategie-tests-tdd.md` §6 (matrice de couverture) : neutralisation, bilan énergétique, abandon atomique du cycle, déterminisme, sauvegarde autonome et restauration invalide.
- **Note de procédure (Implémentation 03)** : les `Vector3` de Godot sont en float 32 bits ; les contrôles de débordement de la grille se font en float 64 bits (voir `design/03` §6).

---

## 5. Décisions encore ouvertes

1. **Tolérances numériques** : deux sujets distincts.
   - **Décidé — τ-01 (2026-12-30, ADR-0002)** : seuil de neutralisation `τ = 0` en M1 ; toute quantité strictement positive, finie et valide est exploitable ; stock négatif = violation d'invariant, jamais corrigé ; neutralisation des petites quantités désactivée en M1. Cette décision résout `read_stock` pour les stocks et la convention `stock = τ`.
   - **Encore ouvert** : tolérance des bilans matière ; valeur de `ε_dir`. La tolérance de `stock_final ≥ 0` n'existe plus : la comparaison `C ≤ Q` et le calcul `(Q − C) + P` sont exacts, sans clamp (point 21, CR-06 et CR-16). (Tolérance énergétique : **tranchée par D1**, comparaisons exactes, sans epsilon.) (`C_total ≤ Q` est résolu sans tolérance par recalage déterministe borné, 01 §9.3, décision M-B.2.) **Aucune valeur n'est inventée.** À finaliser avant l'implémentation du composant concerné (01 §9.3, 03 §10.1). Synthèse : `design/06-politique-numerique.md`.
2. **Asphyxie** (sujet 7) : périmètre M1 et seuil de mortalité associé non arbitrés.
3. **Catégorie d'erreur d'une référence de réaction inconnue** : `INVALID_CONFIG` retenu (catégorie existante). Aucune catégorie `UNKNOWN_REACTION` n'a été ajoutée ; à confirmer (03 §10.11).
4. **Dérivation des identifiants RNG** : fonction de dérivation non fixée, à documenter à l'implémentation (01 §12, 03 §2.I).
5. **Type de `SimulationConfig.grid`** : `AquaticEnvironment` (renommée, voir point 12), dont `cells` reste vide en configuration. Un type de géométrie distinct serait préférable ; non bloquant (03 §10.8).
6. **Nomenclature des réserves** : `reserves_initiales` désigne la réserve de début de cycle dans 01 §6.2 et §6.5, et le paramètre de création dans 01 §15.1. Pré-existant dans 01 (lecture seule) ; 03 utilise `reserves_debut`.
7. **Mécanisme `OpResult` / `try(r)` en GDScript** : **partiellement tranché** par l'Implémentation 01. `OpResult` est implémenté (`src/core/op_result.gd`) avec fabriques `ok`, `ok_empty`, `error`. La propagation se fait par `if r.is_error(): return r` ; aucun helper `try` n'a été ajouté (03 §10.10). À confirmer par validation humaine.
8. **Écarts numériques d'opération** : 01 §9.3 demande de les tracer séparément des neutralisations. Lieu et format de cette trace à décider (03 §10.7).
9. **Type ΔG « absent » (Implémentation 02)** : **tranché (D1)**. `ABSENT` ajouté à `DeltaGType` comme défaut ; 02 §3.2 mis à jour.
10. **Signature de `validate` / `validate_all`** : **tranché (D2)**. Registre en argument, conforme à 03 §2.B et §6 (03 §6 mis à jour).
11. **Sémantique de `limite_debit = 0`** : **tranché (D3)**. `0` = xi_max = 0 ; 02 §3.2 corrigé. Le comportement effectif reste à tester avec `compute_xi_max` (MetabolismEngine, non implémenté).
12. **Nom de la classe de l'environnement (Implémentation 03)** : `AquaticEnvironment` au lieu de `Environment`, car `Environment` est une classe native de Godot 4 qui ne peut pas servir de `class_name`. **À reporter dans 02 §3.5 et §3.6** (02 non modifié dans cette mission) ; décision à confirmer.
13. **Collections typées imbriquées (Implémentation 03)** : Godot 4.8 refuse `Dictionary[int, Dictionary[int, float]]`. Le conteneur externe est typé, le dictionnaire interne est non typé avec vérification à l'exécution. S'applique aussi à `commit_reactions` et `compute_productions` (03 §6). **À confirmer** : c'est un écart avec 03 §6.
14. **Règle d'origine de la grille** : résolue par l'arbitrage A3 de la synchronisation M1 : `grid_origin == world_min`, égalité stricte. 01 §9.1, 02 et 03 sont alignés en documentation. Le code actuel applique l'égalité stricte (correction B), en float32, non migré.
15. **Précision de la couverture** : pour le contrat cible, tranché par D4 (comparaison stricte des valeurs float64 représentées, sans tolérance géométrique). La caractérisation `world_max.x = 0.3` reste valable pour le code actuel, qui utilise des `Vector3` float32 et n'est pas encore migré.
16. **Paramètres nuls typés (mission finale #03)** : le moteur Godot 4.8 refuse un `null` passé à `Array[Cell]` ou à `Dictionary[int, Dictionary]`, et un non-dictionnaire comme valeur de ce dictionnaire, avant d'exécuter la fonction. Il n'y a donc pas d'`OpResult` ; le processus ne se termine pas. Pour le convertir en erreur catégorisée, il faudrait des paramètres non typés, ce qui change le contrat 03 §6. **Décision requise** ; non testé pour éviter de bloquer le runner.
17. **Entrées décimales — décision utilisateur validée (2026-12-30)** : limiter les nombres décimaux saisis (configuration, littéraux du code source et des tests) à **15 chiffres significatifs** au maximum ; rejet explicite au-delà, ou saisie sous forme de bits IEEE 754 en hexadécimal pour les valeurs nécessitant davantage de précision. Comptage proposé : zéros de tête et de fin de mantisse ignorés, exposant non compté. Mesure factuelle (Godot 4.8, `String.to_float` comparé à une référence correctement arrondie) : 15 chiffres significatifs, 0 désaccord sur 3 000 essais ; 16 chiffres, 135 désaccords sur 3 000 ; 17 chiffres, 790 désaccords sur 3 000. Cette mesure ne constitue pas une preuve universelle. **Cette règle est validée, mais non implémentée.**
18. **Décisions utilisateur validées — contrat numérique M1** :
  - **D1 — Géométrie et positions internes en float64** : positions et directions internes en float64 dès M1 ; `world_min`, `world_max`, `grid_origin`, `cell_size` et les calculs géométriques en float64 ; structures dédiées en GDScript, et non `Vector3`, comme représentation de référence interne.
  - **D2 — Float64 plutôt qu'entiers à pas fixe pour M1** : les entiers à pas fixe pourront être réexaminés si une exigence de couverture décimale exacte le justifie.
  - **D3 — Persistance** : les valeurs critiques sont persistées autoritativement sous forme de bits IEEE 754 hexadécimaux. Résultat expérimental rapporté : 0 écart sur 20 000 allers-retours sous Godot 4.8. Une représentation décimale lisible peut accompagner la valeur, mais elle est explicitement non autoritative.
  - **D4 — Couverture géométrique** : comparaison stricte des valeurs float64 effectivement représentées, sans tolérance géométrique implicite. Les tolérances des autres domaines restent régies par leur politique propre (01 §9.3).
  - **D5 — Compilation Godot en double précision** : étude séparée ; aucune migration globale prévue pour M1.
  - **Frontière avec les API Godot** : le modèle interne float64 ne dépend pas implicitement de la précision des types natifs (`Vector3`, `Transform3D`, API de physique, API d'export ou autres interfaces retournant des types natifs). Les conversions sont explicites, localisées aux frontières d'intégration, et ne remplacent jamais silencieusement les valeurs de référence internes. Les opérations géométriques nécessaires (produit scalaire, distance, normalisation) sont réimplémentées et testées dans les structures float64.
  - **Reproductibilité** : distinguer les opérations arithmétiques IEEE 754, `sqrt` (correctement arrondie par IEEE), et les fonctions transcendantes (`sin`, `exp`, non garanties identiques d'une plateforme à l'autre). La contraction FMA et la reproductibilité interplateforme sont des points à vérifier, non des garanties acquises.
  - **Synchronisation documentaire (2026-12-30)** : trois états distincts. (a) **Modifications documentaires effectuées** sur 01, 02, 03 et 04 (arbitrages A1 à A5, points 19 et 20), commitées dans `622f1e3` et, pour les corrections finales de 04, `e75041c`. (b) **Relecture intégrale effectuée** des trois documents 01 à 03 ; corrections de cohérence appliquées (identifiant RNG en tuplet, types imbriqués retirés du pseudo-code, valeurs de tolérance proposées retirées, `dt = 1.0 / 30.0` expression conforme, statuts) ; 04 a été relue et stabilisée. (c) **Validation humaine non accordée**. (d) **Migration du code et des tests non commencée**. `design/05` n'a pas été modifiée (point 20).
  - L'Implémentation 04 reste non commencée.
19. **Arbitrages de la mission de synchronisation M1 (contrat numérique)** : A1, périmètre de l'encodage exact : tout `float` autoritaire de l'état et de la configuration ; A2, format hexadécimal canonique : 16 caractères minuscules, chiffre le plus significatif en premier, signe de zéro préservé, NaN et ±∞ refusés, décodage exact des bits ; A3, `grid_origin == world_min` strict ; A4, conversion RNG `u = n × 2^-53` pour `0 ≤ n < 2^53` ; A5, pas de `sin`, `cos`, `exp` pour les directions déterministes M1, racine carrée autorisée, méthode de type Marsaglia privilégiée. Ces arbitrages sont ceux de la mission de synchronisation ; ils ne sont pas des décisions antérieures. Documentés dans 01 §9.0 et §12.5, 02 §8.3, 03 §10 ; non implémentés.
20 bis. **Points énergétiques ouverts après M-C.DOC** (non tranchés, aucune valeur inventée) :
   - (a) valeurs de production de `maintenance_cost_per_second`, `movement_cost`, `reserves_max`, `reserves_initiales`, `energie_attribuee_par_UR`, `fraction_recuperee`, `movement_speed` : aucune fixée (D2) ; `reserves_initiales` reste « À définir » dans 01 §15.1 ;
   - (b) correction D7 dans `ReactionValidator` (code et tests) : `energie_attribuee_par_UR < 0`, `fraction_recuperee` hors `[0, 1]` et `limite_debit < 0` renvoient désormais `INVALID_CONFIG` ; les valeurs non finies restent `INVALID_VALUE` (02 §6.1). Suite : 611 assertions réussies ;
   - (c) nomenclature `reserves_initiales` (01, protégé) vs `reserves_debut` (03) : pré-existant, non modifié ;
   - (d) 01 §3.1 et §15.1 (protégé) : `reserves_max` ne figure plus comme champ de l'organisme, conformément à D5 (correction M-C.DOC.2).
20. **Points ouverts après synchronisation** : (a) dérivation RNG : sélection des bits, ordre des tirages, rejet, normalisation (01 §12.5, 03 §10.12) ; (b) FMA et reproductibilité entre plateformes, à vérifier (01 §9.0, 03 §10.13) ; (c) frontières `Vec3d` → `Vector3`, à vérifier (03 §10.14) ; (d) entiers supérieurs à 2^53, dont `seed` (02 §8.3, 03 §10.17) ; (e) le nom `CellLookupSystem` n'existe dans aucun document ; le composant est `EnvironmentGrid` (03 §10.15) ; (f) nom de travail `Vec3d` (03 §10.16) ; (g) validation humaine des documents 01, 02, 03 et 04 : non accordée ; (h) `design/04` : synchronisée float64 (`622f1e3`, `e75041c`) ; les passages float32 y sont qualifiés d'historiques (04 §5.1, §7). La dette de `tests/fixtures/default_grid.gd` reste ouverte (04 §5.2) ; (i) code et 150 assertions de `TestEnvironmentGrid` : implémentation float32 actuelle, migration float64 à réaliser ; (j) identifiant RNG : tuplet `(seed, organism.id, cycle, event_type, context_index)` dans 01, 02 et 03, la notation « + » étant abandonnée ; (k) statut « VALIDÉ » de 01 (V2.5.2) : à reconfirmer après la synchronisation.
21. **Contrat `commit_reactions` (CR-01 à CR-17, synchronisé le 2027-01-01 ; 03 §2.C, §2.D ; 04 §5.3.G)**. Décisions intégrées : orientation A ; dictionnaires agrégés en entrée, sans réagrégation ; `C ≤ Q` exact ; `(Q − C) + P` ; union des clés ; validation complète avant écriture, sans mutation partielle ; `INVARIANT_VIOLATION` pour consommation > stock et pour quantité négative ou non finie dans les dictionnaires ; `NUMERIC_OVERFLOW` pour débordement de calcul ; réaction inconnue détectée en amont (`INVALID_CONFIG`) ; aucun clamp ni tolérance. **Décisions validées par l'utilisateur, intégrées le 2027-01-01** : (a) retour `OpResult.ok(n)` où `n` est le nombre de couples `(cell_id, substance_id)` dont la valeur finale diffère exactement de l'initiale (comparaison float64, sans tolérance ; clé absente non créée si le résultat reste nul), `OpResult.ok_empty()` si `n = 0` ; (b) contrat de `compute_productions` : ordre canonique `(cell_id, organism_id, reaction_id)`, contribution `xi_effective × coefficient_produit`, accumulation float64 séquentielle, `NUMERIC_OVERFLOW`, `INVARIANT_VIOLATION` pour `xi_effective` invalide, `INVALID_CONFIG` pour réaction introuvable ou clé de `reactions_by_id` ne correspondant pas à l'identifiant de la réaction. **Restent ouverts** : implémentation de `compute_productions` et de `commit_reactions` (non commencées) ; validation humaine du contrat.

---

## 6. Points bloquants

- **Implémentation 04** : non entamée. Le seuil τ est décidé (τ = 0, τ-01, ADR-0002) ; restent bloquants les points ouverts du point 1 de la section 5 (`ε_dir`, bilans matière ; `stock_final ≥ 0` résolu sans tolérance, point 21 ; `C_total ≤ Q` résolu par recalage, M-B.2). Aucune valeur inventée.
- **Validation documentaire** : aucun point bloquant. Les décisions nécessaires sont tranchées (A, B, C, D).
- **Implémentation** : `EnvironmentGrid.read_stock` est implémenté (M-A) ; il n'est plus bloqué par le seuil τ (τ = 0, ADR-0002). `EnvironmentGrid.commit_reactions` : implémenté selon le contrat synchronisé (point 21) ; validation humaine non accordée. `MetabolismEngine.compute_productions` : implémenté (PR #9). Aucune tolérance matière ne bloque `commit_reactions` pour `stock_final ≥ 0`.
- **Code de test** : `tests/fixtures/default_grid.gd` ne compile pas. Non chargé par les runners, non modifié dans cette mission ; à corriger ou supprimer avant son utilisation.

---

## 7. Synthèse des décisions humaines intégrées

- Persistance : sauvegarde JSON autonome (décision A).
- Erreurs : abandon complet du cycle, sans mode dégradé (décision B).
- Restauration : refus de toute sauvegarde non conforme, sans restauration forcée ni valeur par défaut (décision C).
- Indexation : `cell_id = x + grid_dims.x * (y + grid_dims.y * z)` partout (décision D).
- Contrat numérique M1 (points 17 et 18 de la section 5) : règle des 15 chiffres décimaux et décisions D1 à D5 validées ; implémentation non commencée.
- Arbitrages de synchronisation M1 (point 19) : A1 à A5, documentés dans 01, 02 et 03.

Les décisions A à D ci-dessus sont **validées par l'utilisateur** : elles ne sont pas des propositions.

---

## 8. Prochaines étapes

0. Validation humaine des documents 01, 02, 03 et 04 après synchronisation float64 (points 18 à 20). La synchronisation de `design/04` est effectuée (commits `622f1e3`, `e75041c`).
1. Validation humaine finale des documents 02, 03, 04, 05 et de ce suivi, et validation de l'Implémentation 03 (points 12 et 13 de la section 5).
2. Validation humaine des contrats `compute_productions` et `commit_reactions` (section 5, point 21) ; ces deux fonctions sont implémentées (PR #9 et implémentation `commit_reactions`). Restent à arbitrer, car non couverts par les décisions déjà prises : les tolérances des bilans matière et `ε_dir` (section 5, point 1). `read_stock` est implémenté (M-A) et débloqué par τ = 0 (ADR-0002). Puis décision sur l'asphyxie (point 2).
3. Validation des points 12 à 14 et 16 (nom `AquaticEnvironment`, collections imbriquées, règle d'origine, paramètres nuls typés). Le point 15 (précision de la couverture) est tranché pour le contrat cible par D4 ; reste à réaliser la migration de `test_environment_grid.gd`, qui caractérise encore le code float32. Le document 02 a déjà été harmonisé (correction C) ; cette harmonisation reste à valider.
4. Implémentation incrémentale, milestone par milestone, à partir du socle validé ; tests écrits avant le code (TDD, 04 §4).
5. Mesures de performance (sujet 11) une fois le socle fonctionnel.

---

## 9. Références

- `design/01-organisme-unicellulaire.md` (V2.5.2, validé)
- `design/02-modele-donnees-et-persistance.md`
- `design/03-interfaces-composants.md`
- `design/04-strategie-tests-tdd.md`
- `design/05-sources-substances-environnement.md` (V2.6.0, validé)
- `M1_Corrective_Report.md` (historique des corrections)
- `docs/ADR/0001-architecture-m0.md` (architecture M0)
