# AIMERGENT — Mission M1 : Stratégie de tests TDD

**Date** : 2026-12-28 (conception initiale : 2026-12-24)
**Auteur** : OpenCode
**Statut** : HARMONISÉ — revue finale M1 (2026-12-28), à partir des fichiers réellement présents dans le dépôt. Les tests marqués « à écrire » n'existent pas ; aucun test futur n'est présenté comme existant. La validation finale appartient à l'utilisateur.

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
| `tests/run_tests.ps1` | Script PowerShell : résout l'exécutable Godot, vérifie la version 4.8, lance le runner, propage le code de sortie. | **Oui** : point d'entrée officiel. |
| `tests/test_runner_main.gd` | Runner SceneTree : liste des suites, contrôle des déclarations, comptage, code de sortie. | **Oui** : lancé par `run_tests.ps1`. |
| `tests/test_runner.gd` | Runner SceneTree alternatif, même convention, mais avec sa propre liste de suites. | **Oui** en CI (`ci.yml`) ; n'est pas lancé par `run_tests.ps1`. Sa liste doit être maintenue en double tant qu'il existe. Suppression ou fusion à décider par l'utilisateur ; non modifié ici. |

Une ancienne version de ce document désignait `tests/test_runner.gd` et un chemin Godot par défaut : ces indications sont obsolètes.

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

**CI** : configurée (`.github/workflows/ci.yml`) : hygiène du dépôt, vérification syntaxique Godot 4.8 Linux headless, runners de tests, lint des workflows. Run réussi sur `e556073` (run 52779120203). `.github/workflows/pr-validation.yml` est présent mais **n'a pas encore été éprouvé** par une pull request réelle.

---

## 3. Arborescence réelle

```text
tests/
├── run_tests.ps1               # point d'entrée PowerShell
├── test_runner_main.gd         # runner officiel (SceneTree)
├── test_runner.gd              # runner alternatif, non utilisé par run_tests.ps1
├── test_harness.gd             # TestHarness : ok(), eq(), compteurs
├── fixtures/
│   └── default_grid.gd         # fixture de grille : ne compile pas (voir §5.2), non chargée par les runners
└── unit/
    ├── core/test_op_result.gd
    ├── data/test_substances.gd
    ├── data/test_substance_registry.gd
    ├── data/test_metabolic_reaction.gd
    ├── environment/test_environment_grid.gd
    └── validation/test_reaction_validator.gd
```

Les fichiers `*.gd.uid` accompagnent chaque script. Les dossiers `tests/integration/`, `tests/scientific/` et les sous-dossiers `unit/metabolism/`, `unit/movement/`, `unit/energy/` mentionnés dans une version antérieure n'existent pas.

**Depuis l'Implémentation 02** : tous les tests de `tests/unit/` s'exécutent sur les **classes de production** (`src/`). Les stubs (`tests/stubs/`) ont été retirés : leurs `class_name` entraient en conflit avec la production, et leurs API (retours `String` et `bool`) ne respectaient pas les contrats `OpResult` de 03 §1.1.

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

### 5.1 Tests implémentés et exécutés

Exécution courante (voir §7) : **6 suites, 348 assertions, 0 échec**. Chaque suite est déclarée avec un nombre d'assertions exact ; le runner signale `INVALID` en cas d'écart.

| Suite | Fichier | Assertions déclarées / enregistrées | Résultat | Ce qu'elle vérifie |
|-------|---------|-------------------------------------|----------|--------------------|
| `TestOpResult` | `tests/unit/core/test_op_result.gd` | 21 / 21 | PASS | Statuts, catégories d'erreur, valeur nulle interdite en OK. |
| `TestSubstances` | `tests/unit/data/test_substances.gd` | 19 / 19 | PASS | `Substance` : identifiant ≥ 1, nom non vide, unité `UQS`. |
| `TestSubstanceRegistry` | `tests/unit/data/test_substance_registry.gd` | 37 / 37 | PASS | Registre : unicité, lecture par copie (encapsulation), substances inconnues. |
| `TestMetabolicReaction` | `tests/unit/data/test_metabolic_reaction.gd` | 10 / 10 | PASS | Valeurs par défaut de `MetabolicReaction` (ΔG `ABSENT`, limites `NAN`). |
| `TestReactionValidator` | `tests/unit/validation/test_reaction_validator.gd` | 111 / 111 | PASS | `ReactionValidator` (01 T-17, T-19) : structure, coefficients, doublons, substances inconnues, matrice ΔG complète (12 combinaisons), `fraction_recuperee`, `limite_debit` (0, positif, négatif, NaN, infini), solde net. |
| `TestEnvironmentGrid` | `tests/unit/environment/test_environment_grid.gd` | 150 / 150 | PASS | `AquaticEnvironment` / `EnvironmentGrid` : géométrie (T-18), règle `grid_origin = world_min` exacte sur chaque axe (correction B), débordements float 64 bits, indexation position → `cell_id` (T-11, bornes semi-ouvertes, `world_max`), refus hors volume, renouvellement (addition, atomicité, taux invalides, débordement, cellule nulle sans mutation partielle, correction A), invariants de stock (sans correction ; stock existant négatif ou NaN → `INVARIANT_VIOLATION`, sans écriture), types incorrects dans le renouvellement (`INVALID_TYPE`), limites flottantes de couverture (1 ulp float32 par axe, valeur stockée comme référence, sans epsilon). |

Ces suites testent les classes de production, avec des données abstraites (identifiants 1, 2, 3, valeurs de test). Elles ne fixent aucune valeur biologique ni seuil de tolérance.

### 5.2 Tests présents mais non exécutés

- `tests/fixtures/default_grid.gd` : non chargé par le runner, donc non exécuté. Le chargement direct avec Godot 4.8 (`--check-only`) affiche des erreurs de parse (`Cannot find member "new" in base "Vector3"`, idem `Vector3i`). Le code de sortie de cette vérification n'a pas été relevé. Correction hors périmètre de cette mission (code de test non modifié) ; à corriger avant toute utilisation.

### 5.3 Tests prévus, non implémentés (à écrire)

Aucun de ces tests n'existe. Chaque bloc renvoie à l'exigence source.

1. **Allocation concurrente** (03 §2.E, 05 §6.3, 01 T-09)
   - Les demandes de plusieurs organismes d'une même cellule forment un seul agrégat par couple `(cell_id, substance_id)`.
   - Deux organismes dans deux cellules différentes ne partagent aucun stock (03 §9.3).
   - `f = 0` si `D = 0` ; `f = 1` si `0 < D ≤ Q` ; `f = Q / D` si `D > Q`.
   - Le résultat ne dépend pas de l'ordre d'entrée (tri canonique `cell_id`, `organism_id`, `reaction_id`).
2. **Réactifs multiples** (05 §6.4 et §6.8, 03 §9.2 et §9.6)
   - Un seul `ξ_effectif` par réaction pilote la consommation de tous ses réactifs : `C(r, s) = ξ_effectif × a(r, s)`.
   - Un réactif absent ou neutralisé donne `ξ_effectif = 0` : aucune consommation, aucune production.
3. **Avancement unique par réaction** (03 §2.E étape 4, 01 T-06, T-08)
   - `ξ_effectif = min_s ξ_alloué(r, s)`.
   - Invariant : `0 ≤ ξ_effectif ≤ ξ_max ≤ limite_debit`.
   - `limite_debit = 0` donne `ξ_max = 0`.
4. **Neutralisation et traçabilité** (01 §9.3, T-07, T-14 ; 03 §2.C, §9.5)
   - Stock sous le seuil : `exploitable = 0`, `neutralized = stock_real`, stock comptable inchangé.
   - Neutralisation pendant N cycles : comptée une seule fois, aucune perte cumulée.
   - Valeurs proches du seuil : **bloqué** tant que le seuil n'est pas fixé (voir `M1_In_Progress.md`, point ouvert 1).
5. **Renouvellement** (05 §7.3, 03 §4 phase 5)
   - Appliqué après les réactions, une seule fois par cycle.
   - Taux nul : aucun changement. Taux positif : le stock augmente exactement du taux.
   - Résultat non fini : erreur `NUMERIC_OVERFLOW`, aucune saturation.
   - Cellule ou substance inconnue : erreur de validation.
6. **Bilan énergétique** (01 T-02 à T-05 ; 03 §2.G)
   - `reserves = clamp(reserves_debut + gain − dépense, 0, reserves_max)`, appliqué une seule fois.
   - Maintenance prélevée même sans déplacement.
   - Déplacement contre une limite du monde : `distance_réelle` peut être nulle, coût nul.
   - `reserves ≤ 0` : `alive = false` (T-03).
7. **Abandon atomique du cycle** (03 §1.1 règle 5 et §4 ; décision humaine B)
   - Une erreur dans n'importe quelle phase renvoie `ERROR`.
   - L'état `initial` reste identique après l'appel (comparaison profonde).
   - Aucune cellule ni aucun organisme modifié n'est publié.
8. **Déterminisme** (01 §12, T-15 ; 03 §2.I)
   - Mêmes `seed`, `organism_id`, `cycle` et `context_index` : même direction.
   - Deux exécutions d'un même scénario : résultats identiques.
   - Ordre d'entrée sans effet (T-09).
9. **Sauvegarde autonome** (02 §8 ; décision humaine A)
   - `to_json` puis `from_json` restaurent l'état à l'identique, y compris les flottants.
   - La restauration ne lit aucun fichier externe.
10. **Restauration invalide ou incompatible** (02 §8.1 et §8.2 ; décisions B et C ; 03 §9.8)
    - `save_format_version` absent ou différent de 1 : `FORMAT_UNKNOWN`.
    - `engine_version` différent : `FORMAT_INCOMPATIBLE`.
    - Champ obligatoire absent : `MISSING_FIELD`, aucune valeur par défaut injectée.
    - NaN, ±∞ ou négatif : `INVALID_VALUE`.
    - Substance inconnue : `UNKNOWN_SUBSTANCE`.
    - `cell_id` hors plage ou nombre de cellules ≠ N : `INVALID_CELL`.
    - Référence de réaction inconnue : `INVALID_CONFIG`.
    - `reserves_max` d'un organisme différent de `config.reserves_max` : refus.
    - Fichier source non modifié, aucun `SimulationState` retourné.

Autres tests à écrire, sans bloc dédié : `MovementSystem.move` (01 T-05, T-16 ; le clamp aux bornes du monde relève de ce composant, 01 §10.3).

---

## 6. Matrice de couverture

| Exigence | Source | Test existant | Statut |
|----------|--------|---------------|--------|
| Unicité d'un identifiant de substance | 02 §6.1 ; 03 §2.A | `test_substance_registry.gd` | Exécuté |
| Création et valeurs initiales d'une substance | 02 §3.1 | `test_substances.gd` | Exécuté |
| Coefficient > 0, NaN, infini | 01 T-17 ; 02 §6.1 | `test_reaction_validator.gd` | Exécuté |
| Réaction sans réactif ni produit | 01 §5.1 | `test_reaction_validator.gd` | Exécuté |
| Doublons intra-liste de réactifs et de produits | 02 §6.1 | `test_reaction_validator.gd` | Exécuté |
| ΔG (matrice complète), `fraction_recuperee`, `limite_debit`, `conditions`, solde net | 01 T-17 ; 02 §6.1 | `test_reaction_validator.gd` | Exécuté. Comportement `limite_debit = 0` côté moteur : voir ligne « Avancement maximal » |
| Substances inconnues dans une réaction ; cellules hors grille | 01 T-19 ; 02 §8.2 | `test_reaction_validator.gd` ; `test_environment_grid.gd` (renouvellement) | Exécuté |
| Géométrie de l'environnement, indexation position → cellule | 01 §9.1, T-11, T-18 | `test_environment_grid.gd` | Exécuté |
| Invariants de stock (négatif, NaN, infini ; pas de correction) | 05 §5 | `test_environment_grid.gd` | Exécuté |
| Lecture de stock et neutralisation | 01 §9.3 ; 03 §2.C | Aucun | Bloqué : seuil de tolérance non fixé (05 §13) |
| Avancement maximal (`compute_xi_max`), `limite_debit = 0` | 03 §2.D ; 01 §5.2 | Aucun | À écrire avec `MetabolismEngine` (hors périmètre Implémentation 03) |
| Allocation concurrente par `(cell_id, substance_id)` | 03 §2.E ; 05 §6 | Aucun | À écrire |
| Réactifs multiples et stœchiométrie | 05 §6.4, §6.8 | Aucun | À écrire |
| Avancement effectif unique par réaction | 03 §2.E ; 05 §6.4 | Aucun | À écrire |
| Neutralisation et traçabilité | 01 §9.3, T-14 ; 03 §9.5 | Aucun | À écrire (bloqué par le seuil) |
| Renouvellement (addition, création de clé, taux invalides, débordement, atomicité) | 05 §7.3 ; 03 §4 | `test_environment_grid.gd` | Exécuté |
| Bilan énergétique et mortalité | 01 T-02 à T-05 ; 03 §2.G | Aucun | À écrire |
| Abandon atomique du cycle | 03 §1.1, §4 ; décision B | Aucun | À écrire |
| Déterminisme (RNG Option 2) | 01 §12 ; 03 §2.I | Aucun | À écrire |
| Sauvegarde autonome | 02 §8 ; décision A | Aucun | À écrire |
| Restauration invalide ou incompatible | 02 §8.1, §8.2 ; décision C | Aucun | À écrire |

---

## 7. Résultats d'exécution

Dernière exécution documentée : Implémentation 03, sur le dépôt `D:\godot\aimergent` (branche `main`), commit `e556073` ; CI `ci.yml` réussie sur ce commit (run 52779120203).

- **Commande** : `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 -GodotExe "D:\godot\Godot_v4.8-stable_win64_console.exe"`
- **Deuxième runner** : `Godot_v4.8-stable_win64_console.exe --headless --path D:/godot/aimergent --script res://tests/test_runner.gd`
- **Version Godot** : `4.8.stable.official.6b1d9928d`
- **Code de sortie** : `0` (les deux runners)
- **Totaux** : 348 assertions réussies, 0 échec, 0 test invalide.
- **Sortie** : aucune ligne d'erreur ni d'avertissement.
- **Contrôle de sensibilité** (`TestEnvironmentGrid`) : désactivation de la couverture de grille (2 échecs), élargissement de la borne haute d'indexation (1 échec), acceptation des stocks négatifs (2 échecs), garde de stock existant retirée (4 échecs), règle `grid_origin ≤ world_min` réintroduite (10 échecs), garde de cellule nulle retirée (erreurs runtime). Chaque mutation a été restaurée.

Vérification complémentaire : `tests/fixtures/default_grid.gd` n'est pas exécuté ; sa vérification de parse n'a pas été refaite dans cette exécution (voir §5.2).

---

### 7.bis Périmètre des vérifications

Ces opérations ne sont pas équivalentes. Chacune démontre une chose précise :

| Opération | Ce qu'elle démontre | État actuel |
|-----------|---------------------|-------------|
| Import headless (`--import`) | Reconstruction du cache des `class_name`. | Exécuté en CI. |
| Vérification syntaxique (`--check-only`) | Compilation et typage de chaque script listé. | Exécuté en CI sur `src/` et `tests/`, **sauf** `tests/fixtures/default_grid.gd` (exclu, voir ci-dessous). |
| Exécution des tests (runners officiel et alternatif) | Assertions des suites unitaires. | Exécuté en CI et localement : 348 assertions réussies, 0 échec. |
| Démarrage complet du projet | Lancement d'une scène et d'une boucle de simulation. | **Non validé.** Aucune scène n'existe. Un lancement headless affiche « no main scene defined » mais ne se termine pas dans 60 s. |

**Dette technique** : `tests/fixtures/default_grid.gd` ne compile pas (`Vector3.new` introuvable en Godot 4.8). Il est exclu explicitement de la vérification syntaxique dans `ci.yml` et n'est chargé par aucun runner. Cette exclusion doit être levée (correction ou suppression) avant toute utilisation de cette fixture. La réussite de la CI ne signifie donc pas que tous les scripts du dépôt sont compilés.

## 8. Limites

- Les suites testent les classes de production, mais avec des données abstraites : elles vérifient la conformité aux règles de conception, pas la pertinence biologique des valeurs.
- Godot 4.8 n'accepte pas les collections typées imbriquées (`Dictionary[int, Dictionary[int, float]]`). Les tests vérifient donc les types à l'exécution, sur le dictionnaire interne non typé (voir 03 §6).
- `Vector3` est en float 32 bits : les bornes du monde sont donc limitées à cette plage, alors que `cell_size` est un float 64 bits.
- GDScript 4.x n'a pas d'exceptions : une erreur d'exécution dans un test peut interrompre la fonction. Le runner détecte un arrêt avant le nombre d'assertions déclaré, mais pas une erreur survenant après l'enregistrement de toutes les assertions (limite documentée dans `test_runner_main.gd`).
- Les `null` passés comme paramètres typés (`Array[Cell]`, `Dictionary[int, Dictionary]`) et les non-dictionnaires comme valeurs de ce dictionnaire sont refusés par le moteur avant la fonction : aucun `OpResult`, et le processus ne se termine pas. Ils ne sont pas testables sans bloquer le runner ; voir M1_In_Progress, point 16.
- Les tests de reproductibilité (RNG Option 2) et de sauvegarde ne sont pas implémentés.
- La CI ne démarre pas le projet complet (aucune scène n'existe) ; `pr-validation.yml` n'est pas encore éprouvé.
- Le seuil de neutralisation et les tolérances numériques ne sont pas fixés : les tests de valeurs proches du seuil restent bloqués.

---

## 9. État Git

Mise à jour documentaire post-Implémentation 03 : voir le suivi M1 (commit `e556073`).
