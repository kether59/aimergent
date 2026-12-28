# AIMERGENT — Mission corrective M1 #4 : Rapport final

## État Git initial

- Branche : main
- Dernier commit avant mission : e5a344b92d420b6ee50f68d7ba2448fcf3434d9d (M1 fix review)
- État : working tree sale, modifications non commitées (pas de commit, pas de push dans le cadre de cette mission)
- HEAD : e5a344b92d420b6ee50f68d7ba2448fcf3434d9d

---

## Liste exacte des fichiers modifiés

| Fichier | Type | Modifications |
|---------|------|----------------|
| `tests/stubs/reaction_validator.gd` | Stub de test | Renforcement : exactement 2 éléments par entrée ; `substance_id` entier (TYPE_INT) ; coefficient numérique, strictement positif (>0) et fini (rejette NaN et INF via `coefficient != coefficient` et borne > 1e308) ; contrôle des doublons intra-liste conservé. En-tête révisée pour n’énumérer que les règles effectivement implémentées. |
| `docs/milestones/M1/M1_In_Progress.md` | Documentation | Suppression de la mention de l’option RNG écartée (Option 1) ; « les deux options sont spécifiées » remplacé par « Option unique retenue » ; description du runner corrigée (`test_runner.gd` est aussi un SceneTree, pas Node). |
| `docs/milestones/M1/design/02-modele-donnees-et-persistance.md` | Documentation | Harmonisation de la note sur les champs optionnels avec `has_delta_g_reaction` : présence de `delta_g_reaction` explicitée par le booléen `has_delta_g_reaction` (§3.2) plutôt que valeur sentinelle seule. |
| `docs/milestones/M1/design/03-interfaces-composants.md` | Documentation | Corrigé l’exemple GDScript invalide `return self._registry.get(id) or null` en `return self._registry.get(id)` (GDScript 4.x n’a pas d’opérateur `or` sur le retour de Dictionary). |
| `tests/run_tests.ps1` | Script PowerShell | Vérification que le chemin Godot résolu désigne un fichier exécutable (`Test-Path $ResolvedExe -PathType Leaf`) et non un répertoire. Garde les 3 seules sources autorisées (-GodotExe, GODOT_EXE, PATH `godot`), vérification de version ^4.8, propagation fidèle du code de sortie. |

---

## Corrections réalisées

### 1. ReactionValidator (stub de test)

Le stub valide désormais :

- chaque entrée `[substance_id, coefficient]` comporte **exactement 2 éléments** (refus si taille != 2 ou non-Array) ;
- `substance_id` est de type `int` (refus sinon) ;
- `coefficient` est numérique (int ou float), **strictement positif (> 0)** et **fini** (rejet de NaN via `coefficient != coefficient`, rejet de l’infinie via borne supérieure) ;
- aucun doublon de `substance_id` intra-liste (réactifs et produits).

Règles encore non couvertes par le stub (attendues du moteur réel) : existence des `substance_id` dans le registre global, unicité du `reaction_id`, cohérence des champs ΔG, `fraction_recuperee` ∈ [0,1], `limite_debit` ≥ 0, `conditions` vide en M1, solde net nul avec `energie_attribuee_par_UR > 0`.

### 2. Documentation M1 — `M1_In_Progress.md`

- Supprimé le paragraphe décrivant l’option RNG écartée (Option 1).
- Remplacé « les deux options sont spécifiées » par « Option unique retenue » dans la table des décisions (§7).
- Corrigé §9 : `test_runner_main.gd` (SceneTree) et `test_runner.gd` (SceneTree) fonctionnent en mode headless avec Godot 4.8 (la mention Node a été supprimée, les deux runners sont basés sur SceneTree avec point d’entrée `_initialize()`).

### 3. Doc 02 — Champs optionnels

La note sur les champs optionnels GDScript a été harmonisée : pour `delta_g_reaction`, la présence est explicitée par `has_delta_g_reaction: bool = false` (§3.2), plutôt que de se fier uniquement à une valeur sentinelle. `delta_g_reaction = 0.0` peut être une valeur réelle de ΔG (équilibrage) ; seule `has_delta_g_reaction == false` signifie « absent ».

### 4. Doc 03 — Pseudo-code GDScript invalide

L’expression `return self._registry.get(id) or null` n’est pas valide en GDScript 4.x (pas d’opérateur `or` sur le retour nullable). Elle a été remplacée par `return self._registry.get(id)` qui retourne déjà `null` quand l’ID est absent.

### 5. Runner PowerShell — Vérification executable

Ajout de `Test-Path $ResolvedExe -PathType Leaf` après résolution du chemin pour rejeter un répertoire ou un chemin non fichier. Les messages d’erreur utilisent `Write-Host` (pas d’exception PowerShell bruyante) et le code de sortie est `1` en cas d’échec de détection.

---

## Vérifications obligatoires

### Tests exécutés sous Godot 4.8

**Godot utilisé** : `D:\godot\Godot_v4.8-stable_win64_console.exe` (4.8.stable.official.6b1d9928d)

- `test_runner_main.gd` : 17 assertions réussies, 0 échec, sortie 0.
- `test_runner.gd` : 17 assertions réussies, 0 échec, sortie 0.
- `run_tests.ps1 -GodotExe ...` : succès (code de sortie 0).
- `run_tests.ps1 -GodotExe C:\nonexistent\godot.exe` : échec immédiat, message d’erreur, sortie non nulle.

**Répartition** : 11 assertions (`TestSubstances`) + 6 assertions (`TestReactionValidator`) = 17 assertions au total.

### Scénarios négatifs (contrôlés via liste temporaire puis nettoyée)

| Scénario | Résultat observé | Code de sortie |
|----------|------------------|----------------|
| `expected_assertions()` absente | `ERROR: … n'expose pas expected_assertions()` | 1 |
| Nombre déclaré incorrect (1 enregistrée vs 5 déclarée) | `INVALID: … n'a enregistré 1 assertion(s) mais a déclaré 5` | 1 |
| Assertion échouée | `FAIL: … (1 échec(s))` + détails | 1 |
| Interruption prématurée (erreur runtime après 2 assertions sur 3 déclarées) | `INVALID: … n'a enregistré 2 assertion(s) mais a déclaré 3` | 1 |

Tous les scénarios négatifs sont détectés et le runner se termine avec un code de sortie non nul.

### Validation du stub ReactionValidator (script temporaire, supprimé)

Cas vérifiés (tous retournent `false` sauf la base valide) :
- coefficient = 0.0 → rejeté ;
- coefficient = NaN → rejeté ;
- coefficient = INF → rejeté ;
- doublon de `substance_id` → rejeté ;
- `substance_id` de type float → rejeté ;
- entrée de 3 éléments → rejeté ;
- entrée non-Array → rejeté.

---

## Limites restantes

- Le stub `ReactionValidator` ne couvre pas les règles métier attendues du moteur réel : existence des `substance_id` dans le registre global, unicité du `reaction_id`, cohérence des champs ΔG, `fraction_recuperee` ∈ [0,1], `limite_debit` ≥ 0, `conditions` vide en M1, solde net nul avec `energie_attribuee_par_UR > 0`.
- Aucune couverture du moteur biologique M1 n’est revendiquée (aucun test de métabolisme, concurrence, cycle, mortalité, RNG/reproductibilité de l’engine).
- GDScript 4.x n’a pas de types nullables ; les autres champs optionnels utilisent des valeurs sentinelles documentées (`String = ""`, `float = 0.0`).

---

## Conclusion

### A — CORRECTIONS TERMINÉES — INFRASTRUCTURE DE TESTS VALIDÉE (couverture stubs uniquement)

Toutes les corrections requises par la revue indépendante du commit `e5a344b` sont appliquées et réellement exécutées sous Godot 4.8 : 17 assertions réussies, 0 échec, codes de sortie vérifiés (0 en succès, 1 en échec). Les scénarios négatifs (absence de `expected_assertions()`, nombre incorrect, assertion fausse, interruption) sont correctement détectés.

### B — NON TERMINÉ — HORS PÉRIMÈTRE DE CETTE MISSION

- Implémentation du moteur biologique M1 et de ses tests fonctionnels.
- Décisions scientifiques nouvelles ou ADR : aucune ajoutée.

Le modèle biologique validé V2.5.2 n’a pas été modifié.

---

## État Git final

- Branche : `main`, HEAD : `e5a344b92d420b6ee50f68d7ba2448fcf3434d9d`
- 5 fichiers modifiés, aucun fichier non suivi restant.
- Aucun commit, aucun push effectué (validation à effectuer par l’utilisateur).
