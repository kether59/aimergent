# AIMERGENT — M1 : Politique numérique

**Date** : 2026-12-30
**Statut** : document de synthèse. Il **ne crée aucune décision nouvelle** : il regroupe ce qui est décidé ou arbitré, y compris la décision **τ-01** (`τ = 0`, ADR-0002, 2026-12-30), et ce qui reste ouvert. **Validation humaine : non accordée.** Sauf mention contraire, rien de ce qui est décrit ici n'est implémenté dans `src/`.

**Sources faisant autorité** : ADR-0002 (décision τ-01) ; 01 §9.0 à §9.3 et §12.5 ; 02 §5.6, §6.1, §8.3 ; 03 §2.C et §10 ; 05 §4 à §6 ; `M1_In_Progress.md`, section 5 (points 1, 14, 15, 17 à 20). En cas d'écart, ces documents prévalent sur ce résumé.

---

## 1. Règles générales

1. **Non défini ≠ zéro.** Une valeur non renseignée dans une configuration est **refusée**. Elle n'est jamais remplacée par `0`, `false`, une chaîne vide ou une tolérance par défaut (02 §8.1, décision C). En Implémentation 02, les grandeurs requises sont initialisées à `NAN` précisément pour être refusées tant qu'elles ne sont pas renseignées.
2. **Stock absent = 0 UQS.** Pour les stocks, 05 §3 et §5 fixent qu'une clé absente de `Cell.substances` vaut 0 UQS, et qu'une clé présente de valeur 0 est un stock nul. **Cette convention ne s'étend pas aux paramètres** : un paramètre non renseigné n'a pas la valeur 0.
3. **Seuil ou tolérance non fixé : blocage.** Une fonction qui dépend d'un seuil non fixé ne peut pas être implémentée. Aucune valeur n'est inventée pour la débloquer.
4. **Arrondi négatif : jamais silencieux.** Une valeur négative résultant d'une erreur d'arrondi est rejetée ou signalée explicitement ; elle n'est jamais convertie en zéro (01 §9.3).
5. **Neutralisation et stock comptable.** La quantité réelle comptable reste dans le stock. Une quantité neutralisée n'est ni consommée, ni produite, ni supprimée, et n'est comptée qu'une fois même si elle reste sous le seuil pendant plusieurs cycles (01 §9.3, T-14 ; 03 §2.C). **En M1, la neutralisation des petites quantités positives est désactivée** (τ = 0, décision τ-01) : `neutralized` vaut `0`, et aucune quantité positive n'est ignorée.

---

## 2. Ce qui est décidé ou arbitré

| Élément | Statut | Source | Implémentation |
|---------|--------|--------|----------------|
| Positions et directions internes en float64, structures dédiées ; `Vector3` seulement aux frontières Godot | **Décision utilisateur validée** (D1) | `M1_In_Progress.md`, point 18 ; 01 §9.0 | Non implémentée (code en `Vector3` float32) |
| Float64 plutôt qu'entiers à pas fixe pour M1 | **Décision utilisateur validée** (D2) | point 18 | — |
| Persistance des valeurs critiques en bits IEEE 754 hexadécimaux | **Décision utilisateur validée** (D3) | point 18 ; 02 §8.3 | Non implémentée |
| Couverture géométrique : comparaison stricte des valeurs float64 représentées, sans tolérance géométrique implicite | **Décision utilisateur validée** (D4) | point 18 ; 01 §9.1 | Non implémentée (caractérisation float32 existante, point 15) |
| Compilation Godot en double précision : étude séparée, aucune migration globale en M1 | **Décision utilisateur validée** (D5) | point 18 | — |
| Entrées décimales : maximum 15 chiffres significatifs ; rejet au-delà ; hexadécimal IEEE 754 pour davantage de précision | **Décision utilisateur validée** | point 17 ; 02 §6.1 | Non implémentée ; contrôle automatisé des littéraux non défini |
| `grid_origin == world_min`, égalité stricte composante par composante | **Arbitrage de synchronisation A3**, résolu au point 14 | 01 §9.1 ; 02 §4 | Appliqué en float32 depuis `e556073` (correction B) |
| Périmètre de l'encodage exact : tout `float` autoritaire de l'état et de la configuration | **Arbitrage de synchronisation A1** | 02 §8.3 ; point 19 | Non implémenté |
| Format hexadécimal canonique (16 caractères minuscules, signe de zéro conservé, NaN et ±∞ refusés) | **Arbitrage de synchronisation A2** | 02 §8.3 ; point 19 | Non implémenté |
| Conversion RNG `u = n × 2^-53` pour `0 ≤ n < 2^53` | **Arbitrage de synchronisation A4** | 01 §12.5 ; point 19 | Non implémentée ; comportement hors domaine non spécifié |
| Pas de `sin`, `cos`, `exp` pour les directions déterministes en M1 ; racine carrée autorisée | **Arbitrage de synchronisation A5** | 01 §9.0, §12.5 ; point 19 | Non implémenté |
| Seuil `τ = 0` pour les stocks ; toute quantité strictement positive, finie et valide est exploitable ; neutralisation des petites quantités désactivée en M1 ; stock négatif = violation d'invariant, jamais corrigée | **Décision utilisateur validée (τ-01)** | ADR-0002 ; 01 §9.3 ; 03 §2.C, §9.5 | Non implémentée (`read_stock` non implémenté) |
| Règles de neutralisation binaire sous un seuil (01 V2.5.2) | Applicables seulement à un éventuel seuil `τ > 0`, non décidé | 01 §9.3, T-07, T-14 | Sans objet en M1 |
| Absence de clé = 0 UQS pour les stocks | **Convention de 05 V2.6.0 (validée)** | 05 §3, §5 | Non implémentée |
| Soldes nets d'une réaction comparés exactement à `0.0` | **Choix d'implémentation de l'Implémentation 02**, non tranché par la politique | `M1_In_Progress.md`, section 3 ter | Implémenté dans `reaction_validator.gd` |
| Comparaisons énergétiques (seuil de mortalité `reserves_finales ≤ 0`, bornage à `reserves_max`) exactes en float64, sans epsilon | **Décision utilisateur validée** (D1, M-C.DOC) ; **ne s'étend ni à la matière ni à la géométrie** | 02 §3.10 ; 03 §2.G ; ADR-0003 ; `M1_In_Progress.md`, section 1 bis | Non implémentée (`EnergySystem` absent) |
| Débordement arithmétique d'un intermédiaire énergétique non fini | **Décision utilisateur validée** (D6, M-C.DOC) : `NUMERIC_OVERFLOW`, sans saturation ni substitution | 03 §2.G, §2.D ; ADR-0003 | Non implémentée |

**Note sur les arbitrages A1 à A5** : ils proviennent de la mission de synchronisation. Ils sont documentés dans 01, 02 et 03, mais ne sont pas des décisions antérieures de l'utilisateur. Ils restent à valider humainement, comme les documents eux-mêmes.

---

## 3. Ce qui reste ouvert

Ces points ne sont **pas** décidés. Ils ne doivent pas être lus comme des valeurs nulles.

| Point ouvert | Portée | Bloque |
|--------------|--------|--------|
| Dépassement d'arrondi de `C_total ≤ Q` | **Résolu sans tolérance** (recalage déterministe borné, 01 §9.3, décision M-B.2) | `ResourceAllocator` |
| Tolérance d'arrondi de `stock_final ≥ 0` | **Sans objet : aucune tolérance** (comparaison `C ≤ Q` exacte, calcul `(Q − C) + P`, aucun clamp ; 03 §2.C, CR-06 et CR-16, 2027-01-01) | `commit_reactions` |
| Tolérances par domaine (UQS, UE, distances) | Exigées par 01 §9.3 ; aucune valeur. Chaque domaine doit définir les siennes | Les fonctions du domaine concerné |
| **ε_dir**, tolérance de normalité des directions | Valeur non fixée ; traitée séparément, dans le domaine des directions (01 §10.2) | Directions Cas A hors tolérance (04 §5.3.C). **Ne bloque pas `read_stock`** |
| Comparaison des quantités proches de zéro (`D_s ≈ 0`) | Résolu : `D_s == 0` est une égalité exacte ; toute demande positive est exploitable (01 §9.3, M-B.2) | `ResourceAllocator` (présent, M-B) |
| Ordre des tirages RNG, dérivation des identifiants, rejet | Non arbitrés (01 §12.5 ; 03 §10.12) | Déterminisme au-delà du tuplet (04 §5.3.E) |
| FMA et reproductibilité multiplateforme | À vérifier, non garanties (01 §9.0 ; 03 §10.13) | Toute propriété multiplateforme |
| Entiers supérieurs à 2^53, dont `seed` | Non arbitré (02 §8.3 ; 03 §10.17) | Restauration de `seed` |
| Contrôle automatisé des littéraux source (15 chiffres) | Mécanisme non défini (02 §6.1) | Vérification des littéraux du code et des tests |

---

## 4. Ce qui bloque `EnvironmentGrid.read_stock` et `commit_reactions`

- **`read_stock`** est, selon 03 §2.C, l'**unique** implémentation de la politique de tolérance. Il **n'est plus bloqué par un seuil non fixé** : τ = 0 (décision τ-01) détermine entièrement son comportement pour les stocks. Il est implémenté (M-A). **ε_dir n'en fait pas partie.**
- **`commit_reactions`** : la règle de `stock_final ≥ 0` ne bloque plus ; elle est garantie sans tolérance par `C ≤ Q` exact et `(Q − C) + P` (03 §2.C, 2027-01-01). `compute_productions` (03 §2.D, PR #9) et `commit_reactions` sont implémentés (2027-01-01). `ResourceAllocator` est présent (M-B).
- L'**Implémentation 04** (moteur de cycle) dépend de ces deux fonctions. Elle reste bloquée par le moteur de cycle et `build_requests`, non implémentés ; ses dépendances `compute_productions` et `commit_reactions` sont implémentées (contrat de `commit_reactions` : 03 §2.C, CR-01 à CR-17).

---

## 5. Ambiguïtés relevées (non résolues ici)

- **A. Zéro de l'allocation** : **résolu (M-B.2, correction finale).** 01 §9.3 précise désormais que `D_s == 0` est une égalité exacte, sans tolérance, et que toute demande positive est exploitable, même très petite (décision τ = 0, 05 §6.3).
- **B. Comparaison exacte des soldes nets** : la comparaison à `0.0` dans `ReactionValidator` est un choix d'implémentation. Elle n'est pas une règle de la politique, qui exige une tolérance propre au domaine UQS. À confirmer lors de la définition de cette tolérance.
- **C. Dépassement d'arrondi** : pour `C_total ≤ Q`, tranché (recalage déterministe borné, 01 §9.3, aucune tolérance). Pour `stock_final ≥ 0`, aucune tolérance n'est retenue (CR-06, CR-16 ; 03 §2.C) : la vérification est exacte et sans clamp.

---

## 6. Ce que ce document ne fait pas

- Il ne fixe aucune valeur de ε_dir ni de tolérance. La seule valeur de seuil qu'il reprend, `τ = 0`, provient de la décision τ-01 de l'utilisateur.
- Il n'implémente rien et ne modifie aucun test.
- Il ne valide aucun document de conception.
