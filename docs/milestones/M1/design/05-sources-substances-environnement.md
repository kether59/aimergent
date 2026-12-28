# AIMERGENT — Conception M1 05 : Sources de substances et disponibilité environnementale

## 1. Objectif et périmètre

Ce document définit le modèle de **stocks de substances** dans l'environnement et les **règles d'approvisionnement / consommation** qui seront utilisées par les réactions métaboliques et les processus de simulation.

*Périmètre restreint* (aucune modification des documents 01‑04, aucun code) :
- Représentation des stocks cellulaires dans la grille 3D régulière.
- Distribution spatiale des substances et organismes.
- Règles de consommation proportionnelle et allocation concurrentielle.
- Mécanisme minimal d'approvisionnement et renouvellement.
- Initialisation, validation et persistance des stocks.
- Couverture des cas de test requis.

*Aucune substance n'est considérée universellement nutritive ou consommable par tous les organismes : l'utilisabilité dépend des réactions configurées pour chaque organisme.*

---

## 2. Terminologie

| Terme | Définition |
|-------|------------|
| **Substance** | Entité chimique identifiée par un `substance_id` (int) présent dans le registre global (`SubstanceRegistry`). |
| **Stock** | Quantité d'une substance stockée dans une cellule. Représentée par un `float` mesuré en **UQS** (unité de quantité abstraite). |
| **Cellule** | Unité de la grille 3D régulière. Possède un dictionnaire `substances: Dictionary[int, float]` (clé = `substance_id`, valeur = quantité en UQS). |
| **Organisme** | Entité vivante possédant une position (identifiant de cellule) et des réactions métaboliques. Il ne possède pas de stocks propres ; il consomme les stocks de la cellule où il se trouve. |
| **Réaction** | Structure `MetabolicReaction` contenant `reactants: Array[Array]` (`[substance_id, coefficient]`) et `products: Array[Array]`. |
| **Allocation** | Opération qui déduit la quantité requise d'une substance d'un stock cellulaire. |
| **Renouvellement** | Ajout de quantité à un stock, éventuellement configuré par cycle ou par organisme. |
| **Finitude** | Valeurs numériques finies (`is_finite()` en GDScript 4.x) — pas `NaN`, pas `±∞`. |
| **Ordre canonique** | Tri déterministe par identifiants croissants (`organism_id`, `reaction_id`) qui stabilise les calculs flottants sans conférer de priorité biologique. |
| **Quantité exploitable** | Quantité retenue par les algorithmes d'avancement et d'allocation après application des tolérances numériques du domaine (§9.3). Distincte de la quantité réelle comptable. |

---

## 3. Modèle conceptuel

1. **Grille 3D régulière** (Décision arbitrée §2 de la conception M1) : chaque cellule possède un identifiant unique calculé à partir de sa position `(x, y, z)` et des paramètres `grid_origin`, `cell_size`, `grid_dims`.  
2. **Stock cellulaire** : chaque cellule possède un **dictionnaire** `substances : Dictionary[int, float]`.
   - La clé est le `substance_id` (int).  
   - La valeur est la quantité (float ≥ 0), mesurée en UQS.  
   - L'absence d'une clé signifie **absence de substance** (équivalent à 0).  
   - La présence d'une clé avec valeur `0` signifie **stock nul** (substance présente mais aucune quantité).  

3. **Registre des substances** (`SubstanceRegistry`) : garantit que tout `substance_id` utilisé dans un stock ou une réaction existe et est valide.  

4. **Invariants des stocks** :
   - `quantity ≥ 0` (pas de valeur négative).  
   - `is_finite(quantity)` (pas `NaN`, pas `±∞`).  
   - La somme des quantités de toutes les substances dans une cellule est **finite**.  

5. **Limites numériques** :
   - Valeurs maximales raisonnables : `1e308` (approx. `float.max`) ; les valeurs supérieures sont rejetées comme "infini" par `is_finite`.  
   - Les tests doivent vérifier que les stocks restent dans les limites de précision flottante.  

6. **Partage de stocks** :
   - Plusieurs organismes dans la même cellule accèdent au **même** `substances`.  
   - L'allocation est **déterministe** : la somme des demandes d'un cycle ne doit jamais dépasser la quantité disponible ; si la demande totale dépasse le stock, les allocations sont **proportionnelles** aux coefficients stœchiométriques et le stock final ne devient jamais négatif.  

7. **Allocation déterministe** :
   - Toutes les réactions d'un même organisme sont traitées **dans l'ordre canonique** (tri par `reaction_id`).  
   - Les réactions de différents organismes sont traitées **simultanément** ; l'allocation se fait **en une passe** sur le stock de la cellule (les quantités demandées sont sommées avant toute soustraction).  
   - Cela garantit qu'un organisme ne consomme pas deux fois le même stock lors d'un cycle.  

8. **Pas fixe** : La simulation fonctionne à pas fixe de **30 Hz** (Δt = 1/30 s). Toutes les opérations d'allocation et de renouvellement s'effectuent à chaque pas de simulation.  

9. **RNG Option 2** : Tout aléatoire (ex. taux de renouvellement) est déduit de façon déterministe à partir de `seed + organism_id + cycle_absolu + type_événement + contexte`. Aucun état RNG persistant n'est stocké dans `SimulationState`.  

10. **Matière vs Énergie** : La matière (quantités UQS) et l'énergie (UE) restent deux grandeurs distinctes. L'environnement ne connaît pas les besoins biologiques propres à chaque organisme ; l'utilisabilité d'une substance dépend des réactions configurées.

> **Note sur la contradiction** : La conception M1 (subject 2 dans `M1_In_Progress.md`) mentionne un modèle de « zone d'influence par rayon » pour les sources nutritives. Cette formulation a été **supplantée** par la décision arbitrée « grille 3D régulière confirmée » (§2 de la conception 02) : le partage de stocks entre organismes de la même cellule est autorisé et la disponibilité est déterminée par la cellule. La disponibilité et le renouvellement sont donc modélisés **au niveau de la cellule** (taux de renouvellement par cellule), sans zone.

---

## 4. Structures de données proposées

| Structure | Description | Stockage |
|-----------|-------------|----------|
| `Cell` | Contient `substances: Dictionary[int, float]` (substance_id → quantité). | Dans l'array `Environment.cells`. |
| `Substance` | `substance_id: int`, `name: String`, `unit: String = "UQS"` (déjà définie). | Registre global (`SubstanceRegistry`). |
| `Environment` | Contient `cells: Array[Cell]`, `world_min`, `world_max`, `grid_origin`, `cell_size`, `grid_dims`. | Déjà définie (conception 02). |
| `SimulationState` | Contient `cells: Array[Cell]` (snapshot des stocks), `absolute_cycle`. | Persisté avec la configuration du scénario. |

### 4.1. Opérations de base

| Opération | Description | Préconditions / Postconditions |
|-----------|-------------|--------------------------------|
| `add_quantity(cell_id, substance_id, delta)` | Ajoute `delta` (positif ou négatif) à `substances[substance_id]`. | `delta` doit être `is_finite` et `delta ≥ -quantity` (pas de stock négatif). |
| `allocate(cell_id, substance_id, amount)` | Retourne `true`/`false` et soustrait `amount` du stock si suffisante, sinon échoue (stock reste inchangé). | `amount ≥ 0`, `amount ≤ quantity` avant l'opération. |
| `renew_quantity(cell_id, delta)` | Ajoute `delta` (peut être 0) à `substances[substance_id]` après les réactions du cycle. | `delta` doit être `is_finite` ; peut être 0 (pas de renouvellement). |
| `validate_stock(substance_id, quantity)` | Vérifie que `quantity` est finie, non‑négative, et que `substance_id` existe. | Utilisée avant toute allocation. |

---

## 5. Invariants

1. **Non‑négativité** : `substances[substance_id] ≥ 0` à tout moment.  
2. **Finitude** : `is_finite(substances[substance_id])` ; `NaN` et `±∞` sont rejetés.  
3. **Absence ≠ zéro** : l'absence de clé `substance_id` dans le dictionnaire équivaut à 0, tandis que la clé présente avec valeur `0` signifie stock nul.  
4. **Conservation comptable** : la quantité réelle comptable est conservée dans `substances` ; la quantité exploitable est dérivée après application des tolérances (§9.3).  
5. **Aucune correction silencieuse** : une valeur invalide provoque un signal d'erreur ou un arrêt défini, jamais un `clamp` automatique.  
6. **Politique de tolérance centralisée** : chaque domaine (UQS, UE, distance, direction) possède ses seuils documentés et appliqués uniformément.  
7. **Validation à chaque cycle** : après mise à jour des stocks, le moteur vérifie `quantité ≥ 0` et `finie` ; violation → signalement explicite.  
8. **Bilan unique** : le `clamp` des réserves s'applique une seule fois par cycle, après calcul net `réserves + E_récupérée − E_dépensée`.  

---

## 6. Règles de consommation et d'allocation

1. **Demande** : chaque réaction génère une liste de demandes (`[substance_id, coefficient]`).  
2. **Regroupement** : toutes les demandes d'un même `substance_id` dans une cellule sont agrégées (somme des coefficients pondérés par ξ).  
3. **Allocation** :
   - La quantité disponible dans le stock (`substances[substance_id]`) est vérifiée.  
   - Si `quantité_disponible ≥ demande_total` → allocation totale, stock diminué du montant total.  
   - Si `quantité_disponible < demande_total` → **allocation proportionnelle** :
     - Le stock est réduit jusqu'à 0.  
     - Le reste de la demande reste non satisfait (les réactions concernées peuvent être marquées comme "insufficient resources").  
   - Le stock ne devient jamais négatif ; toute tentative d'allocation qui la ferait serait rejetée.  
4. **Conflits de concurrence** :
   - Toutes les réactions d'un même organisme sont traitées **dans l'ordre canonique** (tri par `reaction_id`).  
   - Les réactions de différents organismes sont traitées **simultanément** ; l'allocation se fait **en une passe** sur le stock de la cellule (les quantités demandées sont sommées avant toute soustraction).  
   - Cela garantit qu'un organisme ne consomme pas deux fois le même stock lors d'un cycle.  
5. **Aucune priorité biologique** : aucune règle ne favorise un organisme ou une espèce en particulier ; la priorité est purement déterministe (ordre canonique).  

---

## 7. Approvisionnement et renouvellement

| Aspect | Description |
|--------|-------------|
| **Stocks statiques** | Initialisés au démarrage du scénario à partir de la configuration. Aucun renouvellement automatique. |
| **Taux de renouvellement** | Paramètre optionnel par cellule (ou par organisme) : `renew_rate : float` (UQS / cycle). Appliqué **après** les allocations de la réaction du même cycle. |
| **Renouvellement nul** | Taux = 0 → aucun apport supplémentaire. |
| **Renouvellement positif** | Taux > 0 → ajout de la quantité chaque cycle, après les allocations. |
| **Plafond de stock** | Optionnel : chaque substance peut avoir un `max_stock` par cellule (float). Si le stock atteint ce plafond, les ajouts supplémentaires sont ignorés (ou peuvent générer un warning). |
| **Unité temporelle** | Le renouvellement s'applique **par cycle** (30 Hz). Aucun facteur de temps continu n'est introduit. |
| **Différence stock initial vs renouvelé** : le stock initial est configuré une fois ; le renouvellement est appliqué à chaque itération, ce qui permet de modéliser des sources qui se remplissent progressivement ou qui restent constantes. |
| **Non‑renouvellement universel** : aucune présomption que toutes les substances sont renouvelées de la même façon ; chaque substance peut avoir son propre taux ou aucun. |

---

## 8. Initialisation et configuration

1. **Données statiques** :
   - `initial_stocks` : dictionnaire `cell_id → Dictionary[substance_id, quantity]` fourni dans le fichier de scénario.  
   - `renewal_rates` : dictionnaire `cell_id → float` (ou `organism_id → float`) optionnel.  

2. **Validation** :
   - Tous les `substance_id` présents dans les stocks initiaux ou les taux de renouvellement doivent exister dans le registre.  
   - Les `renewal_rates` doivent être `is_finite` et `≥ 0`.  
   - Les `initial_stocks` doivent être `is_finite` et `≥ 0`.  

3. **Valeurs par défaut** :
   - Si aucune configuration n'est fournie, les stocks sont initialisés à 0 pour toutes les substances dans toutes les cellules.  
   - Les taux de renouvellement sont par défaut = 0.  

4. **Erreurs bloquantes** :
   - Référence à un `substance_id` inconnu → abort du scénario.  
   - Valeur de stock ou de taux hors limites (`NaN`, `Inf`, négatif) → abort avec message explicite.  

5. **Distinction données statiques vs état dynamique** :
   - **Statiques** : fournies une fois au démarrage (configuration de scénario).  
   - **Dynamiques** : `substances` de chaque cellule évoluent à chaque cycle en fonction des allocations et renouvellements.  

---

## 9. Persistance et déterminisme

- **Sauvegarde** : à chaque cycle, l'état complet (`substances` de chaque cellule, paramètres de scénario) est sérialisé en JSON (ou format binaire) et peut être chargé pour reproduire exactement la même évolution.  
- **Déterminisme** :
  - Tous les calculs de stock (allocation, renouvellement) sont **déterministes**.  
  - Tout besoin de randomité (ex. taux de renouvellement) est généré à partir du **seed** + `organism_id` + `cycle` + `event_type` + `context`, conformément à la stratégie RNG Option 2 déjà documentée.  
  - Aucun état RNG persistant n'est stocké dans `SimulationState`.  

- **Informations à sauvegarder** :
  - `cell_substances` de chaque cellule (dictionnaire `substance_id → quantity`).  
  - Configuration du scénario (graine, paramètres de grille, réactions, organismes initiaux).  

---

## 10. Interfaces avec les autres conceptions

| Conception | Interaction |
|------------|-------------|
| **01 – Organisme unicellulaire V2.5.2** | L'organisme lit les `substances` de la cellule où il se trouve, consomme via ses réactions, et ne possède pas de stocks propres. Les règles d'allocation concurrentielle (§6.4) et de simultanéité (§11.1 de la conception 01) s'appliquent. |
| **02 – Modèle de données et persistance** | Les `substances` cellulaires sont sérialisés avec le même format que le reste de la simulation (JSON, version 1). La structure `Cell` (`var substances: Dictionary[int, float] = {}`) et les invariants de validation sont déjà définis. |
| **03 – Interfaces des composants** | `EnvironmentGrid.cell_for_position()` → indice de cellule ; `set_cell_stock()` → mise à jour `Cell.substances` ; `ResourceAllocator.resolve_concurrent()` → allocation proportionnelle. Aucune interface modifiée ; la disponibilité et le renouvellement s'inscrivent dans les responsabilités existantes de `EnvironmentGrid`. |
| **04 – Stratégie TDD** | Les tests unitaires couvrent les invariants, les limites et les scénarios de consommation (voir § 11). |

*Aucune interface n'a été modifiée ; toutes les interfaces existantes (conceptions 01‑04) restent valides.*

---

## 11. Cas de tests proposés

| Cas | Description |
|-----|-------------|
| **Stock initial nul** | Toutes les cellules commencent avec 0 UQS pour chaque substance. |
| **Stock initial non nul** | Stocks initialisés avec des quantités variées (ex. 10 UQS de glucose, 0 UQS d’oxygène). |
| **Substance inconnue** | Réaction fait référence à un `substance_id` non présent dans le registre → validation échoue. |
| **Quantité négative** | Demande ou renouvellement avec valeur négative → rejet (échec de validation). |
| **NaN / Inf** | Valeurs `NaN` ou `Inf` dans les quantités → rejet (validation). |
| **Stock insuffisant** | Demande supérieure au stock disponible → allocation partielle ou échec, stock reste ≥ 0. |
| **Plusieurs organismes partageant une cellule** | Deux organismes dans la même cellule demandent la même substance ; allocation proportionnelle, stock final non négatif. |
| **Demandes concurrentes** | Deux réactions différentes demandent la même substance dans le même cycle ; allocation proportionnelle, ordre canonique garanti. |
| **Allocation indépendante de l'ordre initial** | Le même jeu de demandes donne toujours le même résultat, même si plusieurs réactions demandent la même substance simultanément (ordre canonique). |
| **Renouvellement nul** | Taux de renouvellement = 0 → stock inchangé entre cycles (sauf consommation). |
| **Renouvellement positif** | Taux > 0 → stock augmente chaque cycle après les allocations, test de stabilité. |
| **Sauvegarde / restauration** | Sauvegarde du state, puis restauration → les stocks et l’évolution sont exactement reproduits (vérifié par test de ré‑exécution). |
| **Reproductibilité** | Exécution du même scénario avec la même graine RNG → les stocks évoluent de façon identique à chaque exécution. |
| **Limites de précision flottante** | Vérification que les stocks restent dans les limites `is_finite` et ne dépassent pas `1e308` approx. |

*Les tests scientifiques doivent s'appuyer sur des phénomènes et données terrestres documentés lorsque cela est nécessaire. Distinguer clairement les tests purement structurels des tests de validation scientifique.*

---

## 12. Décisions proposées

| Décision | Proposition | Justification |
|----------|-----------|---------------|
| **Modèle de stock** | Dictionnaire `substances` (substance_id → quantity) par cellule. | Recherche O(1), simple, supporte quantités nulles et absence de substance. |
| **Allocation déterministe** | Tri canonique des réactions (par `reaction_id`) avant allocation. | Garantit reproducibilité et évite les dépendances d'ordre d'exécution. |
| **Renouvellement configurable** | Paramètre `renew_rate` par cellule (optionnel, valeur = 0 par défaut). | Fournit flexibilité sans complexité supplémentaire. |
| **Plafond de stock (optionnel)** | Champ `max_stock` par substance/​cellule, optionnel, désactivé par défaut. | Permet de modéliser des limites physiques sans imposer de contrainte stricte. |
| **Persistabilité** | Sauvegarde complète du `substances` et de la configuration du scénario. | Respecte le modèle de persistance déjà défini (JSON, version 1). |
| **Tests obligatoires** | Voir § 11 : couvrir tous les cas listés, y compris limites de précision flottante. | Garantit que le modèle respecte les contraintes de finitude et de non‑négativité. |

---

## 13. Questions encore ouvertes

| Question | Commentaire |
|----------|-----------|
| **Gestion des priorités** : dois‑on introduire un critère de priorité (ex. organisme A > organisme B) ? | À définir lors de la revue ; actuellement, l'ordre canonique est retenu et aucune priorité biologique n'est introduite. |
| **Limites de stock** : faut‑il imposer un plafond maximal par substance/​cellule ? | Optionnel ; à définir en fonction des besoins de gameplay ou de contraintes physiques. |
| **Renouvellement par organisme** : chaque organisme possède‑t‑il son propre taux de renouvellement ? | Option à étudier ; actuellement le modèle propose un taux par cellule. |
| **Interaction avec le système de zones** : la grille 3D est déjà validée, la zone concurrente n'est pas envisagée. | Aucun impact prévu ; la grille reste la seule structure de gestion des stocks. |

---

## 14. Critères d'acceptation

1. Le modèle de stock utilise un dictionnaire par cellule et respecte les invariants (non‑négatif, finie).  
2. Les allocations ne rendent jamais le stock négatif, même en cas de demandes concurrentes.  
3. Le renouvellement s'applique après les allocations et respecte le taux configuré (ou 0 par défaut).  
4. Tous les cas de test listés en § 11 sont automatisés et passent sous Godot 4.8.  
5. Le document respecte les contraintes de ne pas modifier les documents 01‑04 et de ne pas introduire de dépendances externes.