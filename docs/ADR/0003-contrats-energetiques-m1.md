# ADR-0003 — Contrats énergétiques M1

## Statut : ACCEPTED

**Date** : 2026-12-31

**Milestone** : M1

## Contexte

L'audit M-C.0 a identifié des incohérences entre les contrats énergétiques de la conception 02 et 03 : deux sources possibles pour `reserves_max` (`Organism` et `SimulationConfig`), une interface `EnergySystem.apply_balance(organism, …)` qui mutait l'organisme, des catégories d'erreur non harmonisées avec `ReactionValidator` et `MetabolismEngine`, et une tolérance énergétique non tranchée. Le propriétaire du projet a validé les arbitrages ci-dessous (mission M-C.DOC). Ils concernent des contrats partagés entre plusieurs composants, c'est pourquoi ils sont regroupés ici.

## Décisions retenues

Décisions validées par le propriétaire du projet, reportées dans les conceptions 02, 03 et 04.

- **D1 — Comparaisons énergétiques exactes.** Les comparaisons énergétiques sont exactes en float64, sans tolérance implicite : seuil de mortalité `reserves_finales ≤ 0`, bornage à `reserves_max`. Aucun epsilon. Cette décision ne s'étend ni à la matière (tolérance du stock final, toujours ouverte) ni à la géométrie.
- **D2 — Aucune valeur de production.** Aucune valeur par défaut de production n'est fixée pour les paramètres énergétiques non arbitrés. Les tests utilisent des fixtures locales, non normatives. Le pas `dt = 1/30 s` reste inchangé.
- **D4 — Atomicité du bilan.** Le bilan est entièrement calculé et validé avant toute mutation. En cas d'erreur, aucune mutation partielle. L'application du résultat est atomique au niveau du composant appelant. Une erreur de phase invalide le cycle complet (décision B).
- **D5 — Source unique de `reserves_max`.** `SimulationConfig.reserves_max` est l'unique source normative. `Organism` ne possède pas de champ `reserves_max`.
- **D6 — `NUMERIC_OVERFLOW`.** Tout produit, somme ou bilan intermédiaire non fini résultant d'un calcul produit `NUMERIC_OVERFLOW`. Aucune saturation silencieuse, aucune valeur de substitution.
- **D7 — `INVALID_CONFIG` pour les paramètres de réaction invalides en configuration.** Paramètre énergétique négatif, `fraction_recuperee` hors de `[0, 1]`, `limite_debit` négative lorsqu'elle est un paramètre de configuration invalide.
- **D8 — Cellule de début de cycle et agrégation.** Un organisme ne produit de demandes que pour sa cellule de début de cycle. `total_energy_gain` agrège ses allocations sans double comptage.
- **D9 — Catégories des calculs métaboliques.** `AllocationResult` est un résultat interne de confiance. Argument de fonction mal formé ou incohérent avec un autre argument fourni : `INVALID_REQUEST`. Valeur numérique invalide fournie à la frontière fonctionnelle : `INVALID_VALUE`. Réaction introuvable ou paramètre de réaction absent/invalide : `INVALID_CONFIG`. Intermédiaire arithmétique non fini résultant d'un débordement : `NUMERIC_OVERFLOW`. Incohérence interne d'un `AllocationResult`, dont `xi_effective` négatif ou non fini : `INVARIANT_VIOLATION`. Précisions arbitrées : `allocation.reaction_id` différent de l'identifiant de `reaction` dans `energy_dissipated` : `INVALID_REQUEST`.
- **D10 — Calcul pur.** `EnergySystem` ne reçoit pas d'`Organism` et ne modifie aucun état. Le contrat est `compute_balance(reserves_debut, gain, depense, reserves_max) -> OpResult`, dont la valeur est un résultat structuré contenant les réserves finales et l'état vivant final. Le composant appelant applique ce résultat.

Règle existante conservée (non modifiée) : **D3 — mortalité** : `reserves_finales ≤ 0` implique `alive = false` (01 §8.2, T-03). Aucun mécanisme direct d'asphyxie en M1.

## Conséquences

- `Organism.reserves_max` est retiré du modèle de données (02 §3.3).
- `EnergySystem.apply_balance(organism, …)` est remplacé par `compute_balance`, pur (03 §2.G, §6, §4 phase 10).
- Le bilan énergétique est testable sans instancier d'organisme.
- Les catégories d'erreur de `total_energy_gain` et `energy_dissipated` sont fixées (03 §2.D, D9).

## Points non couverts par cet ADR (restent ouverts)

- Tolérance du stock final `stock_final ≥ 0` dans `commit_reactions` (matière, non concernée par D1).
- Valeurs de production des paramètres énergétiques (D2 : aucune fixée).
- Asphyxie et causes environnementales directes de mortalité (hors périmètre M1).

## Alternatives écartées

- **`EnergySystem.apply_balance(organism, …)` avec mutation** : écartée par D10 (calcul et mutation séparés, atomicité D4).
- **Deux sources pour `reserves_max`** (`Organism` et `SimulationConfig`) : écartée par D5.
- **Tolérance énergétique implicite (epsilon)** sur le seuil de mortalité ou le bornage : écartée par D1.
- **Catégorie `INVALID_REQUEST` pour les paramètres de configuration invalides** : écartée par D7 et D9 (la catégorie `INVALID_REQUEST` est réservée aux arguments mal formés).

## Références

- `docs/milestones/M1/design/02-modele-donnees-et-persistance.md` §3.3, §3.6, §3.10, §6.1.
- `docs/milestones/M1/design/03-interfaces-composants.md` §2.D, §2.G, §4, §6.
- `docs/milestones/M1/design/04-strategie-tests-tdd.md` §5.3.1.
- `docs/milestones/M1/M1_In_Progress.md` §1 bis.
