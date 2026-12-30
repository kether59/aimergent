# ADR-0002 — Seuil de neutralisation τ = 0 en M1

## Statut : ACCEPTED

**Date** : 2026-12-30

**Milestone** : M1

## Contexte

La conception 01 (§9.3) prévoit une neutralisation des petites quantités positives sous un seuil de tolérance `τ`. Elle demande que ce seuil soit documenté pour chaque domaine et ne fixe aucune valeur. Le suivi M1 (point 1 de la section 5) indiquait `τ` comme bloquant pour `EnvironmentGrid.read_stock` et pour `commit_reactions`. Aucune valeur n'avait été inventée.

## Décision retenue

**Décision τ-01 (utilisateur, 2026-12-30)** :

- **Valeur** : `τ = 0`.
- **Règle** : toute quantité strictement positive, finie et valide est exploitable.
- **Stock nul** : aucune ressource disponible.
- **Stock négatif** : violation d'invariant, jamais corrigée silencieusement.
- **Neutralisation des petites quantités positives** : désactivée en M1.
- **Conservation comptable** : aucune quantité positive n'est supprimée ou ignorée par application d'un seuil `τ`.

**Périmètre de la décision** : elle ne fixe ni les tolérances des bilans matière et énergie, ni `ε_dir`, ni les règles de dépassement dus aux arrondis. Ces points restent ouverts.

## Alternatives considérées

- **Laisser `τ` ouvert** : écarté par la décision utilisateur ; `read_stock` et les tests dépendants restaient bloqués sans nécessité démontrée.
- **Fixer `τ > 0` par une valeur de référence** : écarté. Aucune valeur n'a été justifiée par les sources, et `AGENTS.md` interdit d'inventer une valeur scientifique.

## Conséquences

Positives :
- `read_stock` ne dépend plus d'une valeur non fixée ; sa règle est entièrement déterminée.
- La conservation comptable est simplifiée : aucune quantité positive n'est ignorée.

Négatives et limites :
- En M1, `StockReading.neutralized` vaut toujours `0`. La notion de neutralisation est conservée dans la conception pour un éventuel milestone ultérieur, mais elle n'est pas active.
- Les tests de neutralisation multi-cycles et de valeurs proches d'un seuil (01 T-07, T-14 ; 04 §5.3.1, point 4) ne s'appliquent plus à M1. Ils ne sont pas supprimés de la conception, mais ils n'ont pas de cas d'application en M1.
- `commit_reactions` reste bloqué par les tolérances d'arrondi de `C_total ≤ Q` et `stock_final ≥ 0`, qui ne sont pas traitées par cette décision, et par l'allocation (`ResourceAllocator`, non implémenté).

## Références

- Conceptions : `docs/milestones/M1/design/01-organisme-unicellulaire.md` (§9.3, T-07, T-14), `03-interfaces-composants.md` (§2.C, §9.5, §10.1), `04-strategie-tests-tdd.md` (§5.3.1, point 4), `06-politique-numerique.md`.
- Suivi : `docs/milestones/M1/M1_In_Progress.md`, sections 1, 5 (point 1) et 6.
- Pas de remplacement d'un ADR antérieur.
