# AIMERGENT — Conception M1 05 : Sources de substances et disponibilité environnementale

**Status** : VALIDÉ PAR L'UTILISATEUR (V2.6.0) — harmonisation documentaire M1 du 2026-12-28 : seules les références, statuts et contrats administratifs sont mis à jour ; les règles scientifiques et mathématiques sont inchangées  
**Date** : 2026-12-28  
**Version** : V2.6.0 (allocation stœchiométrique clarifiée, sources/renouvellement cohérents, interfaces et décisions ouvertes explicitées)  
**Références** : conceptions M1 01 à 04, `docs/milestones/M1/M1_In_Progress.md`

Ce document est une **conception**, pas une implémentation. Les décisions de ce document sont validées avec la V2.6.0 (§12). Aucune implémentation n'existe à ce jour.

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
| **Substance** | Entité identifiée par un `substance_id` déclaré dans `SubstanceRegistry`. | — |
| **Stock comptable** | Quantité réellement enregistrée dans `Cell.substances`. | UQS |
| **Quantité exploitable** | Quantité retenue pour les calculs après application de la politique de tolérances de la conception 01, §9.3. Elle ne remplace jamais le stock comptable. | UQS |
| **Cellule** | Unité de la grille 3D régulière ; contient `substances : Dictionary[int, float]`. | — |
| **Organisme** | Entité vivante localisée dans une cellule au début du cycle ; ne possède pas de stock de substances propre. | — |
| **Réaction** | `MetabolicReaction` configurée avec au moins un réactif et un produit (conception 01, §5.1.1). | — |
| **Coefficient stœchiométrique** | Quantité de substance consommée ou produite par unité d'avancement de réaction. | UQS/UR |
| **Avancement (ξ)** | Nombre d'unités de réaction réalisées. | UR |
| **Avancement maximal demandé (ξ_max)** | Avancement maximal d'une réaction considérée isolément sur l'état initial exploitable de sa cellule, limité par `limite_debit`. | UR/cycle |
| **Demande de substance** | Quantité de réactif requise par une réaction pour atteindre `ξ_max`. | UQS/cycle |
| **Avancement alloué par substance (ξ_alloué,s)** | Avancement théorique associé à la fraction de demande retenue pour une substance donnée. Ce n'est pas encore l'avancement exécuté. | UR/cycle |
| **Avancement effectif (ξ_effectif)** | Avancement unique réellement exécuté par une réaction, égal au minimum de ses avancements alloués pour tous ses réactifs. | UR/cycle |
| **Renouvellement** | Flux externe configuré qui ajoute une quantité à un stock de cellule et de substance. | UQS/cycle |
| **Finitude** | Valeur numérique vérifiée par `is_finite(value)` : ni NaN ni ±Inf. Une valeur très grande mais finie reste valide. | — |
| **Ordre canonique** | Tri par `cell_id`, puis `organism_id`, puis `reaction_id` pour stabiliser les agrégations et les résultats numériques. Il ne confère aucune priorité. | — |

Les coefficients stœchiométriques et les quantités de substance sont des grandeurs de matière ; les UR et les UE ne sont pas interchangeables. Les unités UQS restent des unités abstraites de quantité, pas des concentrations physiques (conception 01, §4.2).

## 3. Modèle conceptuel

1. **Grille 3D régulière** (conception 02, Décision 2) : identifiant de cellule `cell_id = x + grid_dims.x · (y + grid_dims.y · z)` (décision humaine D, 02 §5.5), calculé à partir de l'indice `(x, y, z)`. Convention : `grid_origin = world_min`.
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
| `Cell` | `substances : Dictionary[int, float]` (substance_id → quantité comptable en UQS). | `Environment.cells` |
| `Substance` | `id : int` (désigné `substance_id` dans les dictionnaires et les demandes), `name : String`, `formula : String`, `unit : String = "UQS"`. | Registre `SimulationConfig.substances` (02 §3.6) |
| `MetabolicReaction` | `reaction_id`, `reactants`, `products`, `limite_debit` et paramètres énergétiques. | `SimulationConfig` |
| `Environment` | Grille, bornes et cellules. | État de simulation |
| `SimulationConfig` | Configuration du scénario, dont les taux de renouvellement (§8.2) ; contient le registre `substances` (02 §3.6). | Configuration statique |
| `SimulationState` | `absolute_cycle`, organismes, environnement et configuration nécessaires à la restauration. | Sauvegarde JSON autonome (décision humaine A, 02 §8) |

### 4.1 Accès aux stocks — contrats unifiés

Les opérations d'accès et d'écriture des stocks sont celles de `EnvironmentGrid` définies dans 03 §6 : `read_stock`, `commit_reactions`, `apply_renewal` et `verify_invariants`, toutes retournant un `OpResult`. Les signatures conceptuelles antérieures (`get_stock`, `set_stock`, `add_quantity`, `renew_quantity`, `validate_stock`) sont retirées. Leurs préconditions restent valables : substance déclarée, quantité finie et ≥ 0, absence de clé = 0 UQS ; leur contrôle est porté par 03 et 02 §8.2.

## 5. Invariants

1. **Non-négativité** : `substances[substance_id] ≥ 0` à tout moment.
2. **Finitude** : `is_finite(substances[substance_id])` ; `NaN` et `±∞` rejetés. Une valeur très grande mais finie (ex. `1e308`, `1.5e308`) est **valide** : `is_finite()` distingue correctement finitude et infinité. Aucune limite arbitraire de type « 1e308 maximum » n'est imposée.
3. **Absence ≠ zéro** : absence de clé = 0 UQS ; clé présente avec valeur 0 = stock nul.
4. **Conservation comptable** : les consommations/productions effectives (ξ > 0) modifient le stock comptable ; la quantité exploitable est dérivée après tolérances et ne dépasse jamais le stock comptable. La quantité réelle comptable n'est jamais supprimée silencieusement.
5. **Aucune correction silencieuse** : une valeur invalide provoque une erreur catégorisée, propagée, qui abandonne le cycle (décision humaine B), jamais un `clamp` automatique.
6. **Politique de tolérance centralisée** : seuils définis une fois par domaine (UQS, UE, distance, direction), appliqués uniformément par le calcul d'avancement, l'allocateur et les bilans. Aucune tolérance inventée pour faire disparaître une ambiguïté.
7. **Validation à chaque cycle** : après mise à jour des stocks, vérification `quantité ≥ 0` et finie ; violation signalée explicitement.
8. **Bilan matière unique par cycle** : les consommations et productions sont calculées sur l'état initial et appliquées en une seule mise à jour par cellule.

---

## 6. Allocation concurrentielle des ressources

### 6.1 Périmètre et état de référence

L'allocation est résolue **par cellule**, pour toutes les réactions candidates de tous les organismes dont la position de début de cycle appartient à cette cellule.

Dans toute la section 6, `s` désigne le couple `(cell_id, substance_id)` : chaque cellule est résolue séparément (03 §2.E). Toutes les demandes sont calculées sur le même état initial des stocks exploitables. Les organismes et réactions ne modifient pas les stocks pendant la collecte ou la résolution. Les produits d'une réaction ne sont pas disponibles comme réactifs pendant le même cycle (conception 01, §9.4 et §11.1).

Une réaction M1 possède au moins un réactif et un produit. `limite_debit` est exprimé en UR/cycle ; conformément à la conception 01, une valeur nulle signifie que la réaction ne peut pas avancer pendant ce cycle.

### 6.2 Avancement maximal demandé

Pour une réaction `r` de l'organisme `i`, soit `R(i,r)` l'ensemble non vide de ses réactifs. Pour chaque substance `s` :

- `a(i,r,s)` : coefficient stœchiométrique positif, en UQS/UR ;
- `Q(s)` : quantité exploitable initiale de `s` dans la cellule ;
- `L(i,r)` : `limite_debit`, en UR/cycle.

Si `L(i,r) <= 0`, alors `ξ_max(i,r) = 0`.

Sinon :

`ξ_max(i,r) = min( L(i,r), min_{s ∈ R(i,r)} ( Q(s) / a(i,r,s) ) )`

La demande de substance correspondante est :

`d(i,r,s) = ξ_max(i,r) × a(i,r,s)`

Elle représente une quantité en UQS demandée pour le cycle considéré. Chaque réaction est évaluée une seule fois à partir du même état initial. Les coefficients sont strictement positifs et les réactifs sont non vides selon la conception 01.

### 6.3 Agrégation des demandes et facteur de disponibilité

Pour chaque substance `s` présente dans au moins une demande :

`D(s) = Σ_{i,r} d(i,r,s)`

L'agrégation utilise un ordre canonique stable (`cell_id`, puis `organism_id`, puis `reaction_id`). Les sommes et produits intermédiaires doivent être finis ; tout dépassement numérique est signalé et interrompt proprement la résolution du cycle. Aucun clamp ni saturation silencieuse n'est autorisé.

Le facteur commun de disponibilité est :

- si `D(s) = 0` : aucune demande positive n'existe pour `s` ; par convention (01 §9.3, étape 4) `f(s) = 0`, sans aucune division (toute réaction concernée a `ξ_max = 0` pour ce réactif, donc `ξ_alloué = 0`) ;
- si `0 < D(s) <= Q(s)` : `f(s) = 1` ;
- si `D(s) > Q(s)` : `f(s) = Q(s) / D(s)`.

Aucun seuil arbitraire n'est appliqué à `D(s) == 0`. Les neutralisations de petites quantités relèvent exclusivement de la politique centralisée de tolérances de la conception 01, §9.3.

Pour chaque demande positive portant sur `s`, l'avancement alloué associé à cette substance est :

`ξ_alloué(i,r,s) = ξ_max(i,r) × f(s)`

Il s'agit d'une valeur intermédiaire par couple réaction/substance, pas d'une consommation indépendante à déduire du stock.

### 6.4 Avancement effectif et stœchiométrie

Une réaction doit disposer de tous ses réactifs dans les proportions requises. Son avancement unique effectif est :

`ξ_effectif(i,r) = min_{s ∈ R(i,r)} ξ_alloué(i,r,s)`

La quantité consommée de chaque réactif `s` est alors :

`C(i,r,s) = ξ_effectif(i,r) × a(i,r,s)`

Cette règle garantit qu'une réaction ne consomme jamais un réactif sans consommer simultanément tous les autres selon les coefficients stœchiométriques.

Une fraction de demande attribuée à une réaction pour un réactif non limitant peut donc rester inutilisée : elle n'est pas débitée du stock. C'est une sous-utilisation conservatrice assumée, pas une consommation cachée.

### 6.5 Preuve des invariants

Pour toute substance `s`, on a `0 <= f(s) <= 1` et, pour chaque réaction qui consomme `s` :

`ξ_effectif(i,r) <= ξ_alloué(i,r,s) = ξ_max(i,r) × f(s)`

En multipliant par le coefficient positif `a(i,r,s)` puis en sommant :

`C_total(s) = Σ_{i,r} ξ_effectif(i,r) × a(i,r,s)`
`C_total(s) <= f(s) × Σ_{i,r} ξ_max(i,r) × a(i,r,s)`
`C_total(s) <= f(s) × D(s) <= Q(s)`

La consommation totale ne peut donc pas dépasser la quantité exploitable initiale. Comme cette quantité exploitable ne dépasse pas le stock comptable initial, le stock comptable ne devient pas négatif du fait des consommations.

Garanties :

| Garantie | Justification |
|----------|---------------|
| Pas de surconsommation | Démonstration ci-dessus, pour chaque substance. |
| Proportions stœchiométriques | Une seule valeur `ξ_effectif` pilote la consommation de tous les réactifs d'une réaction. |
| Pas de consommation partielle incohérente | Si un réactif limite l'avancement à zéro, aucun réactif de cette réaction n'est consommé. |
| Pas de priorité par identifiant | Chaque demande d'une substance reçoit le même facteur `f(s)`. |
| Indépendance de l'ordre logique | Les agrégats et les facteurs ne dépendent pas de l'ordre d'entrée ; le tri ne sert qu'à stabiliser les calculs flottants. |
| Déterminisme | Même état, configuration, version et règles numériques donnent les mêmes résultats dans le même environnement d'exécution. |

La méthode ne garantit **pas** l'utilisation maximale des stocks. Elle peut laisser des quantités inutilisées lorsqu'un autre réactif limite une réaction. Cette non-optimalité est intentionnelle pour M1.

**Recalage numérique (décision M-B.1).** En float64, la preuve exacte ci-dessus n'est pas garantie par le calcul : `C_total` peut dépasser `Q` d'un ulp lorsque `f < 1`. Le calcul applique alors une réduction explicite et déterministe de `f` (pas multiplicatif fixe, jamais une augmentation), puis recalcule l'ensemble des avancements et consommations, dans une boucle bornée. La sortie n'est acceptée que si `C_total ≤ Q` est vérifié exactement ; au-delà de la borne de passes (`2·N + 4` par couple, `N` = nombre de réactifs touchant le couple), l'erreur est `INVARIANT_VIOLATION`. **Réserve :** cette borne est une limite opérationnelle d'arrêt, justifiée au premier ordre et soutenue par des campagnes empiriques ; ce n'est pas une preuve générale de convergence. Un dépassement de la borne produit une erreur, jamais un résultat non vérifié. Justification de la borne : l'erreur relative d'arrondi d'une consommation est de l'ordre de `(2N+3)·2^-53`, et chaque réduction abaisse le facteur d'environ `2·2^-53` ; il faut donc environ `N+2` réductions, la borne en prend le double. Ce n'est ni une tolérance, ni un clamp, ni une modification du stock.

### 6.6 Exemple A — Réaction à deux réactifs

Réaction : 2 UQS de A et 1 UQS de B par UR. Stock exploitable : A = 10, B = 2 UQS. `limite_debit` non contraignante.

- `ξ_max = min(10/2, 2/1) = 2 UR`.
- En l'absence de concurrence, `f(A) = f(B) = 1`, donc `ξ_effectif = 2 UR`.
- A consommé = 4 UQS ; A restant = 6 UQS.
- B consommé = 2 UQS ; B restant = 0 UQS.

Les proportions 2:1 sont respectées.

### 6.7 Exemple B — Deux réactions concurrentes sur une substance

Stock exploitable : A = 10 UQS. Chaque réaction possède par ailleurs au moins un produit valide ; les produits ne sont pas nécessaires à cet exemple de demande.

- R1 : `ξ_max = 4 UR`, coefficient A = 2 ; demande = 8 UQS.
- R2 : `ξ_max = 3 UR`, coefficient A = 1 ; demande = 3 UQS.

`D(A) = 11`, donc `f(A) = 10/11`.

- R1 : `ξ_effectif = 4 × 10/11 = 40/11 UR`, consommation A = `80/11 UQS`.
- R2 : `ξ_effectif = 3 × 10/11 = 30/11 UR`, consommation A = `30/11 UQS`.
- Consommation totale = `110/11 = 10 UQS`.

Les deux réactions reçoivent le même facteur, sans priorité.

### 6.8 Exemple C — Plusieurs réactifs limitants et plusieurs réactions

Stock exploitable : A = 10, B = 6, C = 4 UQS. Chaque réaction possède au moins un produit valide ; seuls les réactifs sont détaillés ici.

- R1 : réactifs A (coefficient 1) et B (coefficient 2), `ξ_max = 4 UR`. Demandes : A = 4, B = 8.
- R2 : réactifs B (coefficient 1) et C (coefficient 3), `ξ_max = 3 UR`. Demandes : B = 3, C = 9.

Facteurs :

- A : `D(A) = 4 <= 10`, donc `f(A) = 1`.
- B : `D(B) = 11 > 6`, donc `f(B) = 6/11`.
- C : `D(C) = 9 > 4`, donc `f(C) = 4/9`.

Avancements effectifs :

- R1 : `min(4, 4 × 6/11) = 24/11 UR`.
- R2 : `min(3 × 6/11, 3 × 4/9) = 4/3 UR`.

Consommations :

- R1 : A = `24/11` ; B = `48/11`.
- R2 : B = `4/3` ; C = `4`.

Totaux :

- A consommé = `24/11 ≈ 2,1818` ; A restant ≈ `7,8182`.
- B consommé = `48/11 + 4/3 = 188/33 ≈ 5,6970` ; B restant = `10/33 ≈ 0,3030`.
- C consommé = 4 ; C restant = 0.

Tous les stocks restent non négatifs et chaque réaction respecte ses proportions stœchiométriques. La demande attribuée à R1 pour A n'est pas entièrement consommée, car B limite son avancement : le reliquat de A reste dans le stock.

### 6.9 Exemple D — Indépendance de l'ordre

Reprendre l'exemple C en inversant l'ordre d'entrée des organismes et des réactions.

Les ensembles de demandes, les agrégats `D(A)`, `D(B)`, `D(C)`, les facteurs `f(s)` et les minima par réaction sont identiques. Le résultat mathématique est donc identique. Le tri canonique garantit une séquence d'agrégation numérique stable.

La reproductibilité bit à bit entre architectures ou versions différentes n'est pas promise par cette seule règle ; les exigences de déterminisme restent celles de la conception 01 et de l'architecture M0.

#### 6.10 Mise à jour comptable unique des stocks

Après détermination de tous les `ξ_effectif`, calculer pour chaque substance `s` :

- `C_total(s)` : somme des consommations effectives de `s` comme réactif ;
- `P_total(s)` : somme des productions effectives de `s` comme produit ;
- `Q_comptable_initial(s)` : stock comptable avant le cycle.

La mise à jour est :

`Q_comptable_final(s) = Q_comptable_initial(s) - C_total(s) + P_total(s)`

Les consommations et productions sont calculées séparément, puis appliquées une seule fois à la fin de la phase réactionnelle. Si une substance figure des deux côtés d'une réaction, les deux flux sont comptabilisés ; leur effet net est porté par cette équation. Les produits ne sont pas réutilisables comme réactifs avant le cycle suivant.

La quantité exploitable utilisée pour les demandes est dérivée du stock comptable initial selon la conception 01, §9.3 ; elle n'est pas substituée au stock comptable dans l'équation de mise à jour.

Chaque somme, produit et stock final doit rester fini et le stock final doit rester ≥ 0. Une violation déclenche une erreur explicite ; aucun clamp ni écrêtage silencieux.

### 6.11 Choix et limites

**Méthode proposée pour M1 :** agrégation simultanée par substance, facteur proportionnel commun par substance, puis réduction de chaque réaction à un avancement effectif unique.

Une optimisation globale (par exemple maximisation d'un objectif sous contraintes stœchiométriques) pourrait utiliser davantage de ressources, mais elle introduirait un problème d'optimisation supplémentaire et une politique de partage à définir. Elle n'est pas retenue ici.

L'algorithme proposé est déterministe et conservateur, mais il ne définit pas une allocation biologiquement « équitable » au-delà du partage proportionnel par substance. Aucun poids, priorité ou score de fitness n'est introduit.

## 7. Sources et renouvellement des substances

### 7.1 Trois notions distinctes

| Concept | Définition | Nature en M1 |
|---------|------------|--------------|
| **Stock initial** | Quantité présente dans une cellule au début de la simulation. | Condition initiale du scénario ; aucune production implicite. |
| **Réservoir externe** | Réserve située hors du volume simulé et susceptible de fournir de la matière. | Concept explicatif ; aucun état de réservoir fini n'est modélisé en M1. |
| **Flux externe de renouvellement** | Quantité importée dans une cellule pour une substance donnée à chaque cycle. | Paramètre de scénario ; source externe ouverte, explicitement abstraite. |

Le flux de renouvellement M1 représente une **entrée de matière depuis l'extérieur du système simulé**. Il ne représente ni une création spontanée de substance ni une réaction chimique interne. La conservation de la matière à l'échelle du volume simulé doit donc comptabiliser ces entrées comme des flux externes.

Un réservoir fini, sa capacité, son épuisement et son mécanisme physique d'alimentation sont hors périmètre M1.

### 7.2 Stock initial

- Fourni par le scénario sous la forme `initial_stocks[cell_id][substance_id] = quantity`.
- Une clé absente signifie 0 UQS.
- La quantité doit être finie et ≥ 0 ; le `substance_id` doit exister dans `SubstanceRegistry`.
- Le stock initial n'est ni un taux de renouvellement ni un mécanisme de production.

### 7.3 Flux de renouvellement

Signature (03 §6) :

`EnvironmentGrid.apply_renewal(cells: Array[Cell], renewal_rates: Dictionary[int, Dictionary[int, float]]) -> OpResult`

- Chaque entrée `renewal_rates[cell_id][substance_id]` est la quantité importée dans cette cellule pour cette substance pendant ce cycle, en UQS/cycle ; valeur finie et ≥ 0.
- Les `cell_id` et `substance_id` doivent être valides, vérifiés avant le cycle (02 §6.1 et §8.2).
- Le flux est appliqué une fois par cycle, après la résolution et l'application des consommations et productions réactionnelles.
- Les organismes ne peuvent donc pas consommer pendant le cycle une quantité qui ne sera importée qu'à la phase de renouvellement de fin de cycle.
- Aucun `cycle_duration` ne multiplie le taux : le paramètre est déjà exprimé en UQS/cycle, contrairement à un débit physique en UQS/s.
- Si l'ajout ferait devenir le stock non fini, le cycle est signalé en erreur ; aucune saturation silencieuse n'est autorisée.

### 7.4 Portée et limites

- Le renouvellement est configuré par **cellule et substance**, jamais par organisme en M1.
- Le renouvellement constant est une abstraction de scénario d'importation externe ; il ne prétend pas décrire un phénomène naturel particulier.
- Photosynthèse, ruissellement, diffusion, réactions géochimiques ou alimentation par un réservoir physique ne sont pas modélisés par ce paramètre.
- Aucun plafond `max_stock` n'est introduit en M1. Un plafond nécessiterait une règle explicite sur le devenir de la quantité excédentaire et une comptabilité de cette matière ; cette question est reportée.
- Les niveaux scientifiques restent distincts : phénomène établi, simplification de simulation, paramètre de scénario, hypothèse spéculative. Un taux configurable est un paramètre de scénario, pas une donnée biologique réelle.

## 8. Initialisation et configuration

### 8.1 Stocks initiaux

Structure proposée :

`initial_stocks : Dictionary[cell_id, Dictionary[substance_id, float]]`

Chaque entrée est validée avant le démarrage : cellule existante, substance déclarée, quantité finie et ≥ 0.

### 8.2 Taux de renouvellement

Structure proposée :

`renewal_rates : Dictionary[cell_id, Dictionary[substance_id, float]]`

Chaque valeur représente une quantité importée **par cycle**, en UQS/cycle. Une clé absente équivaut à un taux nul. Les cellules et substances référencées doivent exister ; les taux doivent être finis et ≥ 0.

Champ présent dans `SimulationConfig.renewal_rates` (02 §3.6) ; la présente conception et le document 02 sont harmonisés.

### 8.3 Ordre d'application dans le cycle

1. Lire les stocks comptables de début de cycle (`Cell.substances`). `initial_stocks` n'est jamais lu pendant un cycle.
2. Calculer toutes les demandes réactionnelles.
3. Résoudre l'allocation concurrentielle par cellule.
4. Appliquer en une seule mise à jour les consommations et productions réactionnelles ; les produits restent indisponibles jusqu'au cycle suivant conformément à la conception 01.
5. Appliquer les flux externes `renewal_rates` pour préparer les stocks du cycle suivant.
6. Valider finitude et non-négativité de tous les stocks.

Un taux nul ne modifie pas le stock. Un taux positif importe exactement la quantité configurée, sous réserve que le résultat numérique reste fini.

## 9. Persistance et déterminisme

- L'état dynamique sauvegarde les stocks comptables de chaque cellule (`substance_id → quantity`) et le cycle absolu.
- La sauvegarde JSON autonome (décision humaine A, 02 §8) contient aussi la configuration complète : registre, réactions, géométrie, paramètres, graine, `initial_stocks` et `renewal_rates` par cellule et substance.
- La sauvegarde suit le format JSON `save_format_version = 1` de la conception 02. La sérialisation doit préserver la précision numérique nécessaire à la restauration des valeurs flottantes ; toute valeur restaurée est revalidée.
- Les calculs d'allocation et de renouvellement sont déterministes : ils ne consomment aucun tirage RNG.
- Aucun état RNG persistant n'est requis pour cette fonctionnalité. La stratégie générale reste l'Option 2 définie par les documents M1.
- Une restauration doit reconstituer les stocks et les paramètres de renouvellement correspondant exactement au scénario sauvegardé ; les exigences globales de reproductibilité restent celles de la conception 01 et de M0.

## 10. Interfaces avec les autres conceptions

| Conception | Interaction | Compatibilité / action nécessaire |
|------------|-------------|-----------------------------------|
| **01 – Organisme unicellulaire V2.5.2** | Les réactions lisent les quantités exploitables de la cellule de début de cycle. Les réactions d'un même organisme concourent comme celles d'organismes différents. Les produits sont indisponibles jusqu'au cycle suivant. | Compatible sur le principe. La politique de quantité exploitable et de neutralisation est celle du §9.3 de la conception 01 ; aucune tolérance n'est redéfinie ici. |
| **02 – Modèle de données et persistance** | `Cell.substances` est le stock comptable par substance. La configuration doit aussi conserver `renewal_rates[cell_id][substance_id]`. | Résolu : `renewal_rates` est défini dans 02 §3.6, §5.5 et §8. |
| **03 – Interfaces des composants** | `EnvironmentGrid` gère les stocks ; `MetabolismEngine` calcule les demandes et les avancements ; `ResourceAllocator` résout la concurrence. | Résolu : `resolve_concurrent(requests, cells) -> OpResult` transporte les `ReactionRequest` (organisme, réaction, cellule, `xi_max`, réactifs) et restitue un `xi_effective` par réaction (03 §2.E, §6). |
| **04 – Stratégie TDD** | Les tests de concurrence, stœchiométrie, ordre, renouvellement et limites numériques sont des exigences à automatiser ultérieurement. | Compatible avec une conception testable ; aucun de ces tests n'est déclaré exécuté par le présent document. |

### 10.1 Contrat fonctionnel minimal à préserver

Quelle que soit la signature GDScript finalement retenue, l'interface d'allocation doit recevoir l'ensemble des demandes de la cellule avec, au minimum, `cell_id`, `organism_id`, `reaction_id`, `ξ_max` et les coefficients des réactifs. Elle doit rendre possible le calcul ou la récupération d'un `ξ_effectif` unique par réaction.

Un simple total alloué par substance, sans conservation de l'identité des demandes, ne suffit pas à calculer les avancements effectifs individuels. Cette précision est désormais portée par 03 §2.E et §6 ; le présent document n'a pas été modifié sur le fond.

## 11. Cas de tests proposés (exigences d'automatisation)

Les cas ci-dessous sont des **tests à implémenter ultérieurement**. Ils ne sont pas déclarés comme existants ou exécutés.

| Cas | Résultat attendu |
|-----|------------------|
| Stock initial absent | Stock comptable lu à 0 UQS. |
| Stock initial positif | Valeur conservée après validation. |
| Substance inconnue | Configuration rejetée. |
| Quantité négative, NaN ou ±Inf | Valeur rejetée ; aucune correction silencieuse. |
| Grande valeur finie | Acceptée si `is_finite(value)` est vrai et si les opérations ultérieures restent finies. |
| Débit nul | `ξ_max = 0`, aucune consommation ni production. |
| Réaction à plusieurs réactifs | Un seul `ξ_effectif` pilote la consommation de tous les réactifs. |
| Réactif absent ou neutralisé par la tolérance | `ξ_effectif = 0`, aucune consommation, aucun produit. |
| Réaction partiellement réalisable | Consommations et produits proportionnels au même avancement effectif. |
| Concurrence entre réactions | Facteur proportionnel commun par substance, sans priorité d'identifiant. |
| Plusieurs organismes dans une cellule | Toutes leurs demandes participent au même agrégat. |
| Réactions multiples d'un même organisme | Elles concourent entre elles pour les stocks partagés. |
| Plusieurs substances limitantes | Aucun stock dépassé ; stœchiométrie respectée pour chaque réaction. |
| Inversion de l'ordre des demandes | Même résultat mathématique ; stabilité numérique conforme à la politique de tolérance. |
| Dépassement flottant dans une somme ou un ajout | Erreur explicite ; aucun clamp ni saturation silencieuse. |
| Renouvellement nul | Aucun apport externe. |
| Renouvellement positif | Quantité configurée importée une fois par cycle, après les réactions. |
| Mauvaise cellule ou substance inconnue dans le renouvellement | Erreur de validation. |
| Sauvegarde/restauration | Stocks dynamiques et configuration de renouvellement restaurés. |
| Reproductibilité | Même scénario, version et environnement d'exécution produisent les mêmes résultats. |

Les tests scientifiques doivent s'appuyer sur des phénomènes et données terrestres documentés lorsque cela est nécessaire. Les tests purement structurels et mathématiques ne doivent pas être présentés comme une validation empirique d'une réaction biologique.

## 12. Décisions (validées avec la V2.6.0 ; persistance : décision humaine A)

| Sujet | Proposition | État / remarque |
|-------|-------------|-----------------|
| Stock environnemental | `Dictionary[int, float]` par cellule, clé `substance_id`. | Validée avec V2.6.0. Conforme aux conceptions 01 et 02. |
| Allocation réactionnelle | Agrégation simultanée par substance, facteur proportionnel commun, puis `ξ_effectif` unique par réaction. | Validée avec V2.6.0 ; démontrée au §6. |
| Ordre canonique | Tri par cellule, organisme, réaction uniquement pour stabiliser les calculs. | Validé avec V2.6.0. Aucune priorité de distribution. |
| Flux externe | Taux `renewal_rates[cell_id][substance_id]` en UQS/cycle, appliqué après les réactions. | Validé avec V2.6.0 ; présent dans 02 §3.6 (`renewal_rates`). |
| Réservoir fini | Hors périmètre M1. | Validé avec V2.6.0 : aucun stock de réservoir ni épuisement en M1. |
| Plafond `max_stock` | Non introduit en M1. | Validé avec V2.6.0 ; à réexaminer seulement si une règle de comptabilité de l'excédent est définie. |
| Persistance | Stocks dynamiques et configuration des taux sauvegardés. | Résolu : décision humaine A (02 §7.2, §8). |

## 13. Points restant ouverts

| Sujet | Point restant | Action nécessaire |
|-------|---------------|-------------------|
| **Contrat `ResourceAllocator`** | Point résolu : 03 spécifie les demandes par réaction et le `ξ_effectif` par réaction (§2.E, §6). | Aucune action restante. |
| **Configuration du renouvellement** | Point résolu : `renewal_rates[cell_id][substance_id]` est dans 02 §3.6 et persisté (§8). | Aucune action restante. |
| **Tolérances numériques** | Le seuil de neutralisation est fixé à `τ = 0` en M1 (décision τ-01, ADR-0002) : toute quantité strictement positive, finie et valide est exploitable. Restent non fixées : les tolérances d'arrondi de `C_total ≤ Q` et `stock_final ≥ 0`, les tolérances des bilans matière et énergie, `ε_dir`. La politique par domaine est centralisée dans 01, §9.3. | Définir les valeurs restantes lors de la spécification d'implémentation, avec tests de seuils. |
| **Réservoir fini / plafond de stock** | Non nécessaire pour l'abstraction d'importation externe M1. | Reporter à une évolution ultérieure si un mécanisme physique de source finie est modélisé. |

Aucune priorité entre organismes ou réactions, aucun renouvellement par organisme et aucun phénomène de production spontanée ne sont retenus dans cette proposition.
