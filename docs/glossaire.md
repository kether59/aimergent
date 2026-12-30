# AIMERGENT — Glossaire

**Date** : 2026-12-30
**Statut** : index de termes. Il ne crée aucune définition nouvelle : chaque entrée renvoie au document qui fait autorité. En cas d'écart, le document source prévaut.

Les termes sont regroupés selon leur nature. Une même abréviation peut avoir un sens différent dans une autre catégorie ; la catégorie est indiquée.

---

## 1. Termes physiques et de matière (abstraits)

| Terme | Définition | Source |
|-------|------------|--------|
| **UQS** (unité abstraite de quantité de substance) | Unité de comptabilité de substance. Ce n'est **pas** une concentration : aucune conversion vers mol/L n'est définie en M1. | 01 §4.2 ; 05 §2 |
| **Substance** | Entité identifiée par un `substance_id` entier, avec un nom, une formule optionnelle et une unité (`"UQS"`). | 02 §3.1 ; 05 §4 |
| **Stock comptable** (`stock_real`) | Quantité réellement enregistrée dans `Cell.substances`. Seules les consommations et productions effectives la modifient. | 05 §2 et §6.10 ; 03 §1.2 |
| **Quantité exploitable** (`exploitable`) | Quantité retenue par les calculs d'avancement et d'allocation **après** application de la politique de tolérance. Elle ne remplace jamais le stock comptable. | 05 §2 ; 01 §9.3 ; 03 §2.C |
| **Quantité neutralisée** (`neutralized`) | Portion du stock présente mais non prise en compte pendant le cycle. Elle n'est ni consommée ni supprimée. **En M1, la neutralisation est désactivée** : `neutralized` vaut `0` (τ-01). | 01 §9.3 ; 03 §2.C ; ADR-0002 |
| **Écart numérique** | Différence produite par une opération numérique (arrondi, agrégation). Elle est tracée séparément de la simple neutralisation. | 01 §9.3 |
| **Seuil τ** | Seuil de neutralisation. **Décidé : τ = 0 en M1** (décision τ-01) : toute quantité strictement positive, finie et valide est exploitable. | ADR-0002 ; 01 §9.3 |
| **Renouvellement** (`renewal_rates`) | Flux externe ajoutant une quantité à un stock de cellule et de substance, en UQS/cycle, après les réactions. | 05 §7.3 ; 02 §3.6 |
| **Cellule** (`Cell`) | Unité spatiale de l'environnement, portant un stock par substance. | 02 §3.4 ; 05 §4 |

---

## 2. Termes énergétiques (abstraits)

| Terme | Définition | Source |
|-------|------------|--------|
| **UE** (unité d'énergie abstraite) | Unité de comptabilité énergétique du simulateur. Aucune correspondance quantitative avec le kJ/mol n'est définie en M1. | 01 §6.4, §6.6 |
| **Réserves** (`reserves`) | Énergie stockée, en UE, bornée dans `[0, reserves_max]`. | 01 §3.1 |
| **`reserves_max`** | Capacité maximale de stockage, en UE. Paramètre fixe. | 01 §3.1 |
| **`reserves_initiales`** | Paramètre de création : réserve au début de la simulation. Dans 01 §6.2, §6.5 et §15.1, ce nom désigne aussi la réserve de début de cycle. | 01 §15.1 ; suivi, point 6 |
| **`reserves_debut`** | Réserve de début de cycle, nom utilisé dans 03 et 04. Équivalent de `reserves_initiales` au sens de 01 §6.2. | 03 §2.G |
| **Maintenance** | Dépense en UE par seconde, prélevée même sans déplacement. | 01 §6.2 |

---

## 3. Termes métaboliques

| Terme | Définition | Source |
|-------|------------|--------|
| **Réaction** (`MetabolicReaction`) | Transformation décrite par des réactifs, des produits et des paramètres énergétiques abstraits. | 01 §5.1 ; 02 §3.2 |
| **Coefficient stœchiométrique** (`a(r, s)`) | Quantité de substance consommée ou produite par unité de réaction. Unité : UQS/UR. | 05 §2 et §6 |
| **UR** (unité de réaction) | Unité d'avancement d'une réaction. Ne se convertit pas en UQS ni en UE. | 01 §5.2 ; 05 §2 |
| **ξ** (xi, quantité de réaction réalisée) | Nombre d'unités de réaction effectivement réalisées pendant un cycle. Unité : UR/cycle. | 01 §5.2 |
| **ξ_max** | Avancement maximal demandé par un organisme, pris isolément, sur l'état exploitable de sa cellule, limité par `limite_debit`. | 05 §2 et §6.2 ; 03 §2.D |
| **ξ_effectif** | Avancement effectivement appliqué, unique pour tous les réactifs d'une réaction, après allocation concurrente. | 03 §2.E ; 05 §6.4 |
| **Demande** (`required_quantity`, `d`) | Quantité de réactif nécessaire pour atteindre `ξ_max` pendant le cycle : `d = ξ_max × a`. Ce n'est pas un avancement. Unité : UQS/cycle. | 05 §2 ; 03 §2.E |
| **`limite_debit`** | Plafond de réaction réalisable par cycle, en UR/cycle. `0` signifie que la réaction ne peut pas progresser ; une valeur négative ou non finie est invalide. | 01 §5.2 ; 02 §3.2 (décision D3) |
| **`energie_attribuee_par_UR`** | Énergie abstraite attribuée à une unité de réaction, en UE/UR, `≥ 0`. Paramètre du moteur, indépendant de ΔG. | 01 §6.6.1 |
| **`fraction_recuperee`** | Part de l'énergie attribuée récupérée par l'organisme, dans `[0, 1]`. | 01 §6.6.2 |
| **Énergie récupérée** (`E_récupérée`) | Énergie ajoutée aux réserves : `ξ × energie_attribuee_par_UR × fraction_recuperee`. | 01 §5.2 |
| **Énergie dissipée** | Part non récupérée, non stockée : `ξ × energie_attribuee_par_UR × (1 − fraction_recuperee)`. | 01 §5.2 |
| **ΔG** (`delta_g_reaction`) | Variation d'énergie libre de Gibbs de référence, en kJ/mol. **Ne pilote pas le moteur M1.** | 01 §6.6.1 |
| **ΔG°'** | Variation d'énergie libre standard, référence scientifique de ΔG selon la convention biochimique. Ne doit pas être confondue avec une valeur de ΔG dans des conditions quelconques. | 01 §5.1.1 |
| **`delta_g_type`** | Nature de ΔG : `ABSENT`, `STANDARD_BIOCHEMICAL` ou `CONDITIONAL`. | 02 §3.2 (décision D1) |

---

## 4. Termes numériques

| Terme | Définition | Source |
|-------|------------|--------|
| **float64** | Réel IEEE 754 binaire sur 64 bits. Type `float` de GDScript. Référence interne du contrat M1. | 01 §9.0 ; 02 §5.6 |
| **float32** | Réel sur 32 bits. Précision des composantes de `Vector3`. Ne doit pas servir de référence interne. | 01 §9.0 |
| **`Vec3d`** | Nom de travail de la structure géométrique float64. | 03 §10.16 |
| **`Vector3` / `Vector3i`** | Types natifs Godot. `Vector3` est float32 ; `Vector3i` est entier. Utilisés aux frontières (rendu, API) ou pour les entiers (`grid_dims`). | 01 §9.0 ; 03 §10.14 |
| **D4 (couverture)** | Comparaison stricte des valeurs float64 représentées, sans tolérance géométrique implicite. | `M1_In_Progress.md`, point 18 |
| **Hexadécimal IEEE 754** | Représentation exacte des bits d'un float64, en 16 caractères hexadécimaux. Forme autoritaire de persistance. | 02 §8.3 (A2) |
| **15 chiffres significatifs** | Limite des entrées décimales de configuration et de littéraux. Au-delà, rejet ou écriture hexadécimale. Les zéros de tête et de fin ne sont pas comptés. | 02 §6.1 ; point 17 |
| **ε_dir** | Tolérance de normalité des directions : `|‖d‖ − 1| ≤ ε_dir`. **Valeur non fixée.** | 01 §10.2 |
| **τ** (seuil) | Voir §1 : `τ = 0` en M1 (décision τ-01). | ADR-0002 |
| **Tolérance** | Écart accepté entre deux valeurs. En géométrie M1, elle est **nulle** (D4). Dans les autres domaines, elle doit être définie par domaine et n'est pas encore fixée. | 01 §9.3 ; 02 §5.6 |
| **Tuplet RNG** | Identifiant d'un événement aléatoire : `(seed, organism_id, cycle, event_type, context_index)`. Les composantes ne sont jamais additionnées. | 01 §12.1 ; 03 §2.I |
| **`seed`** | Graine explicite de la simulation. Entier : son relevé par Godot au-delà de 2^53 n'est pas arbitré. | 01 §12 ; 02 §8.3 |
| **Déterminisme** | Mêmes entrées dans une même configuration donnent le même résultat. **Ne doit pas être confondu avec la reproductibilité multiplateforme**, non garantie. | 01 §12.4 |

---

## 5. Termes biologiques et de simulation

| Terme | Définition | Source |
|-------|------------|--------|
| **Organisme** (`Organism`) | Unité biologique simulée ; ne correspond pas forcément à un nœud Godot. | 01 §3.1 ; AGENTS.md §5 |
| **Cycle** | Unité de temps de la simulation. Pas fixe de 1/30 s en M1. | 01 §11.1 ; AGENTS.md §7 |
| **Mortalité** | Fin de vie d'un organisme, déclenchée par un épuisement énergétique (`reserves ≤ 0`). L'asphyxie n'est pas arbitrée. | 01 §6.5, §8 ; suivi, point 2 |
| **Neutralisation** | Traitement d'une petite quantité positive comme non exploitable, sans la retirer du stock. **Désactivée en M1** (τ-01). | 01 §9.3 ; ADR-0002 |

---

## 6. Termes de code et de conception

| Terme | Définition | Source |
|-------|------------|--------|
| **`AquaticEnvironment`** | Classe de géométrie et de volume de l'environnement. Le nom `Environment` a été écarté car il est réservé par Godot 4. | 02 §3.5 ; suivi, point 12 |
| **`EnvironmentGrid`** | Composant d'accès à la grille et aux stocks (fonctions statiques). Le nom `CellLookupSystem` n'apparaît dans aucun document ; le composant est `EnvironmentGrid`. | 03 §2.C ; suivi, point 20 (e) |
| **`cell_id`** | Indice de cellule : `x + grid_dims.x × (y + grid_dims.y × z)`. Convention unique (décision D). | 02 §5.5 ; 03 §1.1 |
| **`grid_dims`** | Nombre de cellules par axe. Entier (`Vector3i`). | 02 §3.5 |
| **`grid_origin`** | Coin d'origine de la grille. Égal à `world_min` en M1 (arbitrage A3). | 01 §9.1 |
| **`world_min` / `world_max`** | Bornes du volume aquatique. | 01 §9.1 |
| **`cell_size`** | Taille d'une cellule, en m. | 01 §9.1 |
| **`OpResult`** | Résultat typé d'une opération : `OK`, `OK_EMPTY` ou `ERROR`. Un `ERROR` n'est jamais converti en valeur par défaut. | 03 §1.1 |
| **Catégorie d'erreur** | Code d'erreur d'un `OpResult` : par exemple `INVALID_VALUE`, `INVALID_TYPE`, `UNKNOWN_SUBSTANCE`, `INVALID_CELL`, `NUMERIC_OVERFLOW`, `RNG_INVALID` (réservé au tirage RNG). | 03 §1.1 ; 04 §5.3.A |
| **`save_format_version`** | Version du format de sauvegarde. Valeur `1` au lancement de M1. | 02 §12, décision 5 |
| **Décision A, B, C, D** | Décisions utilisateur validées : persistance autonome, abandon atomique du cycle, refus de toute restauration forcée, indexation des cellules. | `M1_In_Progress.md`, section 1 |
| **τ-01** | Décision utilisateur : `τ = 0` en M1 ; neutralisation des petites quantités désactivée ; stock négatif = violation d'invariant. | ADR-0002 |
| **D1 à D5, A1 à A5** | D1 à D5 : décisions numériques validées par l'utilisateur. A1 à A5 : arbitrages de synchronisation, à valider. | `M1_In_Progress.md`, points 18 et 19 |
| **Stub** | Classe de test provisoire. Les stubs ont été retirés ; les tests s'exécutent sur les classes de production. | 04 §3 |
