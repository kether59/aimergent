# AIMERGENT — Mission corrective M1 #2 : Rapport correctif

## État Git initial

- Branche : main
- Dernier commit avant mission : cfa6f7a (push de l'utilisateur, mission #1)
- État : working tree sale, modifications non commitées (pas de commit, pas de push dans le cadre de cette mission)
- HEAD : cfa6f7a upadte and add test / TDD

---

## Liste exacte des fichiers modifiés

| Fichier | Type | Modifications |
|---------|------|----------------|
| docs/milestones/M1/M1_In_Progress.md | Documentation | Réécriture complète : numérotation propre §1–§11, contradictions résolues, décision RNG Option 2 arbitrée confirmée, grille 3D régulière confirmée, "prochaines étapes" ne redemande plus de finaliser des décisions déjà arbitrées. |
| docs/milestones/M1/design/02-modele-donnees-et-persistance.md | Documentation | Correction pseudo-types GDScript 4.x (`Optional[Substance]`→signalé avec `null`, `Dict{substance_id:float}`→`Dictionary[int,float]`, `List<…>`→`Array[…]`, `Vector3?`→`Vector3` ou `null` documenté, `None`→`null`, suppression du passage "Décisions encore ouverts" → "Décisions résolues (suite)", remplacement du dernier segment). Suppression des références à un état RNG persistant (SimulationState sans `rng_state`, stratégie Option 2). |
| docs/milestones/M1/design/03-interfaces-composants.md | Documentation | Correction pseudo-types (`Optional`/`Dict`/`List`/`Vector3?`/`None`), correction `RandomService` (pas d'état RNG persistant), correction invariants de restauration, correction `apply_allocation` retour `void`. |
| docs/milestones/M1/design/04-strategie-tests-tdd.md | Documentation | Ligne 32 : "stratégie RNG encore ouverte" → "stratégie RNG Option 2 (génération déterministe par événement)". |
| tests/test_harness.gd | Infrastructure de test | Ajout de `expected_assertions()` convention côté runners (détection des tests interrompus sans mécanisme d'exceptions GDScript). |
| tests/test_runner_main.gd | Runner officiel | Réécriture : comptage assertions via TestHarness, zéro-assertion → INVALID, script non chargeable/non instanciable/sans `run_test()` → échec, comparaison assertions réelles vs déclarées (détecte interruption), `quit(0)`/`quit(1)`, documentation de la limite GDScript (pas d'exceptions). |
| tests/test_runner.gd | Runner alternatif | Réécriture identique à `test_runner_main.gd` (convention commune), étend SceneTree, `_initialize()` comme point d'entrée. |
| tests/run_tests.ps1 | Script PowerShell | Réécriture : ordre de résolution Godot (`-GodotExe` → `GODOT_EXE` → `godot` dans PATH → replis), vérification version réelle (`^4\.8` sinon refus, code 1), exécution headless, propagation fidèle de `$LASTEXITCODE`, aucun chemin personnel codé en dur. |
| tests/stubs/reaction_validator.gd | Stub (un test seulement) | Extension Option A : règles structurelles minimales (§6.1 doc 02) : ≥1 réactif, ≥1 produit, coefficients strictement > 0, aucun doublon intra-liste de `substance_id`. Règles non implémentées listées explicitement en commentaire. |
| tests/unit/data/test_substances.gd | Test unitaire | Réécriture : 11 assertions (4 création + 1 enregistrement + 1 récupération + 2 identifiant inexistant + 1 doublon + 2 validation de référence), assertions redondantes supprimées. |
| tests/unit/validation/test_reaction_validator.gd | Test unitaire | Réécriture : 6 assertions couvrant les 5 règles implémentées du stub + la réaction valide. NOTE imprimée listant les règles non couvertes. |

---

## Défauts trouvés et corrections apportées

### 1. Contradictions documentaires sur l'arbitrage RNG (doc 01, 02, 03, 04, M1_In_Progress)
**Défaut** : plusieurs documents indiquaient encore que la stratégie RNG était "ouverte", qu'un état RNG devait être sauvegardé/restauré, ou que des arbitrages étaient en attente. Doc 04 affirmait "stratégie RNG encore ouverte".
**Correction** : confirmation explicite de l'Option 2 (génération déterministe par événement, pas d'état `rng_state` persistant ; reproductibilité par graine + identifiants d'événements `seed + organism.id + cycle + event_type + context_index`) dans docs 01 (déjà fait mission #1, M1_In_Progress), 02, 03, 04 et M1_In_Progress. Doc 02 section "Décisions encore ouverts" rebaptisée "Décisions résolues (suite)". Doc 04 ligne 32 corrigée.

### 2. Pseudo-types non GDScript 4.x (doc 02, doc 03)
**Défaut** : `Optional[Substance]`, `Dict{substance_id: float}`, `List<Tuple<int, float>>`, `Vector3?`, `None`, `List<string>` utilisés comme types dans les signatures et la documentation.
**Correction** : remplacés par syntaxe GDScript 4.x valide (`Dictionary[int, float]`, `Array[Array]`, `Array[Dictionary]`, `String = ""` / `float = 0.0` pour les optionnels, `null` sans `?`), et cas purement conceptuels identifiés comme pseudo-code non directement traduisible.

### 3. Références à un état RNG persistant (doc 02, doc 03)
**Défaut** : mentions d'un état RNG restauré ou conservé, incompatibles avec l'arbitrage Option 2.
**Correction** : suppressions/réformulations (SimulationState sans `rng_state`, invariants de restauration sans "y compris RNG", RandomService sans état persistant).

### 4. Détection des tests interrompus (infrastructure de test)
**Défaut** : GDScript 4.x n'a pas d'exceptions ; une erreur d'exécution dans un test interrompt la fonction sans que le runner puisse l'intercepter. Un test interrompu après des assertions passantes pouvait être annoncé "PASS".
**Correction** : convention `expected_assertions()` déclarée par chaque test ; le runner compare les assertions réellement enregistrées au nombre déclaré. Toute incohérence (dont interruption avant la fin) → INVALID/échec, jamais annoncé "PASS". Documenté dans l'en-tête des runners.

### 5. Couverture partielle des tests (stubs uniquement)
**Défaut** : les seuls tests exécutés couvrent des stubs (registre de substances, validateur de réaction minimal), pas le moteur biologique M1.
**Correction** : précisé comme limitation dans ce rapport ; aucune couverture du moteur M1 revendiquée.

---

## Couverture des tests exécutés

**Environnement d'exécution** : Godot 4.8.stable.official.6b1d9928d, mode headless, runner officiel `test_runner_main.gd` (SceneTree, `_initialize()`).

### TestSubstances (stub SubstanceRegistry) — 11 assertions, 0 échec
| Catégorie | Assertions | Scénarios couverts |
|-----------|------------|--------------------|
| Création | 4 | id, name, formula, unit |
| Enregistrement | 1 | `register()` retourne "OK" |
| Récupération | 1 | `get_substance(1) != null` |
| Identifiant inexistant | 2 | `get_substance(999) == null`, `get_substance(0) == null` |
| Doublon | 1 | `register()` détecte l'ID double ("ID duplicate") |
| Validation de référence | 2 | référence valide acceptée, référence inconnue rejetée |

### TestReactionValidator (stub ReactionValidator — Option A) — 6 assertions, 0 échec
| Catégorie | Assertions | Scénarios couverts |
|-----------|------------|--------------------|
| ≥1 réactif | 1 | sans réactif → invalide |
| ≥1 produit | 1 | sans produit → invalide (spécification doc 01 §196) |
| Coefficient > 0 | 1 | coefficient 0.0 → invalide |
| Doublon intra-réactifs | 1 | `substance_id` répété → invalide |
| Doublon intra-produits | 1 | `substance_id` répété → invalide |
| Réaction valide | 1 | réactifs et produits → valide |

### Règles du stub non couvertes (non implémentées, non testées)
Existence des `substance_id` dans le registre global, unicité du `reaction_id`, cohérence des champs ΔG, `fraction_recuperee` ∈ [0, 1], `limite_debit` ≥ 0, `conditions` vide en M1, solde net nul avec `energie_attribuee_par_UR > 0`.

### Total exécuté
- **17 assertions réussies**, 0 échec, code de sortie 0 (observé via `run_tests.ps1` et runner direct).
- Répartition : TestSubstances 11 + TestReactionValidator 6.
- Aucun test du moteur biologique M1 (métabolisme, concurrence, cycle, mortalité, reproduction) n'est implémenté.

---

## Vérifications négatives effectuées (contrôle)

| Scénario | Résultat observé |
|----------|------------------|
| Test sans aucune assertion | `INVALID`, non compté comme succès |
| Script sans `run_test()` | échec détecté par le runner |
| Script absent / non chargeable | `FAILED to load script`, échec |
| Test interrompue en cours (erreur runtime après 1 assertion sur 2 déclarées) | comptage 1/2 ≠ déclaré → rejeté, jamais annoncé "PASS" |
| Assertion délibérément fausse | échec compté, runner exit 1 |
| `run_tests.ps1` avec Godot 4.8 | exécution réussie, exit 0 |
| `run_tests.ps1` avec version incompatible (4.7 simulée) | refus avant exécution, exit non-nul |

---

## État de cohérence documentaire

| Document | État |
|----------|------|
| 01-organisme-unicellulaire.md | RNG Option 2 arbitrée, grille confirmée (décisions non rouvertes, lecture seule cette mission) |
| 02-modele-donnees-et-persistance.md | Pseudo-types corrigés, RNG sans état persistant, cohérent avec doc 01/03 |
| 03-interfaces-composants.md | Pseudo-types corrigés, RandomService conforme Option 2, cohérent avec doc 01/02 |
| 04-strategie-tests-tdd.md | Ligne 32 corrigée (Option 2, plus "encore ouverte") |
| M1_In_Progress.md | Réécrit, état réel du dépôt, pas de demande de finalisation d'arbitrages déjà clos |

---

## Conclusion

### A — CORRECTIONS TERMINÉES — INFRASTRUCTURE DE TESTS VALIDÉE (couverture stubs uniquement)

Toutes les corrections documentaires et d'infrastructure sont terminées. Les tests ont été réellement exécutés sous Godot 4.8 (17/17 assertions, exit 0) et les comportements de détection d'échec ont été vérifiés par scénarios négatifs contrôlés. **Aucune couverture du moteur biologique M1 n'est revendiquée** : seuls deux stubs sont testés ; les tests fonctionnels du moteur (métabolisme, concurrence, cycle biologique, mortalité, RNG/reproductibilité implémentée) restent à écrire.
