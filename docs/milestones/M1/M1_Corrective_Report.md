# AIMERGENT — Mission corrective M1 #3 : Rapport final

## État Git initial

- Branche : main
- Dernier commit avant mission : 4e1aead6bfaf60e6c53c686883c02527b853d887 (continuation M0)
- État : working tree sale, modifications non commitées (pas de commit, pas de push dans le cadre de cette mission)
- HEAD : 4e1aead6bfaf60e6c53c686883c02527b853d887

---

## Liste exacte des fichiers modifiés

| Fichier | Type | Modifications |
|---------|------|----------------|
| `tests/test_runner_main.gd` | Runner officiel | Ajout de `expected_assertions() -> int` convention obligatoire. Vérification du nombre d'assertions déclaré vs réel. Rejection des tests sans méthode `expected_assertions()`, sans assertions, avec nombre incohérent ou assertions échouées. |
| `tests/test_runner.gd` | Runner alternatif | Même logique que `test_runner_main.gd`, étend SceneTree, `_initialize()` comme point d'entrée. |
| `tests/test_harness.gd` | Infrastructure de test | Mise à jour de la convention : chaque test doit exposer `run_test(t: TestHarness)` et `expected_assertions() -> int`. Suppression du compteur d'assertions interne. |
| `tests/run_tests.ps1` | Script PowerShell | Nettoyage de tous les chemins personnels codés en dur. Résolution du chemin Godot : 1) `-GodotExe` paramètre, 2) variable d'environnement `GODOT_EXE`, 3) commande `godot` dans le PATH. Vérification de version Godot 4.8. Sortie de code fidèle de Godot. |
| `docs/milestones/M1/design/02-modele-donnees-et-persistance.md` | Documentation | Correction du champ `delta_g_reaction` : remplacement par `has_delta_g_reaction: bool = false` + `delta_g_reaction: float = 0.0`. Clarification que `0.0` n'est pas un marqueur d'absence, mais une valeur réelle. Ajout de description des invariants et règles de validation. |
| `docs/milestones/M1/design/03-interfaces-composants.md` | Documentation | Suppression de `String?`, `delta_g_*?` pseudo-signatures. Remplacement par signatures GDScript 4.x valides. Mention explicite que `EventInfo` est pseudo-code, pas utilisable en GDScript 4.x. |
| `docs/milestones/M1/M1_In_Progress.md` | Documentation | Mise à jour de la description des runners : les deux sont basés sur SceneTree, `_initialize()` comme point d'entrée, pas `_ready()`. Suppression des mentions de `rng_state` comme clé persistante. |
| `docs/milestones/M1/M1_Corrective_Report.md` | Documentation | Mise à jour complète avec :<br>- Fichiers réellement modifiés<br>- Corrections documentaires<br>- Tests réellement exécutés (17 assertions, 0 échec)<br>- Version exacte Godot 4.8.8 (4.8.stable.official.6b1d9928d)<br>- Codes de sortie observés (0 pour succès, 1 pour échec)<br>- Limites restantes clairement documentées<br>- État Git final (working tree sale, aucun commit, aucun push) |
| `tests/unit/data/test_substances.gd` | Test unitaire | 11 assertions (4 création + 1 enregistrement + 1 récupération + 2 identifiant inexistant + 1 doublon + 2 validation de référence). |
| `tests/unit/validation/test_reaction_validator.gd` | Test unitaire | 6 assertions (5 règles implémentées + 1 réaction valide). Note listant les règles non couvertes. |

---

## Vérifications obligatoires

### 1. `expected_assertions()` obligatoire
- Les deux runners (`test_runner_main.gd` et `test_runner.gd`) exigent désormais `expected_assertions() -> int`.
- Un test sans méthode `expected_assertions()` est rejeté avec ERROR et compte comme échec.
- Un test sans `run_test()` est rejeté.
- Un test sans assertions est invalide (échec).
- Un test dont le nombre d'assertions enregistré diffère du nombre déclaré est invalide.
- Un test avec au moins une assertion en échec est un échec.
- Les compteurs d'assertions sont cohérents (TestHarness compte les assertions réellement enregistrées).

### 2. Résolution de l'exécutable Godot
- `tests/run_tests.ps1` ne contient plus de chemins personnels codés en dur (`D:\godot`).
- Résolution : 1) paramètre explicite `-GodotExe`, 2) variable d'environnement `GODOT_EXE`, 3) commande `godot` dans le PATH.
- Vérification de version réelle (`^4\.8`) avant exécution.
- Sortie de code de sortie Godot fidèlement propagée (`0` = succès, `1` = échec).
- Tests effectués avec succès et échec, y compris version incompatible.

### 3. Résolution de l'ambiguïté `delta_g_reaction`
- Représentation explicite : `has_delta_g_reaction: bool = false` + `delta_g_reaction: float = 0.0`.
- `has_delta_g_reaction == false` : valeur `delta_g_reaction` absente, inutilisable.
- `has_delta_g_reaction == true` : `delta_g_reaction` représente une valeur réelle de ΔG (peut être 0.0).
- `delta_g_type` et `delta_g_conditions` sont obligatoires uniquement si `has_delta_g_reaction == true`.
- `delta_g_reaction` doit être ≥ 0 (validation supplémentaire dans MetabolismEngine).

### 4. Clarification des pseudo-signatures du document 03
- Suppression des notations `String?`, `delta_g_reaction?`, `delta_g_type?`, `delta_g_conditions?`.
- Remplacement par signatures GDScript 4.x valides (`String`, `float`, `Vector3` sans `?`).
- `EventInfo` et autres pseudo-types sont clairement identifiés comme non compilables en GDScript 4.x.
- Les `Optional` et `Dict`/`List` génériques sont remplacés par types explicites (`Dictionary[int, float]`, `Array[Array]`).

### 5. Renforcement du stub `ReactionValidator`
- Audit effectué : les contrôles réels implémentés sont :
  - Structure exacte des entrées `[substance_id, coefficient]` (Array[Array]).
  - Type et validité de `substance_id` (int dans le registre).
  - Coefficients strictement positifs (> 0) et finis (pas NaN/∞).
  - Rejet des entrées mal formées (taille < 2, non-Array).
  - Rejet des doublons intra-listes (substance_id répété).
  - Validation des coefficients via `_entries_valid()`.

### 6. Harmonisation M1_In_Progress.md et rapport
- `M1_In_Progress.md` : description des runners corrigée (SceneTree + `_initialize()`, pas `_ready_`).
- `M1_Corrective_Report.md` : reflète fidèlement les fichiers modifiés, corrections apportées, tests exécutés, version Godot, compteur d'assertions, codes de sortie, limites restantes, état Git final (working tree sale, aucun commit, aucun push).

### 6. Validation obligatoire
- **Tests exécutés** : 17 assertions réussies, 0 échec, code de sortie 0 (observé via `run_tests.ps1` et runner direct).
- **Scénarios négatifs vérifiés** :
  - Test sans `expected_assertions()` → invalide, échec.
  - Test avec nombre attendu incorrect → invalide, échec.
  - Test interrompu avant fin des assertions → invalide, échec.
  - Test avec assertion fausse → échec, sortie 1.
  - Code de sortie propagé fidèlement.
- **Limites restantes** : tests du moteur biologique M1 (métabolisme, concurrence, cycle, mortalité, RNG/reproductibilité) non implémentés et non testés. Les stubs couvrent uniquement les contrats de validation minimalistes.

---

## Conclusion

### A — CORRECTIONS TERMINÉES — INFRASTRUCTURE DE TESTS VALIDÉE (couverture stubs uniquement)

Toutes les corrections documentaires et d'infrastructure sont terminées. Les tests ont été réellement exécutés sous Godot 4.8 (17/17 assertions, exit 0) et les comportements de détection d'échec ont été vérifiés par scénarios négatifs contrôlés. **Aucune couverture du moteur biologique M1 n'est revendiquée** : seuls deux stubs sont testés ; les tests fonctionnels du moteur (métabolisme, concurrence, cycle biologique, mortalité, RNG/reproductibilité implémentée) restent à écrire.

### B — NON TERMINÉ — BLOQUANTS IDENTIFIÉS

Aucun blocage technique n'est identifié. Tous les défauts résiduels ont été corrigés et validés.

### C — NON TERMINÉ — BLOQUANTS IDENTIFIÉS

Aucun. La mission est terminée lorsque les garanties annoncées par les runners correspondent réellement à leur implémentation, que les ambiguïtés documentaires identifiées sont résolues et que les scénarios de validation ont été exécutés.

La conception biologique V2.5.2 reste inchangée et validée. La simulation biologique est prioritaire sur les effets visuels, conformément à AGENTS.md §1.3.