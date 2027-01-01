# AIMERGENT — Mission M1 : Stratégie de tests TDD

**Auteur** : OpenCode
**Date de mise à jour** : 2027-01-01 (synchronisation `commit_reactions` ; statut de fond du 2026-12-30 inchangé)

**Statut (2026-12-30)** :
- synchronisation documentaire numérique float64 : **effectuée** ; stabilisation documentaire de cette conception : **effectuée** à cette date ;
- validation humaine : **non accordée** ; cette conception n'est **pas** déclarée validée ;
- contrat numérique float64 (01 §9.0, 02 §5.6, 03 §2.C), décisions D1 à D5 et règle des 15 chiffres significatifs : **validés par l'utilisateur, non implémentés** (`M1_In_Progress.md`, points 17 et 18) ; décision **τ-01** (2026-12-30, ADR-0002) : `τ = 0` en M1, neutralisation désactivée, non implémentée ;
- migration float64 du code et des tests : **non implémentée** ; tests float64 décrits ci-dessous : **non écrits, non exécutés** ; les tests marqués « à écrire » ou « bloqué » n'existent pas ;
- résultats historiques (348 assertions, implémentation float32, commit `e556073`) : **conservés séparément en §9.2** ; ils ne valident pas le contrat float64.
- contrat `commit_reactions` (CR-01 à CR-17, 2027-01-01) : **synchronisé** dans 03 §2.C et §2.D ; matrice de tests §5.3.G ; tests **non écrits, non exécutés** ; validation humaine non accordée.

---

## 1. Framework retenu et justification

**Solution retenue : scripts de test GDScript exécutés via un `SceneTree` headless.**

- Compatible Godot 4.x nativement, sans dépendance externe (GUT non retenu : ajoute une dépendance pour un besoin simple).
- Exécution headless avec `--headless`.
- Chaque fichier de test étend `RefCounted`, expose `run_test(t: TestHarness)` et `expected_assertions() -> int`.
- `TestHarness` (`tests/test_harness.gd`) enregistre les assertions via `ok(condition, label)` et `eq(actual, expected, label)` et compte les réussites et les échecs.
- `assert()` GDScript n'est pas utilisé pour les tests : il n'interrompt pas l'exécution hors mode debug.

---

## 2. Point d'entrée réel du runner

| Fichier | Rôle | Utilisé aujourd'hui ? |
|---------|------|-----------------------|
| `tests/run_tests.ps1` | Script PowerShell : résout l'exécutable Godot, vérifie la version 4.8, lance le runner officiel, propage le code de sortie. | **Oui** : point d'entrée officiel. |
| `tests/test_runner_main.gd` | Runner officiel (SceneTree) : liste des suites, contrôle des déclarations, comptage, code de sortie. | **Oui** : lancé par `run_tests.ps1`. |
| `tests/test_runner.gd` | Runner alternatif (SceneTree), même convention, avec sa propre liste de suites. | **Oui**, en CI uniquement (`ci.yml`), pas via `run_tests.ps1`. Les deux runners sont conservés provisoirement (§8). |

### 2.1 Commandes

**Script officiel** (depuis la racine du dépôt) :

```powershell
powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 -GodotExe "<chemin>\Godot_v4.8-stable_win64_console.exe"
```

Ordre de résolution de l'exécutable : paramètre `-GodotExe`, puis variable d'environnement `GODOT_EXE`, puis commande `godot` du PATH. Aucun chemin par défaut n'est utilisé. La version doit commencer par `4.8` (cohérente avec `project.godot`).

**Exécution directe** :

```powershell
& "<chemin>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/test_runner_main.gd
```

**Code de sortie** : `0` si toutes les assertions réussissent et que tous les tests sont valides ; `1` sinon (échec d'assertion, script non chargeable, non instanciable, déclaration `expected_assertions()` absente ou incohérente, nombre d'assertions différent du nombre déclaré).

**CI** (`.github/workflows/ci.yml`) : hygiène du dépôt, vérification syntaxique Godot 4.8 Linux headless (`--check-only`, hors `tests/fixtures/*`), import, deux runners de tests, lint des workflows (actionlint). **Limites** : la CI ne démarre pas le projet complet (aucune scène n'existe) ; `.github/workflows/pr-validation.yml` est présent mais **n'a pas encore été éprouvé** par une pull request réelle.

---

## 3. Arborescence réelle

```text
tests/
├── run_tests.ps1               # point d'entrée PowerShell
├── test_runner_main.gd         # runner officiel (voir §2)
├── test_runner.gd              # runner alternatif (voir §2)
├── test_harness.gd             # TestHarness : ok(), eq(), compteurs
├── fixtures/
│   └── default_grid.gd         # fixture de grille : ne compile pas (dette, §5.2), non chargée par les runners
└── unit/
    ├── core/test_op_result.gd
    ├── data/test_substances.gd
    ├── data/test_substance_registry.gd
    ├── data/test_metabolic_reaction.gd
    ├── environment/test_environment_grid.gd
    └── validation/test_reaction_validator.gd
```

Les fichiers `*.gd.uid` accompagnent chaque script. Les dossiers `tests/integration/`, `tests/scientific/` et les sous-dossiers `unit/metabolism/`, `unit/movement/`, `unit/energy/` mentionnés dans une version antérieure n'existent pas.

**Depuis l'Implémentation 02** : tous les tests de `tests/unit/` s'exécutent sur les **classes de production** (`src/`). Les stubs ont été retirés du suivi Git : leurs `class_name` entraient en conflit avec la production, et leurs API (retours `String` et `bool`) ne respectaient pas les contrats `OpResult` de 03 §1.1. Un dossier `tests/stubs/` vide subsiste localement ; il n'est pas suivi par Git et ne contient aucun fichier.

---

## 4. Convention TDD (obligatoire)

1. Écrire un test décrivant un comportement attendu, issu d'une exigence de conception.
2. Vérifier qu'il échoue pour la raison attendue.
3. Implémenter le minimum nécessaire.
4. Vérifier que le test passe.
5. Refactoriser sans changer le comportement.
6. Relancer toute la suite.
7. Conserver les tests de non-régression.

Les tests vérifient les exigences de conception (01, 02, 03, 05), pas l'implémentation actuelle.

---

## 5. État des tests

### 5.1 Résultats historiques : suites actuelles (float32, avant migration)

Implémentation actuelle, avec géométrie en `Vector3` (float32). Ces suites sont conservées comme information historique et **ne valident pas** le contrat numérique float64 (01 §9.0, 02 §5.6). Totaux et conditions d'exécution : §9.2. Chaque suite est déclarée avec un nombre d'assertions exact ; le runner signale `INVALID` en cas d'écart.

| Suite | Fichier | Assertions déclarées / enregistrées | Résultat historique | Ce qu'elle vérifie |
|-------|---------|-------------------------------------|---------------------|--------------------|
| `TestOpResult` | `tests/unit/core/test_op_result.gd` | 21 / 21 | PASS | Statuts, catégories d'erreur, valeur nulle interdite en OK. |
| `TestSubstances` | `tests/unit/data/test_substances.gd` | 19 / 19 | PASS | `Substance` : identifiant ≥ 1, nom non vide, unité `UQS`. |
| `TestSubstanceRegistry` | `tests/unit/data/test_substance_registry.gd` | 37 / 37 | PASS | Registre : unicité, lecture par copie (encapsulation), substances inconnues. |
| `TestMetabolicReaction` | `tests/unit/data/test_metabolic_reaction.gd` | 10 / 10 | PASS | Valeurs par défaut de `MetabolicReaction` (ΔG `ABSENT`, limites `NAN`). |
| `TestReactionValidator` | `tests/unit/validation/test_reaction_validator.gd` | 111 / 111 | PASS | `ReactionValidator` (01 T-17, T-19) : structure, coefficients, doublons, substances inconnues, cas de la matrice ΔG de 01 T-17 (comptage de combinaisons non vérifié), `fraction_recuperee`, `limite_debit` (0, positif, négatif, NaN, infini), solde net. |
| `TestEnvironmentGrid` | `tests/unit/environment/test_environment_grid.gd` | 150 / 150 | PASS (historique, float32) | `AquaticEnvironment` / `EnvironmentGrid` en `Vector3` : géométrie (T-18), règle `grid_origin = world_min` exacte sur chaque axe (correction B), débordements, indexation position → `cell_id` (T-11, bornes semi-ouvertes, `world_max`), refus hors volume, renouvellement (addition, atomicité, taux invalides, débordement, cellule nulle sans mutation partielle, correction A), invariants de stock (stock existant négatif ou NaN → `INVARIANT_VIOLATION`, sans écriture), types incorrects dans le renouvellement (`INVALID_TYPE`). |

**Note C1 (caractérisation float32)** : `TestEnvironmentGrid` contient des cas « 1 ULP float32 par axe » (`_test_float_boundaries`) et un cas décimal (`world_max = 0.3`, cellule 0,1 × 3). Ils décrivent l'implémentation actuelle en `Vector3` float32. **Ce ne sont pas des critères du contrat cible**, où la couverture est une comparaison stricte des valeurs float64 représentées (01 §9.0, D4). Ils sont remplacés par des cas float64 (§7.2) ; leur sort (suppression ou caractérisation conservée) reste listé en §8.

Ces suites testent les classes de production avec des données abstraites (identifiants 1, 2, 3, valeurs de test). Elles ne fixent aucune valeur biologique ni seuil de tolérance.

### 5.2 Tests présents mais non exécutés

- `tests/fixtures/default_grid.gd` : non chargé par les runners, donc non exécuté. Le chargement direct avec Godot 4.8 (`--check-only`) affiche des erreurs de parse (`Cannot find member "new" in base "Vector3"`, idem `Vector3i`). Le code de sortie de cette vérification n'a pas été relevé. Elle est exclue de la vérification syntaxique de la CI.
- **Dette technique** : la fixture ne compile pas. **Tâche à réaliser** : la corriger (migration vers `Vec3d` ; `Vector3i` reste pour les entiers) avant toute utilisation. **Elle est conservée, non supprimée.** Correction de code de test, hors périmètre de cette conception documentaire.

### 5.3 Tests prévus, non implémentés (à écrire)

Les blocs marqués « implémenté » renvoient à des suites qui existent (§5.1, §9.2) mais dont les cas restent à compléter. Les autres tests n'existent pas. Chaque bloc renvoie à l'exigence source. Les tests dépendant d'une décision humaine ou d'un composant absent sont signalés **[bloqué]**.

#### 5.3.1 Comportements de moteur (hors contrat numérique)

1. **Allocation concurrente** (03 §2.E, 05 §6.3, 01 T-09) **[ResourceAllocator implémenté (M-B) ; cas à compléter]**
   - Les demandes de plusieurs organismes d'une même cellule forment un seul agrégat par couple `(cell_id, substance_id)`.
   - Deux organismes dans deux cellules différentes ne partagent aucun stock (03 §9.3).
   - `f = 0` si `D = 0` ; `f = 1` si `0 < D ≤ Q` ; `f = Q / D` si `D > Q`.
   - Le résultat ne dépend pas de l'ordre d'entrée (tri canonique `cell_id`, `organism_id`, `reaction_id`).
2. **Réactifs multiples** (05 §6.4 et §6.8, 03 §9.2 et §9.6) **[ResourceAllocator implémenté (M-B) ; `MetabolismEngine.build_requests` non implémenté]**
   - Un seul `ξ_effectif` par réaction pilote la consommation de tous ses réactifs : `C(r, s) = ξ_effectif × a(r, s)`.
   - Un réactif absent ou neutralisé donne `ξ_effectif = 0` : aucune consommation, aucune production.
3. **Avancement unique par réaction** (03 §2.E étape 4, 01 T-06, T-08) **[bloqué : `MetabolismEngine` non implémenté]**
   - `ξ_effectif = min_s ξ_alloué(r, s)`.
   - Invariant : `0 ≤ ξ_effectif ≤ ξ_max ≤ limite_debit`.
   - `limite_debit = 0` donne `ξ_max = 0`.
4. **Stock exploitable et absence de neutralisation en M1** (01 §9.3, T-07, T-14 ; 03 §2.C, §9.5 ; décision τ-01, ADR-0002) — `τ = 0` ; ces tests sont à écrire, `read_stock` étant implémenté (M-A).
   - Stock strictement positif, fini et valide : `exploitable = stock`, `neutralized = 0`, stock comptable inchangé.
   - Stock nul : `exploitable = 0`, aucune ressource disponible.
   - Stock négatif : `INVARIANT_VIOLATION`, sans correction silencieuse.
   - Aucune quantité positive n'est supprimée ou ignorée par un seuil.
   - Les tests de neutralisation sous un seuil, multi-cycles et de valeurs proches d'un seuil ne s'appliquent qu'à un éventuel `τ > 0` futur, non décidé **[non applicable en M1]**.
5. **Renouvellement** (05 §7.3, 03 §4 phase 5) : une partie est déjà couverte en float32 (`test_environment_grid.gd`, §6).
   - Appliqué après les réactions, une seule fois par cycle.
   - Taux nul : aucun changement.
   - Taux positif : le stock évolue selon l'addition float64 définie par le contrat numérique. Le résultat doit rester fini ; tout débordement provoque une erreur `NUMERIC_OVERFLOW`, sans saturation ni publication d'un état partiel.
   - Cellule ou substance inconnue : erreur de validation.
6. **Bilan énergétique** (01 T-02 à T-05 ; 02 §3.10 ; 03 §2.G, §4 phase 10) **[bloqué : `EnergySystem` non implémenté]**
   - `EnergySystem.compute_balance(reserves_debut, gain, depense, reserves_max)` est **pur** (D10) : aucun `Organism` en entrée ; test de non-mutation des entrées scalaires et de l'état appelant.
   - `reserves_finales = clamp(reserves_debut + gain − dépense, 0, reserves_max)`, appliqué une seule fois (T-02).
   - Maintenance prélevée même sans déplacement.
   - Déplacement contre une limite du monde : `distance_réelle` peut être nulle, coût nul.
   - `reserves_finales ≤ 0` : `alive = false` (T-03). Comparaison **exacte** en float64, sans epsilon (D1). Cas de frontière testés : `reserves_finales = 0` exactement (mort) ; valeur strictement positive la plus petite représentable (vivant).
   - Aucun epsilon sur le bornage à `reserves_max` ni sur le seuil de mortalité (D1).
   - Débordement : tout produit, somme ou bilan intermédiaire non fini produit `NUMERIC_OVERFLOW`, sans saturation ni valeur de substitution (D6). Grandes magnitudes finies : résultat exact attendu ou `NUMERIC_OVERFLOW`, jamais une valeur saturée.
   - Classification des erreurs (D6, D7, D9) : `INVALID_VALUE` pour valeur fournie non finie ; `INVALID_CONFIG` pour `maintenance_cost_per_second`, `movement_cost` ou `reserves_max` invalide ; `NUMERIC_OVERFLOW` pour un intermédiaire non fini ; `INVARIANT_VIOLATION` pour incohérence interne.
   - Critères de tests pour `total_energy_gain` et `energy_dissipated` (D8, D9), à implémenter avec ces fonctions :
     - `xi_effective` négatif dans un `AllocationResult` → `INVARIANT_VIOLATION` (jamais `INVALID_VALUE`) ;
     - `xi_effective` non fini dans un `AllocationResult` → `INVARIANT_VIOLATION` ;
     - `allocation.reaction_id` différent de `reaction.reaction_id` dans `energy_dissipated(allocation, reaction)` → `INVALID_REQUEST` (combinaison d'arguments incohérente, l'allocation interne pouvant être valide) ;
     - réaction absente de `reactions_by_id` → `INVALID_CONFIG` ;
     - produit ou somme non fini résultant d'un calcul → `NUMERIC_OVERFLOW` ;
     - aucune double comptabilisation d'un même triplet (organisme, réaction, cellule).
   - Atomicité (D4) : en cas d'erreur de `compute_balance`, aucun résultat partiel n'est retourné ; l'appelant ne modifie pas l'organisme. Test : comparaison profonde de l'organisme avant et après une erreur.
   - Fixtures de test : valeurs locales explicites, non normatives (D2). Aucune valeur de production n'est testée comme valeur validée.
7. **Abandon atomique du cycle** (03 §1.1 règle 5 et §4 ; décision humaine B) **[bloqué : `SimulationEngine` non implémenté]**
   - Une erreur dans n'importe quelle phase renvoie `ERROR`.
   - L'état `initial` reste identique après l'appel (comparaison profonde).
   - Aucune cellule ni aucun organisme modifié n'est publié.
8. **Déterminisme dans une configuration** (01 §12.1, §12.4 ; 03 §2.E, §2.I) **[bloqué : `RandomService` non implémenté]**
   - Identifiant d'événement **complet** : tuplet `(seed, organism_id, cycle, event_type, context_index)`, avec `event_type = "direction_renewal"` pour un renouvellement de direction (01 §12.1 ; 03 §2.I). Aucune somme arithmétique entre ces composantes.
   - Même tuplet, même direction. Un tuplet différant par un seul champ doit donner un identifiant différent : cette propriété de non-collision dépend de la dérivation, non arbitrée (§8).
   - Deux exécutions d'un même scénario dans le même environnement : résultats identiques.
   - Ordre d'entrée sans effet (T-09).
   - **Ce test ne vérifie pas la reproductibilité entre plateformes** (§5.3.E).
9. **Restauration invalide ou incompatible** (02 §8.1 et §8.2 ; décisions B et C ; 03 §9.8) **[bloqué : `SaveService` non implémenté]**
   - `save_format_version` absent ou différent de 1 : `FORMAT_UNKNOWN`.
   - `engine_version` différent : `FORMAT_INCOMPATIBLE`.
   - Champ obligatoire absent : `MISSING_FIELD`, aucune valeur par défaut injectée.
   - Valeur négative : `INVALID_VALUE` ; valeur float64 non finie : voir §5.3.F.
   - Substance inconnue : `UNKNOWN_SUBSTANCE`.
   - `cell_id` hors plage ou nombre de cellules ≠ N : `INVALID_CELL`.
   - Référence de réaction inconnue : `INVALID_CONFIG`.
   - `Organism` ne porte pas de champ `reserves_max` (D5) : aucun test de cohérence entre deux sources ; la seule borne testée est `config.reserves_max`.
   - Fichier source non modifié, aucun `SimulationState` retourné.

Autre test à écrire, sans bloc dédié : `MovementSystem.move` (01 T-05, T-16 ; le clamp aux bornes du monde relève de ce composant, 01 §10.3) **[bloqué : composant non implémenté]**.

#### 5.3.G Commit et agrégation amont (03 §2.C, §2.D, §2.E ; CR-01 à CR-17)

Matrice TDD du contrat `commit_reactions`, synchronisée le 2027-01-01. **Tests écrits et passés (TestCommitReactions, 142 assertions, 2027-01-01).** Chaque test est attribué au composant qui porte le calcul : `commit_reactions` ne teste jamais une agrégation qu'elle n'effectue pas (CR-05). Colonne « Absence de mutation » : toutes les cellules restent identiques après erreur.

| # | Cas | Composant testé | Préconditions | Entrée | Attendu | Catégorie | Absence de mutation |
|---|---|---|---|---|---|---|---|
| 1 | Allocation unique | `ResourceAllocator` puis `commit_reactions` (chaîne) | Cellule avec S = 5 | C = 2, P = 0 | `OK(1)`, S = 3 | — | — |
| 2 | Allocations multiples, même cellule et substance | `ResourceAllocator` (agrégation D et consommation) | Deux réactions consomment `s` | Allocations | Une seule valeur `C` transmise ; aucune réagrégation dans `commit` | — | — |
| 3 | Substances différentes dans une cellule | `commit_reactions` | Deux clés | C sur deux clés | Chaque clé traitée seule | — | — |
| 4 | Même substance, plusieurs cellules | `commit_reactions` | Deux cellules | C par cellule | Pas de propagation entre cellules | — | — |
| 5 | Consommation égale au stock | `commit_reactions` | C = Q | — | `OK(1)`, S = 0 | — | — |
| 6 | Dépassement d'un ULP | `commit_reactions` | C = Q + 1 ULP | — | Rejet | `INVARIANT_VIOLATION` | Oui |
| 7 | Production seule | `commit_reactions` | C absent, P > 0 | — | `OK(1)`, S + P | — | — |
| 8 | Consommation et production de la même substance | `commit_reactions` | C ≤ Q, P > 0 | — | `OK(1)` ; valeur `(Q − C) + P` exacte | — | — |
| 9 | Union des clés | `commit_reactions` | Clé présente seulement dans `produced` ; clé présente seulement dans `consumed` | P > 0 ; C > 0 | `OK(n)` avec `n` = nombre de couples effectivement modifiés ; clé présente seulement dans `consumed` traitée comme P = 0 | — | — |
| 10 | Consommation ou production nulle présente | `commit_reactions` | Entrée à `0.0`, stock final identique | C = 0, P = 0 | `OK_EMPTY` (aucun couple modifié) ; clé absente non créée | — | — |
| 11 | Quantité négative dans un dictionnaire | `commit_reactions` | C < 0 ou P < 0 | — | Rejet | `INVARIANT_VIOLATION` | Oui |
| 12 | Quantité non finie dans un dictionnaire | `commit_reactions` | NaN, ±∞ | — | Rejet | `INVARIANT_VIOLATION` | Oui |
| 13 | Stock initial invalide | `commit_reactions` | Q < 0, NaN, ±∞ | — | Rejet | `INVARIANT_VIOLATION` | Oui |
| 14 | Consommation supérieure au stock | `commit_reactions` | C > Q (dépassement d'un ULP inclus) | — | Rejet | `INVARIANT_VIOLATION` | Oui |
| 15 | Débordement de l'agrégation des consommations | `ResourceAllocator` | Somme non finie | — | Rejet amont | `NUMERIC_OVERFLOW` | Oui |
| 16 | Débordement de l'agrégation des productions | `compute_productions` | Somme non finie | — | Rejet amont | `NUMERIC_OVERFLOW` | Oui |
| 17 | Ordre `(Q − C) + P` : pas de débordement faux | `commit_reactions` | `Q + P` déborderait, `(Q − C) + P` reste fini | Q = P = 1,7e308, C = 1,7e308 | `OK_EMPTY` : stock final `1,7e308` identique au stock initial, aucun couple modifié (D1) | — | — |
| 18 | Débordement du stock final (résultat réel) | `commit_reactions` | `(Q − C) + P` non fini | Q = 1,7e308, C = 0, P = 1,7e308 | Rejet | `NUMERIC_OVERFLOW` | Oui |
| 19 | Réaction inconnue | `compute_productions` | Identifiant absent de `reactions_by_id` | — | Rejet amont | `INVALID_CONFIG` | Oui |
| 20 | Erreur tardive sur une allocation | `compute_productions` | Allocation invalide en dernière position | — | Rejet | Catégorie de cette erreur (D9) | Oui (aucun résultat partiel) |
| 21 | Erreur tardive sur une cellule | `commit_reactions` | Cellule nulle ou hors plage en dernière position | — | Rejet | `INVALID_CELL` | Oui |
| 22 | Atomicité en cas d'échec | `commit_reactions` | Plusieurs cellules, une invalide | — | Rejet global | Catégorie de l'erreur | Oui, toutes les cellules |
| 23 | Permutation de l'ordre d'entrée des allocations | `ResourceAllocator` puis `compute_productions` | Allocations inversées | — | Dictionnaires de sortie identiques bit à bit | — | — |
| 24 | Identifiants partiellement communs | `ResourceAllocator` | Même `organism_id`, `reaction_id` différent ; même `reaction_id`, `organism_id` différent | — | Aucune fusion ; triplets distincts | — | — |
| 25 | Aucune allocation | `commit_reactions` | Dictionnaires vides | — | `OK_EMPTY` | — | Oui |

**Notes de cohérence.**
- Les cas 17 et 18 encadrent le contrat `(Q − C) + P` : le premier montre que l'ordre `(Q − C) + P` évite un débordement faux ; le second, un débordement réel.
- Les assertions de valeur sur `OK(n)` suivent la décision D1 (03 §2.C) : `n` compte les couples distincts effectivement modifiés. Le cas 9 teste en particulier que `n` ne compte pas les flux.
- La dérivation « pas de résidu négatif si `0 ≤ C ≤ Q` et `P ≥ 0` » (03 §2.C) est testée par les cas 5, 8 et 9, qui doivent tous produire `Q_final ≥ 0` sans clamp.

#### 5.3.A Représentation géométrique float64 (01 §9.0, 02 §5.6, 03 §2.C)

Tests à écrire pour la structure `Vec3d` (nom de travail, 03 §10.16) et les fonctions géométriques de `AquaticEnvironment` et `EnvironmentGrid`. Ils ne dépendent d'aucun composant absent, sauf mention contraire.

- **Structure `Vec3d`** : composantes `x`, `y`, `z` en `float` (float64) ; constructeur et accès ; égalité composante par composante, sans tolérance.
- **Opérations et produit scalaire** : addition, soustraction et multiplication par un scalaire ; produit scalaire testé sur des cas dont le résultat mathématique est lui-même exactement représentable en float64. Ces tests ne supposent pas que tout produit scalaire soit exact pour des opérandes représentables.
- **Distance et normalisation** : distance = `sqrt` de la somme des carrés (0 pour deux points identiques ; cas à coordonnées négatives) ; normalisation `d / sqrt(d·d)`, avec rejet du vecteur nul ou non fini. La catégorie de ce rejet hors RNG n'est pas arbitrée (§8). `RNG_INVALID` est réservé au tirage RNG (01 §10.2, Cas B).
- **Clamp** : composante par composante, bornes inclusives `[world_min, world_max]`.
- **Coordonnées négatives** : indexation et clamp avec `world_min` négatif (cas déjà présent dans `TestEnvironmentGrid`, à réécrire en float64).
- **Grandes magnitudes** : valeurs finies proches de la limite float64 ; débordement intermédiaire détecté (`NUMERIC_OVERFLOW`), sans valeur de substitution.
- **Frontières de cellules** : intervalles semi-ouverts `[origin + k·cell_size, origin + (k+1)·cell_size[`, dernière cellule absorbant `world_max` (01 §9.1 ; T-11).
- **Couverture stricte** : `grid_origin + grid_dims × cell_size ≥ world_max` composante par composante, comparaison stricte sur les valeurs float64 représentées (D4), sans epsilon.
  - Une couverture exactement égale à `world_max` est acceptée.
  - Une couverture inférieure à `world_max`, même d'un seul ULP float64, est rejetée.
  - Une couverture supérieure à `world_max`, même d'un seul ULP float64, est acceptée.
  - Ces cas remplacent les cas float32 de la note C1.
- **Origine et absence de tolérance** : `grid_origin == world_min`, égalité stricte sur chaque composante ; un écart représentable (par exemple `1e-6`) est rejeté. Aucun seuil géométrique implicite.
- **Frontières Godot** : les conversions explicites `Vec3d` → `Vector3` font l'objet de tests dédiés, qui vérifient que la valeur de référence float64 n'est jamais remplacée. **[bloqué : frontière non spécifiée précisément, 03 §10.14]**

**Nature des propriétés testées** : les tests vérifient des propriétés précises, sur des entrées représentables. Ils ne promettent pas une exactitude mathématique absolue des opérations float64 : addition, soustraction, multiplication et racine carrée suivent IEEE 754 (arrondi correct) ; la normalisation et la distance combinent plusieurs opérations et peuvent produire des erreurs d'arrondi ; les fonctions transcendantes sont exclues du tirage de direction (01 §9.0, A5).

**Point de vigilance** : un commentaire de `test_environment_grid.gd` indique que `Vector3 ==` utilise une comparaison approchée. Le comportement de l'implémentation actuelle doit être vérifié avant de conclure à l'absence de tolérance. Ce point n'est pas tranché ici.

#### 5.3.B Règle normative des 15 chiffres (02 §6.1)

**Source normative unique** : 02 §6.1. 01 §9.0 y renvoie sans la redéfinir ; 03 ne la mentionne pas.

Statut de cette règle, par nature :
- **Décision validée** : maximum 15 chiffres significatifs pour les entrées décimales, rejet au-delà, représentation hexadécimale IEEE 754 pour une précision supérieure. Validée par l'utilisateur, non implémentée.
- **Tests à écrire** : ci-dessous.
- **Vérifications exécutées** : aucune pour cette règle.

Tests à écrire pour la validation des entrées décimales de configuration et des littéraux de test :

- **15 chiffres significatifs acceptés** : par exemple `0.123456789012345`.
- **16 chiffres significatifs refusés** : par exemple `0.1234567890123456`, avec refus explicite (`INVALID_VALUE`, 02 §6.1).
- **Zéros de tête** : non comptés. `0.000123456789012345` contient 15 chiffres significatifs et est accepté.
- **Zéros de fin de mantisse** : non comptés. `1.2300000000000000` compte 3 chiffres et est accepté.
- **Exposant** : non compté. `1.23456789012345e300` compte 15 chiffres et est accepté ; `1.234567890123456e-300` est refusé.
- **Expressions arithmétiques de littéraux conformes** : `1.0 / 30.0` est accepté car chaque littéral respecte la règle. Le contrôle porte sur les littéraux, pas sur le résultat.
- **Résultats de calcul float64** : autorisés, même si leur représentation décimale dépasse 15 chiffres. Aucun test ne doit exiger une représentation décimale d'un résultat de calcul.
- **Restauration hexadécimale** : une valeur qui exige davantage de précision est restaurée à partir de son encodage (§5.3.F), jamais à partir d'une chaîne décimale.

**Contrôle automatisé des littéraux du code source et des tests** (02 §6.1) :

- Il doit distinguer les commentaires, les chaînes, les expressions et les littéraux numériques.
- **Limitation actuelle** : le dépôt ne contient pas d'analyseur GDScript fiable pour ce contrôle. Un simple `grep` sur des motifs numériques ne distingue pas un littéral d'un identifiant, d'une chaîne ou d'un commentaire ; il **ne constitue pas une validation suffisante** et n'est pas présenté comme tel.
- **À faire** : choisir et évaluer un mécanisme (lexer GDScript ou outil dédié). Ce choix est un point ouvert (§8).

#### 5.3.C Directions (01 §10.2)

Rattachement : `Organism` et `RandomService`, non implémentés. Les règles ci-dessous peuvent être testées sur des fonctions pures après `Vec3d`.

**Cas A — direction fournie par configuration** :
- direction non finie (`NaN`, `±∞`) : rejet, aucune correction ;
- direction nulle : rejet, aucune correction ; catégorie d'erreur non précisée par 01 §10.2 (§8) ;
- direction non normalisée hors tolérance `|‖d‖ − 1| ≤ ε_dir` : rejet **[bloqué : ε_dir non arbitré]**, ce qui bloque aussi la vérification de `‖d‖ ≈ 1` ;
- direction valide : normalisation `d ← d / ‖d‖` avant usage.

**Cas B — direction issue du RNG** :
- vecteur brut fini et non nul : normalisé avant usage ;
- vecteur brut nul ou non fini : événement invalide, `RNG_INVALID`, **sans direction de remplacement et sans écriture de direction dans l'organisme** ;
- la contrainte « norme ≈ 1 » du Cas A ne s'applique pas au vecteur brut : aucun test ne doit l'exiger.

#### 5.3.D Position initiale (01 §3.1, T-16)

**[bloqué : composant de création d'organisme (`Organism`) non implémenté]**

- position non finie (`NaN`, `±∞` sur une composante) : rejet `INVALID_VALUE`, aucune création ;
- position hors volume (une composante `< world_min` ou `> world_max`) : rejet `INVALID_VALUE` ;
- **aucun clamp silencieux** à la création : la position reçue est rejetée, pas corrigée.

Le clamp aux bornes du monde ne s'applique qu'aux positions tentatives de déplacement (01 §10.3, `MovementSystem`), jamais à la création.

#### 5.3.E RNG et conversion numérique (01 §12.1, §12.5 ; 02 §5.5 ; 03 §2.E)

Rattachement : `RandomService`, non implémenté.

**Conversion d'entier vers float64** : `u = n × 2^-53`, pour `0 ≤ n < 2^53`.
- `n = 0` : `u = 0.0` exactement.
- `n = 2^53 − 1` : `u = 1 − 2^-53`, représentable exactement, et strictement inférieur à `1`.
- Tout `u` produit appartient à `[0, 1)` : test sur les bornes et sur un échantillon fixe.
- Finitude : tout résultat est fini.
- **Comportement hors domaine** (`n < 0`, `n ≥ 2^53`, non entier) : non spécifié par 01 §12.5 ni par 03. Le test correspondant est **[bloqué : catégorie d'erreur et comportement à arbitrer]**.

**Distinction des deux propriétés** :
- **Déterminisme dans une configuration** : mêmes entrées, même sortie, dans un même environnement. Testable (§5.3.1, point 8) une fois `RandomService` implémenté.
- **Reproductibilité entre plateformes** : **non démontrée, non garantie**. Elle dépend de la contraction FMA et de la compilation (01 §9.0, §12.5 ; 03 §10.13). **Aucun test ne doit déclarer cette propriété acquise.** Un test multiplateforme est **[bloqué : mesure sur plusieurs plateformes et arbitrage humain sur la portée]**.

**Points ouverts** : voir §8 (bits de `n`, ordre des tirages, rejet, normalisation, fonction de dérivation). Les tests qui en dépendent sont **[bloqués : arbitrage humain]**.

#### 5.3.F Sérialisation float64 (02 §8.3, §8.1 ; 03 §2.J)

**Aucune vérification d'encodage n'a été exécutée à ce jour.** Les critères ci-dessous sont à écrire ; ils sont **[bloqués : `SaveService` non implémenté]**. Ils s'appliquent aux valeurs `float` autoritaires (02 §8.3, périmètre A1).

**Encodage** :
- chaque float64 est écrit sous forme de chaîne de **16 caractères hexadécimaux minuscules** (`0`-`9`, `a`-`f`) ;
- le chiffre le plus significatif est écrit en premier ; la convention ne dépend pas de l'endianness de la machine ;
- exemples de référence : `1.0` → `"3ff0000000000000"` ; `0.1` → `"3fb999999999999a"` ; `1/30` → `"3fa1111111111111"` ; `-5.0` → `"c014000000000000"`.

**Zéros** :
- `+0.0` → `"0000000000000000"` ;
- `-0.0` → `"8000000000000000"` ;
- le signe de zéro est conservé à l'aller-retour.

**Non-finis** :
- NaN et `±∞` ne sont jamais encodés ;
- un encodage dont les trois premiers caractères valent `7ff` ou `fff` est refusé à la lecture (`INVALID_VALUE`).

**Décodage** :
- le décodage restaure exactement le motif de bits (`decode(encode(x))` a les mêmes 64 bits que `x`, pour toute valeur finie, signe de zéro compris) ;
- la fidélité est testée **sur les bits**, pas sur une comparaison de valeurs approchée.

**Rejets (refus explicites, aucune correction)** :
- chaîne de longueur différente de 16, ou caractère hors de `0-9a-f` (majuscule comprise) : `INVALID_VALUE` ;
- champ float64 écrit comme **nombre JSON** au lieu d'une chaîne hexadécimale : `INVALID_TYPE`.

**Sauvegarde JSON et fidélité** : les critères ci-dessus s'appliquent à chaque champ float64 de la sauvegarde (02 §8). Un document JSON peut être syntaxiquement valide tout en transportant une valeur inexacte (nombres JSON mesurés sous Godot 4.8, 02 §7.1). **Le test de fidélité porte sur le motif de bits, jamais sur la seule validité syntaxique.**

**Nouveau format** : aucun format n'est inventé. Seul 02 §8.3 est utilisé. Une représentation décimale lisible, si elle est ajoutée plus tard, est purement informative et n'entre pas dans ces tests.

---

## 6. Matrice de couverture

Colonne « Statut » : **Exécuté (historique)** = exécuté sur l'implémentation float32 actuelle, non valide pour le contrat float64 ; **À écrire** = aucun composant bloquant ; **Bloqué** = cause indiquée.

| Exigence | Source | Test existant | Statut |
|----------|--------|---------------|--------|
| Unicité d'un identifiant de substance | 02 §6.1 ; 03 §2.A | `test_substance_registry.gd` | Exécuté (historique) |
| Création et valeurs initiales d'une substance | 02 §3.1 | `test_substances.gd` | Exécuté (historique) |
| Coefficient > 0, NaN, infini | 01 T-17 ; 02 §6.1 | `test_reaction_validator.gd` | Exécuté (historique) |
| Réaction sans réactif ni produit | 01 §5.1 | `test_reaction_validator.gd` | Exécuté (historique) |
| Doublons intra-liste de réactifs et de produits | 02 §6.1 | `test_reaction_validator.gd` | Exécuté (historique) |
| ΔG (matrice complète), `fraction_recuperee`, `limite_debit`, `conditions`, solde net | 01 T-17 ; 02 §6.1 | `test_reaction_validator.gd` | Exécuté (historique) ; `limite_debit = 0` côté moteur : voir « Avancement maximal » |
| Substances inconnues dans une réaction ; cellules hors grille | 01 T-19 ; 02 §8.2 | `test_reaction_validator.gd` ; `test_environment_grid.gd` (renouvellement) | Exécuté (historique) |
| Géométrie de l'environnement, indexation position → cellule | 01 §9.1, T-11, T-18 | `test_environment_grid.gd` | Exécuté (historique, float32) ; à migrer en float64 |
| Invariants de stock (négatif, NaN, infini ; pas de correction) | 05 §5 ; 02 §6.2 | `test_environment_grid.gd` | Exécuté (historique) |
| Renouvellement (addition, création de clé, taux invalides, débordement, atomicité) | 05 §7.3 ; 03 §4 | `test_environment_grid.gd` (float32) | Exécuté (historique) ; à migrer |
| `Vec3d` : structure, opérations, produit scalaire, distance, normalisation, clamp | 01 §9.0 ; 02 §5.6 | Aucun | À écrire ; §5.3.A |
| Coordonnées négatives, grandes magnitudes, frontières de cellules | 01 §9.1, T-11 ; 01 §9.0 | Partiel (float32) dans `test_environment_grid.gd` | À réécrire en float64 ; §5.3.A |
| Couverture stricte du volume (sans epsilon) | 01 §9.1 ; 01 §9.0 (D4) | Partiel (float32, cas 1 ULP) | À réécrire en float64 ; §5.3.A |
| Origine de grille égale à `world_min` (stricte) | 01 §9.1 ; 02 §4 ; suivi M1, point 14 | `test_environment_grid.gd` (float32) | Exécuté (historique) ; à réécrire en float64 |
| Absence de tolérance géométrique implicite | 01 §9.0 ; 02 §5.6 | Partiel (`tiny` 1e-6, float32) | À réécrire en float64 ; §5.3.A |
| Frontières Godot `Vec3d` → `Vector3` | 01 §9.0 ; 03 §10.14 | Aucun | **Bloqué : frontière non spécifiée précisément** ; §5.3.A |
| Règle des 15 chiffres : acceptation, refus, zéros, exposants, expressions | 02 §6.1 | Aucun | À écrire ; §5.3.B |
| Contrôle automatisé des littéraux source | 02 §6.1 | Aucun | **Bloqué : mécanisme à choisir** ; §5.3.B |
| Directions Cas A : non finie, nulle, hors tolérance | 01 §10.2, T-12 | Aucun | À écrire ; hors tolérance **[bloqué : ε_dir]** ; §5.3.C |
| Directions Cas B : RNG nul ou non fini, `RNG_INVALID`, sans remplacement | 01 §10.2 ; 01 §12.5 | Aucun | **Bloqué : `RandomService` non implémenté** ; §5.3.C |
| Position initiale : non finie, hors volume, sans clamp | 01 §3.1, T-16 | Aucun | **Bloqué : `Organism` non implémenté** ; §5.3.D |
| Conversion `u = n × 2^-53` : bornes, finitude, `[0, 1)` | 01 §12.5 | Aucun | À écrire ; hors domaine **[bloqué]** ; §5.3.E |
| Déterminisme dans une configuration (tuplet complet) | 01 §12.1, §12.4 ; 03 §2.I | Aucun | **Bloqué : `RandomService` non implémenté** ; §5.3.1, point 8 |
| Reproductibilité multiplateforme | 01 §9.0, §12.5 ; 03 §10.13 | Aucun | **Non démontrée, non garantie** ; **[bloqué : mesure et arbitrage]** |
| Encodage hexadécimal float64 : 16 caractères, casse, alphabet | 02 §8.3 | Aucun | **Bloqué : `SaveService` non implémenté** ; §5.3.F |
| Encodage : `+0.0`, `-0.0`, NaN et ±∞ | 02 §8.3 | Aucun | **Bloqué : `SaveService` non implémenté** ; §5.3.F |
| Décodage exact des 64 bits | 02 §8.3 | Aucun | **Bloqué : `SaveService` non implémenté** ; §5.3.F |
| Rejet des chaînes malformées et des nombres JSON à la place des chaînes | 02 §8.1 | Aucun | **Bloqué : `SaveService` non implémenté** ; §5.3.F |
| Sauvegarde autonome (fidélité binaire) | 02 §8 ; décision A | Aucun | **Bloqué : `SaveService` non implémenté** ; §5.3.F |
| Restauration invalide ou incompatible | 02 §8.1, §8.2 ; décision C | Aucun | **Bloqué : `SaveService` non implémenté** ; §5.3.1, point 9 |
| Avancement maximal (`compute_xi_max`), `limite_debit = 0` | 03 §2.D ; 01 §5.2 | `test_metabolism_engine.gd` (76), `test_build_request.gd` (34) | Exécuté (PASS, 2027-01-01) ; `build_requests` et `compute_productions` restent à écrire |
| Allocation concurrente par `(cell_id, substance_id)` | 03 §2.E ; 05 §6 | `test_resource_allocator.gd` (90), `test_resource_recalage.gd` (37) | Exécuté (PASS, 2027-01-01) ; cas à compléter ; §5.3.1, point 1 |
| Réactifs multiples et stœchiométrie | 05 §6.4, §6.8 | Aucun | Partiel : ResourceAllocator implémenté (M-B) ; `MetabolismEngine.build_requests` non implémenté ; §5.3.1, point 2 |
| Avancement effectif unique par réaction | 03 §2.E ; 05 §6.4 | Aucun | Partiel : ResourceAllocator implémenté (M-B) ; `MetabolismEngine.build_requests` non implémenté ; §5.3.1, point 3 |
| Stock exploitable en M1 (τ = 0), conservation, rejet des négatifs ; neutralisation désactivée | 01 §9.3, T-14 ; 03 §2.C, §9.5 ; τ-01 | Aucun | `read_stock` implémenté (M-A) ; cas de neutralisation désactivée à compléter ; §5.3.1, point 4 |
| Bilan énergétique pur (`compute_balance`), mortalité exacte, débordements, atomicité | 01 T-02 à T-05 ; 02 §3.10 ; 03 §2.G ; D1, D4, D6, D10 | Aucun | **Bloqué : `EnergySystem` non implémenté** ; §5.3.1, point 6 |
| Gain métabolique agrégé et dissipation (`total_energy_gain`, `energy_dissipated`), classification D8/D9 | 03 §2.D ; D8, D9 | Aucun | **Bloqué : fonctions non implémentées** ; §5.3.1, point 6 |
| Commit : agrégation amont, stock final `(Q − C) + P`, union des clés, débordements, atomicité, `OK` / `OK_EMPTY` | 03 §2.C, §2.D, §4 phase 4 ; CR-01 à CR-17 | Aucun | **Écrit et passé** : `test_commit_reactions.gd` (142 assertions) ; `compute_productions` : `test_compute_productions.gd` (93) ; §5.3.G |
| Abandon atomique du cycle | 03 §1.1, §4 ; décision B | Aucun | **Bloqué : `SimulationEngine` non implémenté** ; §5.3.1, point 7 |

---

## 7. Migration float64 des tests

Cette section décrit la migration. **Elle ne modifie aucun test et n'est pas réalisée.** Les 348 assertions historiques restent celles de l'implémentation float32 (§5.1, §9.2).

### 7.1 Fichiers utilisant `Vector3` aujourd'hui

Recensement en lecture seule (`grep` sur `src/` et `tests/`) :

| Fichier | Occurrences `Vector3` / `Vector3i` | Rôle | Action |
|---------|------------------------------------|------|--------|
| `src/data/aquatic_environment.gd` | 4 | Champs `world_min`, `world_max`, `grid_origin`, `grid_dims` | Bornes et origine vers `Vec3d`. **`Vector3i` conservé pour `grid_dims`** (entier). |
| `src/environment/environment_grid.gd` | 4 | Géométrie : validation, indexation | Calculs géométriques en `Vec3d` ; **aucune conversion vers `Vector3`** dans la logique. |
| `tests/unit/environment/test_environment_grid.gd` | 54 | Fixtures et assertions de géométrie | Migration complète ; voir §7.2. |
| `tests/fixtures/default_grid.gd` | 4 | Fixture non compilable (`Vector3.new`) | Correction à réaliser ; conservée (§5.2). |

Les autres suites (`TestSubstances`, `TestSubstanceRegistry`, `TestMetabolicReaction`, `TestReactionValidator`, `TestOpResult`) **n'utilisent pas `Vector3`** : elles ne sont pas concernées par la migration géométrique.

### 7.2 Catégories de tests

1. **Historiques exécutables avant migration** : les suites actuelles (§5.1). À conserver comme non-régression pendant la migration, puis à remplacer progressivement.
2. **À adapter après migration** : les cas de `test_environment_grid.gd` portant sur la géométrie (`_test_geometry`, `_test_origin_rule`, `_test_cell_index`, et les parties géométriques de `_test_renewal`) : fixtures `Vector3` → `Vec3d`, assertions inchangées sur les comportements (rejets, indices). Les cas `_test_float_boundaries` sont **remplacés** par des cas float64 (§5.3.A), et non adaptés.
3. **Nouveaux tests à écrire** : `Vec3d` (§5.3.A), règle des 15 chiffres (§5.3.B), directions (§5.3.C), conversion RNG (§5.3.E, bornes), encodage et décodage (§5.3.F), déterminisme sur tuplet (§5.3.1, point 8, après `RandomService`).
4. **Bloqués par l'absence de composants** : position initiale (`Organism`, §5.3.D), `MovementSystem.move`, `EnergySystem`, `SimulationEngine` (atomicité), `SaveService` (§5.3.F, restauration), `ResourceAllocator` et `MetabolismEngine` (allocation, avancement), `RandomService` (déterminisme), `read_stock` (lié à τ).
5. **Bloqués par arbitrage humain** : listés en §8.

### 7.3 Ordre de migration proposé

L'ordre suit les dépendances entre composants (01 §9.0, 02 §5.6, 03 §2.C).

1. **`Vec3d` et ses opérations** (sans dépendance) : tests de structure, opérations, produit scalaire, distance, normalisation, clamp. Écrits en premier, avant toute migration de `AquaticEnvironment`.
2. **Encodage hexadécimal float64** (02 §8.3) : fonctions d'encodage et de décodage, tests de bits, zéros, non-finis, rejets. Indépendant de la géométrie.
3. **Règle des 15 chiffres** (02 §6.1) : validation des entrées décimales, tests d'acceptation et de refus. Le mécanisme de contrôle des littéraux source reste bloqué (§8).
4. **Géométrie de `AquaticEnvironment`** : `world_min`, `world_max`, `grid_origin` en `Vec3d` ; `grid_dims` en `Vector3i`. Migration de `test_environment_grid.gd` pour la validation de géométrie (T-18), l'origine stricte et la couverture stricte.
5. **Indexation dans `EnvironmentGrid`** : `cell_for_position` en `Vec3d`, frontières semi-ouvertes, coordonnées négatives, `world_max` dans la dernière cellule.
6. **Renouvellement** : logique inchangée ; seules les fixtures géométriques migrent. Ses tests de stock ne dépendent pas de `Vector3`.
7. **Fixture `default_grid.gd`** : correction après que `Vec3d` existe. Conservée.
8. **Création de position d'organisme** (§5.3.D) : après `Organism` et `Vec3d`. **Bloqué par l'absence de composant.**
9. **Directions et RNG** (§5.3.C, §5.3.E) : après `Vec3d`, `RandomService` et arbitrage de ε_dir et de la dérivation RNG.
10. **Déplacement, énergie, cycle, sauvegarde** : après les composants correspondants. Bloqués.
11. **Allocation, avancement, neutralisation** : après `MetabolismEngine` et `ResourceAllocator` ; la neutralisation est désactivée en M1 (τ = 0, τ-01). Bloqués.

Critère de sortie pour chaque étape : les assertions historiques restent vertes **tant que** leur étape n'est pas remplacée ; ensuite, le nombre d'assertions est recalculé et déclaré par suite. **Aucun test n'est supprimé sans remplacement documenté.**

---

## 8. Arbitrages encore ouverts

Ces points ne sont **pas** résolus par cette conception. Aucun n'est une décision utilisateur déjà prise. Ne figurent pas ici les décisions validées (D1 à D5, règle des 15 chiffres), qui sont dans l'en-tête. Les tests qui dépendent d'un point ci-dessous sont marqués **[bloqué]** ou **partiellement spécifiés**.

| Arbitrage | Référence | Tests concernés |
|-----------|-----------|-----------------|
| Valeur de `ε_dir` | 01 §10.2 ; 02 §5.6 | Directions Cas A hors tolérance ; contrôle de `‖d‖ ≈ 1` (§5.3.C) |
| Tolérance d'arrondi dans `C_total ≤ Q` et `stock_final ≥ 0` | **Résolue sans tolérance** : recalage borné (01 §9.3, M-B.2) et comparaison exacte sans clamp (CR-06, CR-16) ; 03 §10.1 | `commit_reactions` (plus de blocage) |
| Ordre définitif des tirages RNG | 01 §12.5 (point 2) | Déterminisme au-delà du tuplet ; tirages successifs (§5.3.E) |
| Stratégie complète de dérivation RNG (bits, rejet, normalisation, sérialisation de l'identifiant) | 01 §12.5 (points 1, 3, 4, 5) ; 03 §10.12 | Conversion, rejet, normalisation, non-collision (§5.3.E) |
| Comportement hors domaine de la conversion `n → u` | 01 §12.5 | Bornes `n < 0`, `n ≥ 2^53`, non-entiers (§5.3.E) |
| FMA et reproductibilité multiplateforme | 01 §9.0, §12.5 ; 03 §10.13 | Toute propriété multiplateforme (§5.3.E) |
| Précision de la frontière `Vec3d` → `Vector3` | 03 §10.14 | Frontières Godot (§5.3.A) |
| Entiers supérieurs à 2^53 (dont `seed`) | 02 §8.3 ; 03 §10.17 | Restauration de `seed` et autres entiers (§5.3.1, point 9) |
| Catégories d'erreur hors RNG : normalisation d'un vecteur nul ; direction de configuration nulle ou non finie | 03 §2.E ; 02 §3.9 ; 01 §10.2 (Cas A) | Normalisation géométrique et Cas A (§5.3.A, §5.3.C). `RNG_INVALID` est réservé au RNG |
| Mécanisme automatisé de contrôle des littéraux source | 02 §6.1 | Contrôle des littéraux du code et des tests (§5.3.B) |
| Test float32 de couverture : suppression ou caractérisation conservée | `M1_In_Progress.md`, point 15 | Migration de `test_environment_grid.gd` (note C1, §5.1) |

**Décisions de gestion des tests** (issues de la mission de synchronisation, non des arbitrages ouverts) :
- les tests float32 actuels sont **conservés** comme caractérisation historique jusqu'à la migration, et **ne sont pas supprimés** ;
- les deux runners sont **conservés provisoirement** dans la CI ;
- `test_runner.gd` et `test_runner_main.gd` ne sont **pas fusionnés** sans audit spécifique ;
- `tests/fixtures/default_grid.gd` est **conservée** ; sa correction est une tâche à réaliser (§5.2), pas une suppression.

---

## 9. Vérifications et résultats historiques

### 9.1 Périmètre des vérifications

Ces opérations ne sont pas équivalentes. Chacune démontre une chose précise :

| Opération | Ce qu'elle démontre | État actuel |
|-----------|---------------------|-------------|
| Import headless (`--import`) | Reconstruction du cache des `class_name`. | Exécuté en CI. |
| Vérification syntaxique (`--check-only`) | Compilation et typage de chaque script listé. | Exécuté en CI sur `src/` et `tests/`, **sauf** `tests/fixtures/default_grid.gd` (§5.2). |
| Exécution des tests (runners officiel et alternatif) | Assertions des suites unitaires. | Exécuté en CI et localement : résultats historiques, voir §9.2. |
| Démarrage complet du projet | Lancement d'une scène et d'une boucle de simulation. | **Non validé.** Aucune scène n'existe. Un lancement headless affiche « no main scene defined » mais ne se termine pas dans 60 s. |

### 9.2 Résultats historiques d'exécution (implémentation float32, commit `e556073`)

Ces résultats datent de l'Implémentation 03. **Ils ne valident pas le contrat float64.**

- **Commande** : `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 -GodotExe "D:\godot\Godot_v4.8-stable_win64_console.exe"`
- **Deuxième runner** : `Godot_v4.8-stable_win64_console.exe --headless --path D:/godot/aimergent --script res://tests/test_runner.gd`
- **Version Godot** : `4.8.stable.official.6b1d9928d`
- **Code de sortie** : `0` (les deux runners)
- **Totaux (historiques, 2026-12-30)** : **6 suites, 348 assertions réussies, 0 échec, 0 test invalide.**
- **Exécution vérifiée le 2027-01-01** (même dépôt, Godot 4.8.stable, runners officiel et alternatif) : **11 suites, 611 assertions réussies, 0 échec**, code de sortie 0 pour les deux runners. Suites ajoutées depuis : `TestStockReading` (26), `TestMetabolismEngine` (76), `TestBuildRequest` (34), `TestResourceAllocator` (90), `TestRecalage` (37).
- **Exécution vérifiée (commit_reactions, 2027-01-01)** : **13 suites, 846 assertions réussies, 0 échec**, code de sortie 0 pour les deux runners. Suites ajoutées : `TestComputeProductions` (93), `TestCommitReactions` (142). Mutations de sensibilité sur `commit_reactions` : 7 sur 7 détectées (suppression du contrôle C ≤ Q, publication progressive, clamp, production finançant la consommation, epsilon, ordre (Q+P)−C, oubli du comptage).
- **Sortie** : aucune ligne d'erreur ni d'avertissement.
- **Contrôle de sensibilité** (`TestEnvironmentGrid`, historique) : désactivation de la couverture de grille (2 échecs), élargissement de la borne haute d'indexation (1 échec), acceptation des stocks négatifs (2 échecs), garde de stock existant retirée (4 échecs), règle `grid_origin ≤ world_min` réintroduite (10 échecs), garde de cellule nulle retirée (erreurs runtime). Chaque mutation a été restaurée.
- **Vérification de `default_grid.gd`** : non refaite dans cette exécution (§5.2).
- **CI** : run `52779120203` réussi sur `e556073`.

---

## 10. Limites

- Les suites testent les classes de production, avec des données abstraites : elles vérifient la conformité aux règles de conception, pas la pertinence biologique des valeurs.
- Godot 4.8 n'accepte pas les collections typées imbriquées (`Dictionary[int, Dictionary[int, float]]`). Les tests vérifient donc les types à l'exécution, sur le dictionnaire interne non typé (contrainte documentée en 03 §2.C, note 2).
- **Géométrie actuelle en `Vector3`** (float32) : les bornes du monde sont limitées à cette précision dans le code actuel. Ce n'est **pas** une limite du contrat numérique AIMERGENT (01 §9.0, 02 §5.6), qui prévoit des structures float64 dédiées ; la migration reste à réaliser (§7).
- GDScript 4.x n'a pas d'exceptions : une erreur d'exécution dans un test peut interrompre la fonction. Le runner détecte un arrêt avant le nombre d'assertions déclaré, mais pas une erreur survenant après l'enregistrement de toutes les assertions (limite documentée dans `test_runner_main.gd`).
- Les `null` passés comme paramètres typés (`Array[Cell]`, `Dictionary[int, Dictionary]`) et les non-dictionnaires comme valeurs de ce dictionnaire sont refusés par le moteur avant la fonction : aucun `OpResult`, et le processus ne se termine pas. Ils ne sont pas testables sans bloquer le runner ; voir `M1_In_Progress.md`, point 16.
- **Reproductibilité et sauvegarde** : aucun test ne les couvre à ce jour ; aucune garantie multiplateforme n'est affirmée (§5.3.E, §5.3.F).
- Paramètres de tolérance non fixés : `ε_dir` pour la validation des directions reste un arbitrage ouvert (§8). `τ = 0` pour les stocks (décision τ-01, ADR-0002). Pour `commit_reactions`, aucune tolérance n'est autorisée : la comparaison `C ≤ Q` et le calcul `(Q − C) + P` sont exacts (03 §2.C, CR-06, CR-16). Toute tolérance éventuelle dans un autre domaine doit être définie par le contrat propre à ce domaine. Aucune tolérance géométrique implicite n'est autorisée par le contrat numérique float64.

---

## 11. Historique Git et état des modifications

- **Conception initiale** : 2026-12-24 ; **revue finale M1 précédente** : 2026-12-28 (statut « harmonisé »).
- **Commit historique `e556073`** : dernier commit de l'Implémentation 03 pour lequel la CI et les tests ont été exécutés (§9.2). Il ne valide pas le contrat float64.
- **Synchronisation documentaire numérique float64 (2026-12-30)** : commit `622f1e3` (« M4 correctif 01 »), qui inclut les fichiers `01`, `02`, `03`, `04` et `M1_In_Progress.md`. Ce commit fixe l'état de la synchronisation à sa date ; il ne constitue pas une validation humaine.
- **Corrections finales de cette conception (2026-12-30)** : commit `e75041c` (même message), qui ne modifie que cette conception. Il intègre les corrections de couverture stricte (§5.3.A), de renouvellement (§5.3.1, point 5), de produit scalaire (§5.3.A) et des limites (§10).
- **Commit de référence à la date de mise à jour** : `e75041c` (branche `main`), arbre de travail propre à cette date.
- **CI** : le run `52832202599` est signalé comme entièrement vert par l'utilisateur. Il n'a pas été vérifié depuis cette session (`gh` n'est pas disponible).
- **Statut** : synchronisation et corrections commitées ; **validation humaine non accordée** ; contrat float64 non implémenté ; tests float64 non écrits et non exécutés.
- **Synchronisation `commit_reactions` (2027-01-01)** : modification documentaire uniquement (03 §2.C, §2.D, §8, §10 ; 04 §5.3.G et matrice §6 ; suivi M1). Aucun test modifié ni ajouté.
