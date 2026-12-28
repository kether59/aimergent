# AIMERGENT — Conception M1 05 : Sources de substances et disponibilité environnementale

**Status** : EN RÉVISION (mission corrective #6)
**Date** : 2026-12-28
**Références** : conceptions M1 01 à 04, `docs/milestones/M1/M1_In_Progress.md`

Ce document est une **conception**, pas une implémentation. Aucune décision n'est déclarée ACCEPTED.

---

## 1. Objectif et périmètre

Ce document définit le modèle de **stocks de substances** dans l'environnement et les **règles d'approvisionnement / consommation** utilisées par les réactions métaboliques et les processus de simulation.

### 1.1 Périmètre inclus

- Représentation des stocks cellulaires dans la grille 3D régulière (décision arbitrée, conception 02).
- Distribution spatiale des substances et organismes par cellule.
- Règles de consommation proportionnelle et allocation concurrentielle, avec respect des proportions stœchiométriques.
- Définition rigoureuse des sources et du renouvellement des substances (stock initial, réservoir externe, flux de renouvellement).
- Gestion des limites numériques et des valeurs flottantes (finitude, `is_finite()`).
- Initialisation, validation et persistance des stocks.
- Couverture des cas de test à automatiser ultérieurement.

### 1.2 Périmètre exclu

- Aucune implémentation métier / code source.
- Aucun test automatisé déclaré comme existant ou exécuté.
- Aucune substance considérée universellement nutritive : l'utilisabilité dépend des réactions configurées pour chaque organisme.
- Aucune génération automatique de réactions ni de chimie alternative.
- Aucune modification des documents de conception 01 à 04.

### 1.3 Principe scientifique

Le moteur est générique : il ne présuppose aucune composition chimique universelle, aucun élément obligatoire, aucun métabolisme terrestre particulier. La validation scientifique s'appuie sur des phénomènes documentés, sans invention de réaction ni de loi physique.

---

## 2. Terminologie

| Terme | Définition | Unité |
|-------|------------|-------|
| **Substance** | Entité chimique identifiée par un `substance_id` (int) présent dans le registre global (`SubstanceRegistry`). | — |
| **Stock cellulaire** | Quantité d'une substance stockée dans une cellule. | UQS |
| **Cellule** | Unité de la grille 3D régulière. Contient `substances : Dictionary[int, float]`. | — |
| **Organisme** | Entité vivante ayant une position (cellule) et des réactions métaboliques. Ne possède pas de stocks propres. | — |
| **Réaction métabolique** | Structure `MetabolicReaction` : `reactants`, `products`, `limite_debit`, etc. | — |
| **Coefficient stœchiométrique** | Nombre de UQS de substance consommées/produites par unité de réaction (UR). | UQS/UR |
| **Avancement (ξ)** | Nombre d'unités de réaction réalisées. | UR |
| **Avancement demandé (ξ_max)** | Avancement maximal qu'une réaction souhaiterait réaliser sur l'état initial, isolément. | UR |
| **Avancement alloué (ξ_alloué)** | Avancement accordé par substance après résolution concurrentielle. | UR |
| **Avancement effectif (ξ_effectif)** | Avancement réellement réalisé, limité par le réactif le plus contraignant après allocation. | UR |
| **Allocation** | Opération qui déduit une quantité de substance d'un stock cellulaire. | UQS |
| **Renouvellement** | Ajout de quantité à un stock, par cellule et par substance. | UQS/cycle |
| **Finitude** | `is_finite()` en GDScript 4.x : pas `NaN`, pas `±∞`. Une valeur très grande mais finie est **finie**. | — |
| **Ordre canonique** | Tri déterministe (`organism_id` croissant, puis `reaction_id` croissant) pour stabiliser l'arithmétique flottante. Confère **aucune** priorité de distribution. | — |
| **Quantité réelle comptable** | Quantité effectivement présente dans le dictionnaire de la cellule (état de référence). | UQS |
| **Quantité exploitable** | Quantité retenue par les algorithmes d'avancement/allocation après tolérances numériques. | UQS |

---

## 3. Modèle conceptuel

1. **Grille 3D régulière** (conception 02, Décision 2) : identifiant de cellule calculé à partir de `(x, y, z)`, `grid_origin`, `cell_size`, `grid_dims`. Convention : `grid_origin = world_min`.
2. **Stock cellulaire** : `substances : Dictionary[int, float]` (clé = `substance_id`, valeur = quantité en UQS ≥ 0, finie). Absence de clé = 0 UQS. Clé présente avec valeur 0 = stock nul.
3. **Registre des substances** : tout `substance_id` utilisé dans un stock ou une réaction doit exister dans `SubstanceRegistry`.
4. **Partage de stocks** : plusieurs organismes dans une même cellule accèdent au même dictionnaire `substances`. Deux organismes dans des cellules différentes ne partagent pas de stock (pas de diffusion, pas de gradient en M1).
5. **Pas fixe** : 30 Hz (Δt = 1/30 s). Toutes les opérations d'allocation et de renouvellement s'effectuent à chaque pas.
6. **RNG Option 2** : tout aléatoire déduit de `seed + organism_id + cycle_absolu + event_type + context`. Aucun état RNG persistant dans `SimulationState`.
7. **Matière vs énergie** : grandeurs distinctes. L'environnement ne connaît pas les besoins biologiques ; l'utilisabilité d'une substance dépend des réactions configurées.

> **Note sur le modèle de « zone d'influence »** : le sujet 2 de `M1_In_Progress.md` mentionne un modèle de « zone d'influence par rayon » pour les sources nutritives. Cette formulation a été supplantée par la décision arbitrée « grille 3D régulière confirmée » (conception 02, Décision 2), qui exclut explicitement le modèle de zone au profit du partage de stocks par cellule. La disponibilité et le renouvellement sont donc modélisés au niveau de la cellule, sans zone.

---

## 4. Structures de données proposées

| Structure | Description | Stockage |
|-----------|-------------|----------|
| `Cell` | `substances : Dictionary[int, float]` (substance_id → quantité UQS). | `Environment.cells` |
| `Substance` | `substance_id : int`, `name : String`, `unit : String = "UQS"`. | `SubstanceRegistry` |
| `MetabolicReaction` | `reaction_id`, `reactants : Array[[substance_id, coefficient]]`, `products : Array[[substance_id, coefficient]]`, `limite_debit : float`, etc. | `SimulationConfig` |
| `Environment` | `cells : Array[Cell]`, `world_min`, `world_max`, `grid_origin`, `cell_size`, `grid_dims`. | Conception 02 |
| `SimulationState` | `absolute_cycle`, `organisms`, `environment` (incluant `cells` avec leurs `substances`), `config`. | Persisté avec le scénario |

### 4.1. Opérations de base sur les stocks

| Opération | Signature proposée | Préconditions | Postconditions |
|-----------|-------------------|---------------|----------------|
| `get_stock` | `(cell_id, substance_id) -> float` | — | Retourne `substances.get(substance_id, 0.0)`. |
| `set_stock` | `(cell_id, substance_id, quantity) -> void` | `quantity` finie, `≥ 0`, `substance_id` connu. | `substances[substance_id] = quantity`. |
| `add_quantity` | `(cell_id, substance_id, delta) -> void` | `delta` fini, `delta ≥ -stock_actuel`. | Stock mis à jour, reste `≥ 0` et fini. |
| `renew_quantity` | `(cell_id, substance_id, delta) -> void` | `delta` fini, `≥ 0`. | Ajout après allocations du cycle, sujet au plafond si défini. |
| `validate_stock` | `(substance_id, quantity) -> bool` | — | `substance_id` connu, `quantity` finie et `≥ 0`. |

**Note sur `renew_quantity`** : la signature de la version précédente `renew_quantity(cell_id, delta)` était incomplète car elle n'identifiait pas la substance concernée. La signature corrigée `renew_quantity(cell_id, substance_id, delta)` est cohérente avec le modèle dictionnaire par substance (détaillée en §7.3).

---

## 5. Invariants

1. **Non-négativité** : `substances[substance_id] ≥ 0` à tout moment.
2. **Finitude** : `is_finite(substances[substance_id])` ; `NaN` et `±∞` rejetés. Une valeur très grande mais finie (ex. `1e308`, `1.5e308`) est **valide** : `is_finite()` distingue correctement finitude et infinité. Aucune limite arbitraire de type « 1e308 maximum » n'est imposée.
3. **Absence ≠ zéro** : absence de clé = 0 UQS ; clé présente avec valeur 0 = stock nul.
4. **Conservation comptable** : les consommations/productions effectives (ξ > 0) modifient le stock comptable ; la quantité exploitable est dérivée après tolérances. La quantité réelle comptable n'est jamais supprimée silencieusement.
5. **Aucune correction silencieuse** : une valeur invalide provoque un signal d'erreur ou un arrêt défini, jamais un `clamp` automatique.
6. **Politique de tolérance centralisée** : seuils définis une fois par domaine (UQS, UE, distance, direction), appliqués uniformément par le calcul d'avancement, l'allocateur et les bilans. Aucune tolérance inventée pour faire disparaître une ambiguïté.
7. **Validation à chaque cycle** : après mise à jour des stocks, vérification `quantité ≥ 0` et finie ; violation signalée explicitement.
8. **Bilan matière unique par cycle** : les consommations et productions sont calculées sur l'état initial et appliquées en une seule mise à jour par cellule.

---

## 6. Allocation concurrentielle des ressources (modèle détaillé)

### 6.1 Définitions

Pour une cellule donnée, à un cycle donné, sur l'**état initial des stocks** :

- Une **réaction** `r` d'un organisme `i` consomme, pour chaque réactif `s`, `coefficient_r,s` UQS par UR d'avancement.
- L'**avancement maximal demandé** (isolément) :  
  `ξ_max_i,r = min(limite_debit_i,r, min_s (quantité_exploitable_s / coefficient_r,s))` sur les réactifs `s` de `r`.
- La **demande de réactif** : `demande_i,r,s = ξ_max_i,r × coefficient_r,s` (UQS).
- La **demande totale** sur une substance `s` : `D_s = Σ demande_i,r,s` sur tous les organismes et toutes les réactions nécessitant `s`.
- La **quantité disponible** : `Q_s = quantité_exploitable de s` dans la cellule.

### 6.2 Règle d'allocation proportionnelle par substance

Pour chaque substance `s` indépendamment :

- Si `D_s == 0` (à tolérance flottante près) : aucune allocation pour `s` (`f_s = 0`, pas de division par zéro).
- Si `0 < D_s ≤ Q_s` : chaque demande est satisfaite en totalité (`f_s = 1`, `ξ_alloué_i,r,s = ξ_max_i,r`).
- Si `D_s > Q_s` : **allocation proportionnelle** `f_s = Q_s / D_s` ; `ξ_alloué_i,r,s = ξ_max_i,r × f_s`.

La fraction `f_s` est identique pour toutes les réactions consommant `s` dans la cellule : **aucune priorité** liée à l'organisme ou à la réaction.

### 6.3 Résolution des réactifs limitants (avancement effectif)

Une réaction `r` nécessite **tous** ses réactifs dans les proportions requises. Son avancement effectif est limité par le réactif le plus contraignant après allocation :

`ξ_effectif_i,r = min_s (ξ_alloué_i,r,s)` sur tous les réactifs `s` de `r`

Ainsi :
- `ξ_effectif_i,r ≤ ξ_max_i,r` ;
- pour chaque réactif `s` de `r`, la quantité consommée est `ξ_effectif_i,r × coefficient_r,s` ;
- aucune réaction ne consomme un réactif au-delà de ce que l'allocation proportionnelle lui a accordé ;
- une réaction dont un réactif est insuffisant progresse partiellement (ou ξ = 0 si un réactif est absent), sans consommation partielle incohérente avec les proportions.

### 6.4 Mise à jour des stocks

Pour chaque substance `s` dans une cellule :

`Q_final(s) = Q_initial(s) − C(s) + P(s)`

où `C(s)` = somme des consommations effectives (`ξ_effectif_i,r × coefficient_r,s` en réactif) et `P(s)` = somme des productions effectives (`ξ_effectif_i,r × coefficient_r,s` en produit). Les produits sont marqués indisponibles pour le cycle en cours (disponibles au cycle suivant, conception 01 §9.4). La mise à jour est unique en fin d'étape, après résolution complète de l'allocation.

### 6.5 Garanties de l'algorithme

| Garantie | Justification |
|----------|---------------|
| Pas de surconsommation | La consommation totale sur `s` est `≤ Q_s` par construction de `f_s = Q_s / D_s`. |
| Pas de stock négatif | `Q_final(s) ≥ 0` garanti par l'inégalité ci-dessus. |
| Respect stœchiométrique | `ξ_effectif_i,r = min_s(ξ_alloué_i,r,s)` garantit que tous les réactifs sont consommés dans les mêmes proportions `ξ × coefficient`. |
| Indépendance de l'ordre | Toutes les demandes sont calculées sur le même état initial ; `D_s` et `Q_s` sont des agrégats symétriques ; l'ordre canonique ne sert qu'à stabiliser les sommes flottantes, jamais à prioriser. |
| Déterminisme | Même graine, même état initial, même configuration → mêmes `ξ_max`, mêmes `D_s`, mêmes `f_s`, mêmes `ξ_effectif`. |
| Absence de priorité artificielle | La fraction `f_s` est identique pour toutes les demandes sur `s` ; l'ordre canonique (`organism_id`, `reaction_id`) ne fait que stabiliser l'arithmétique flottante. |

**Limite assumée (non-optimalité)** : cette allocation est conservatrice et ne garantit pas l'utilisation maximale possible des ressources disponibles au sein d'un même cycle. Les quantités non consommées restent dans le stock et sont disponibles au cycle suivant.

### 6.6 Exemple A — Réaction à deux réactifs

Réaction : consomme 2 UQS de A et 1 UQS de B par UR.  
Stock : A = 10, B = 2 UQS. `limite_debit` non contraignant.

- `ξ_max = min(10/2, 2/1) = min(5, 2) = 2` UR.
- Avancement réalisable : **ξ_effectif = 2 UR**.
- A consommé : `2 × 2 = 4` UQS. A restant : `10 − 4 = 6`.
- B consommé : `2 × 1 = 2` UQS. B restant : `2 − 2 = 0`.
- Vérification : stocks non négatifs ; proportions respectées (2:1).

### 6.7 Exemple B — Deux réactions concurrentes sur une même substance

Substance A : Q_A = 10 UQS.  
Réaction R1 (org 1) : ξ_max = 4 UR, coefficient A = 2 → demande A = 8 UQS.  
Réaction R2 (org 2) : ξ_max = 3 UR, coefficient A = 1 → demande A = 3 UQS.

- `D_A = 8 + 3 = 11 > 10 = Q_A`.
- `f_A = 10/11 ≈ 0,9091`.
- R1 : `ξ_alloué = 4 × 10/11 ≈ 3,6364` UR → A alloué ≈ 7,2727 UQS.
- R2 : `ξ_alloué = 3 × 10/11 ≈ 2,7273` UR → A alloué ≈ 2,7273 UQS.
- Total A alloué : ≈ 10 UQS = Q_A. Stock final ≥ 0.
- **Aucune priorité** : les deux réactions reçoivent la même fraction `f_A`.

### 6.8 Exemple C — Plusieurs réactifs limitants, plusieurs réactions concurrentes

Cellule : A = 10, B = 6, C = 4 UQS.  
R1 (org 1) : réactifs A (coeff 1), B (coeff 2) ; ξ_max = 4. Demandes : A = 4, B = 8.  
R2 (org 2) : réactifs B (coeff 1), C (coeff 3) ; ξ_max = 3. Demandes : B = 3, C = 9.

Allocation par substance :
- A : D_A = 4 ≤ 10 → f_A = 1. R1 ξ_alloué,A = 4 UR.
- B : D_B = 8 + 3 = 11 > 6 → f_B = 6/11 ≈ 0,5455. R1 ξ_alloué,B = 4 × 6/11 = 24/11 ≈ 2,1818 UR ; R2 ξ_alloué,B = 3 × 6/11 = 18/11 ≈ 1,6364 UR.
- C : D_C = 9 > 4 → f_C = 4/9 ≈ 0,4444. R2 ξ_alloué,C = 3 × 4/9 = 12/9 ≈ 1,3333 UR.

Avancement effectif :
- R1 : ξ_effectif = min(4, 2,1818) = 24/11 ≈ **2,1818 UR** (B limitant).
- R2 : ξ_effectif = min(1,6364, 1,3333) = 12/9 ≈ **1,3333 UR** (C limitant).

Consommations effectives :
- R1 : A = 24/11 × 1 ≈ 2,1818 UQS ; B = 24/11 × 2 = 48/11 ≈ 4,3636 UQS.
- R2 : B = 12/9 × 1 ≈ 1,3333 UQS ; C = 12/9 × 3 = 4 UQS.

Totaux par substance :
- A consommé : 2,1818 ≤ 10 ✔ (A final ≈ 7,8182).
- B consommé : 48/11 + 12/9 = (432 + 132)/99 = 564/99 ≈ 5,6970 ≤ 6 ✔ (B final ≈ 0,3030).
- C consommé : 4 ≤ 4 ✔ (C final = 0).

Résultat : tous les stocks ≥ 0, proportions stœchiométriques respectées pour chaque réaction, aucune priorité d'organisme, aucune surconsommation.

### 6.9 Exemple D — Indépendance de l'ordre

Reprendre l'exemple C en inversant l'ordre des organismes (R2 avant R1) et l'ordre des réactions.

- `D_s` sont des sommes symétriques : `D_A = 4`, `D_B = 11`, `D_C = 9`, indépendants de l'ordre.
- `f_s = Q_s / D_s` ne dépend pas de l'ordre.
- `ξ_alloué_i,r,s = ξ_max_i,r × f_s` ne dépend pas de l'ordre.
- `ξ_effectif_i,r = min_s(ξ_alloué_i,r,s)` ne dépend pas de l'ordre de parcours.

Résultat final **identique**, à la tolérance flottante près définie par la politique de tolérances (conception 01 §9.3). L'ordre canonique (`organism_id`, `reaction_id`) garantit uniquement la stabilité des sommes flottantes, jamais une priorité de distribution.

### 6.10 Choix de conception

**Méthode retenue** : allocation proportionnelle des demandes par substance, puis réduction de l'avancement réactionnel (`ξ_effectif = min_s`).

**Alternatives envisagées** :
- **Résolution simultanée exacte** (maximisation globale sous contraintes stœchiométriques) : garantit une utilisation maximale des ressources, mais introduit une complexité algorithmique significative (problème d'optimisation linéaire par cellule et par cycle) et des risques de non-déterminisme flottant. **Non retenue pour M1** car la non-optimalité est assumée (§6.5) et le modèle reste simple.
- **Allocation séquentielle par ordre canonique** (premier arrivé, premier servi) : simple, mais introduit une priorité effective liée à l'ordre des identifiants, contraire à l'exigence d'absence de priorité artificielle. **Rejetée**.
- **Réduction uniforme de l'avancement** (ξ_effectif identique pour toutes les réactions d'une cellule) : trop contraignante ; pénalise les réactions qui n'utilisent pas les substances limitantes. **Non retenue**.

**Justification du choix** : l'allocation proportionnelle par substance suivie de la réduction d'avancement est la solution la plus simple qui garantit simultanément : non-surconsommation, respect des proportions stœchiométriques, indépendance de l'ordre, déterminisme, absence de priorité artificielle.

---

## 7. Sources et renouvellement des substances

### 7.1 Trois concepts distincts

| Concept | Définition | Nature |
|---------|------------|--------|
| **Stock initial** | Quantité présente dans une cellule au début de la simulation (`initial_stocks`). | Condition initiale, configurée une fois. |
| **Réservoir externe** | Mécanisme susceptible d'alimenter l'environnement (limité ou illimité selon configuration). Sa nature doit être explicitement définie ; **aucune substance n'apparaît spontanément**. | Abstraction de scénario, à justifier. |
| **Flux de renouvellement** | Apport de matière à un stock environnemental au cours du temps, défini par cellule, substance, quantité, unité, fréquence, limites. | Opération récurrente par cycle. |

### 7.2 Stock initial

- Fourni dans le fichier de scénario : `initial_stocks : Dictionary[cell_id, Dictionary[substance_id, quantity]]`.
- Valeur par défaut : 0 UQS pour toute substance dans toute cellule si non spécifiée.
- Validation : `substance_id` connu ; `quantity` finie et `≥ 0`.
- Le stock initial n'est **pas** un mécanisme de production ; il ne se renouvelle pas automatiquement.

### 7.3 Flux de renouvellement (interface corrigée)

Signature cohérente (à l'échelle cellule + substance) :

`renew_quantity(cell_id : int, substance_id : int, delta : float) -> void`

- `cell_id` : indice de la cellule cible.
- `substance_id` : substance concernée (doit être connue du registre).
- `delta` : quantité ajoutée en UQS, finie, `≥ 0`. Valeur 0 = pas de renouvellement.
- Appliqué **après** les allocations de réaction du même cycle (la consommation ne peut pas être annulée par le renouvellement du même cycle).
- Unité : UQS / cycle (pas de facteur de temps continu en M1).
- Plafond optionnel : `max_stock` par substance/cellule ; si atteint, l'ajout est ignoré (ou warning, à préciser).

**Pourquoi pas `renew_quantity(cell_id, delta)`** : l'ancienne signature ne précisait pas la substance concernée, ce qui rendait l'opération ambiguë et incohérente avec le modèle dictionnaire par substance.

### 7.4 Renouvellement par organisme (non retenu par défaut)

Un renouvellement directement lié à un organisme n'est pas introduit sans mécanisme explicite. Si une évolution future prévoit un taux par organisme, elle devra être justifiée scientifiquement et architecturalement. L'abstraction M1 retenue est le taux par cellule.

### 7.5 Limites de l'abstraction M1

- Aucun apport spontané de substance n'est supposé.
- Aucun phénomène naturel (photosynthèse, ruissellement, etc.) n'est présenté comme mécanisme physique sans modélisation correspondante.
- Le renouvellement constant est une **abstraction de scénario**, identifiée comme telle, pas un phénomène naturel.
- Distinction des niveaux scientifiques : **phénomène établi** (réaction documentée, équilibrée), **simplification du modèle** (UQS, absence de diffusion), **paramètre de scénario** (taux de renouvellement, stocks initiaux), **hypothèse spéculative** (aucune en M1).

---

## 8. Initialisation et configuration

1. **Données statiques** :
   - `initial_stocks` : dictionnaire `cell_id → Dictionary[substance_id, quantity]` fourni dans le fichier de scénario.
   - `renewal_rates` : dictionnaire `cell_id → float` (ou `organism_id → float`) optionnel, correspondant à `renew_quantity(cell_id, substance_id, delta)` avec `delta = renewal_rate × cycle_duration`.

2. **Validation** :
   - Tous les `substance_id` présents dans `initial_stocks` et `renewal_rates` doivent exister dans `SubstanceRegistry`.
   - `renewal_rates` doivent être `is_finite` et `≥ 0`.
   - `initial_stocks` doivent être `is_finite` et `≥ 0`.
   - Références à `substance_id` inconnu → abort du scénario.
   - Valeur négative, `NaN`, `Inf` dans `initial_stocks` ou `renewal_rates` → abort avec message explicite.

3. **Valeurs par défaut** :
   - Si aucune configuration n'est fournie, les stocks sont initialisés à 0 UQS pour toutes les substances dans toutes les cellules.
   - Les taux de renouvellement sont par défaut 0.

4. **Distinction données statiques vs état dynamique** :
   - **Statiques** : configuration du scénario (graine, paramètres de grille, réactions, initiales).
   - **Dynamiques** : `substances` de chaque cellule évoluent à chaque cycle en fonction des allocations et renouvellements.

---

## 9. Persistance et déterminisme

- **Sauvegarde** : à chaque cycle, l'état complet (`cells` avec `substances` de chaque cellule, paramètres de scénario) est sérialisé en JSON (ou format binaire) et peut être chargé pour reproduire exactement la même évolution.
- **Déterminisme** :
  - Tous les calculs de stock (allocation, renouvellement) sont **déterministes**.
  - Tout besoin de randomité est déduit de façon déterministe de `seed + organism_id + cycle_absolu + event_type + context` (stratégie RNG Option 2).
  - Aucun état RNG persistant n'est stocké dans `SimulationState`.
- **Informations à sauvegarder** :
  - `cell_substances` de chaque cellule (dictionnaire `substance_id → quantity`).
  - Configuration du scénario (graine, paramètres de grille, réactions, organismes initiaux).

---

## 10. Interfaces avec les autres conceptions

| Conception | Interaction | Notes |
|------------|-------------|-------|
| **01 – Organisme unicellulaire V2.5.2** | L'organisme lit les `substances` de la cellule de sa position, consomme via ses réactions, et ne possède pas de stocks propres. Les règles d'allocation concurrentielle (§6.4) et de simultanéité (§11.1 de la conception 01) s'appliquent. | Aucun changement requis. |
| **02 – Modèle de données et persistance** | Les `substances` cellulaires sont sérialisés avec le même format que le reste de la simulation (JSON, version 1). La structure `Cell` (`var substances: Dictionary[int, float] = {}`) et les invariants de validation sont déjà définis. | Compatible. |
| **03 – Interfaces des composants** | `EnvironmentGrid.cell_for_position()` → indice de cellule ; `set_cell_stock()` → mise à jour `Cell.substances` ; `ResourceAllocator.resolve_concurrent()` → allocation proportionnelle. Aucune interface modifiée ; la disponibilité et le renouvellement s'inscrivent dans les responsabilités existantes de `EnvironmentGrid`. | La signature `renew_quantity(cell_id, substance_id, delta)` doit être vérifiée dans `EnvironmentGrid`. |
| **04 – Stratégie TDD** | Les tests unitaires couvrent les invariants, les limites et les scénarios de consommation (voir §11). | La conception doit être testable avant implémentation. |

---

## 11. Cas de tests proposés (exigences d'automatisation)

| Cas | Description |
|-----|-------------|
| **Stock initial nul** | Toutes les cellules commencent avec 0 UQS pour chaque substance. |
| **Stock initial non nul** | Stocks initialisés avec des quantités variées (ex. 10 UQS de glucose, 0 UQS d'oxygène). |
| **Substance inconnue** | Réaction fait référence à un `substance_id` non présent dans le registre → validation échoue. |
| **Quantité négative** | Demande ou renouvellement avec valeur négative → rejet (échec de validation). |
| **NaN / Inf** | Valeurs `NaN` ou `Inf` dans les quantités → rejet (validation). |
| **Stock insuffisant** | Demande supérieure au stock disponible → allocation partielle ou échec, stock reste ≥ 0. |
| **Plusieurs organismes partageant une cellule** | Deux organismes dans la même cellule demandent la même substance ; allocation proportionnelle, stock final non négatif. |
| **Demandes concurrentes** | Deux réactions différentes demandent la même substance dans le même cycle ; allocation proportionnelle, ordre canonique garanti. |
| **Allocation indépendante de l'ordre initial** | Le même jeu de demandes donne toujours le même résultat, même si plusieurs réactions demandent la même substance simultanément (ordre canonique). |
| **Renouvellement nul** | Taux de renouvellement = 0 → stock inchangé entre cycles (sauf consommation). |
| **Renouvellement positif** | Taux > 0 → stock augmente chaque cycle après les allocations, test de stabilité. |
| **Sauvegarde / restauration** | Sauvegarde du state, puis restauration → les stocks et l'évolution sont exactement reproduits (vérifié par test de ré-exécution). |
| **Reproductibilité** | Exécution du même scénario avec la même graine RNG → les stocks évoluent de façon identique à chaque exécution. |
| **Limites de précision flottante** | Vérification que les stocks restent **finis** (`is_finite()`), y compris pour de très grandes valeurs finies (ex. `1e300`, `1e308`), et que `NaN` / `±∞` sont rejetés. |

*Les tests scientifiques doivent s'appuyer sur des phénomènes et données terrestres documentés lorsque cela est nécessaire. Distinguer clairement les tests purement structurels des tests de validation scientifique.*

---

## 12. Décisions proposées (à valider)

| Décision | Proposition | Justification |
|----------|-------------|---------------|
| **Modèle de stock** | Dictionnaire `substances` (substance_id → quantity) par cellule. | Recherche O(1), simple, supporte quantités nulles et absence de substance. |
| **Allocation déterministe** | Tri canonique des réactions (par `reaction_id`) avant allocation. | Garantit reproductibilité et évite les dépendances d'ordre d'exécution. |
| **Renouvellement configurable** | Paramètre `renew_rate` par cellule (optionnel, valeur = 0 par défaut). | Fournit flexibilité sans complexité supplémentaire. |
| **Plafond de stock (optionnel)** | Champ `max_stock` par substance/​cellule, optionnel, désactivé par défaut. | Permet de modéliser des limites physiques sans imposer de contrainte stricte. |
| **Persistabilité** | Sauvegarde complète du `substances` et de la configuration du scénario. | Respecte le modèle de persistance déjà défini (JSON, version 1). |
| **Tests obligatoires** | Voir § 11 : couvrir tous les cas listés, y compris limites de précision flottante. | Garantit que le modèle respecte les contraintes de finitude et de non-négativité. |

---

## 13. Questions encore ouvertes

| Question | Commentaire |
|----------|-----------|
| **Gestion des priorités** : dois‑on introduire un critère de priorité (ex. organisme A > organisme B) ? | À définir lors de la revue ; actuellement, l'ordre canonique est retenu et aucune priorité biologique n'est introduite. |
| **Limites de stock** : faut-il imposer un plafond maximal par substance/​cellule ? | Optionnel ; à définir en fonction des besoins de gameplay ou de contraintes physiques. |
| **Renouvellement par organism** : chaque organism possède‑t‑il son propre taux de renouvellement ? | Option à étudier ; currently the model provides a rate per cell. |
| **Interaction avec le système de zones** : la grille 3D est déjà validée, la zone concurrente n'est pas envisagée. | Aucun impact prévu ; la grille reste la seule structure de gestion des stocks. |