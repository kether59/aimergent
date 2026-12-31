# AIMERGENT — M1 Conception 01 : Modèle de l'organisme unicellulaire

**Status** : VALIDÉ (historique : validation de V2.5.2 du 2026-12-23). Ce statut ne vaut pas validation de la synchronisation float64 ; voir la ligne suivante.
**Date** : 2026-12-23
**Version** : V2.5.2 (clarifications post-validation : contrôle ΔG conditionnel, politique de tolérances centralisée, formulation niveau 3 / S-01)
**Statut de validation (2026-12-30)** : synchronisation documentaire float64 effectuée ; relecture intégrale effectuée ; validation humaine en attente ; implémentation du contrat numérique non réalisée.
**Sujet** : Substances, réactions métaboliques, énergie, environnement, cycle de simulation
**Reference** : `docs/adr/0001-architecture-m0.md` (statut ACCEPTED)

## 0. Principes scientifiques fondamentaux

### 0.1 Principe directeur

**Le moteur doit être générique, mais sa validation doit être scientifiquement ancrée dans le réel.**

Le moteur biologique et métabolique est générique et configurable. Il ne présuppose :
- aucune composition chimique universelle ;
- aucun élément chimique obligatoire ;
- aucun métabolisme universel ;
- aucune dépendance obligatoire à l'oxygène ;
- aucune assimilation systématique de toute substance en énergie.

Il doit pouvoir représenter différentes substances et différentes réactions métaboliques.

### 0.2 Trois niveaux distincts

**A — Fondations du moteur.** Le moteur représente des substances identifiées, des réactions configurables et des flux d'énergie, sans imposer une chimie particulière.

**B — Validation scientifique.** Les tests de cohérence s'appuient sur des phénomènes biologiques et chimiques terrestres connus, documentés et scientifiquement établis. Il est interdit d'inventer une réaction chimique pour faciliter les tests, d'inventer une loi biologique, de présenter une hypothèse comme un fait établi, ou d'utiliser des paramètres arbitraires en les présentant comme des valeurs biologiques réelles. Les simplifications propres à la simulation sont explicitement identifiées.

**C — Vision à long terme.** À terme, le moteur devra permettre d'explorer des chimies alternatives et des formes de vie hypothétiques, dans le respect des contraintes physicochimiques définies par la simulation. Cette capacité est une direction architecturale, pas une fonctionnalité à implémenter intégralement en M1.

**La Terre est notre laboratoire de validation, pas la limite du moteur.**

### 0.3 Règles applicables à ce document

- Toute valeur numérique présentée comme biologique doit être sourcée ou explicitement qualifiée de simplification de simulation.
- Toute équation chimique utilisée comme référence doit être équilibrée et documentée.
- Toute abstraction doit être identifiée comme telle (simplification, estimation, paramètre de test).
- Aucun concept ne doit être nommé de manière à masquer sa nature réelle (par exemple, appeler « nutriment » une substance sans préciser son rôle métabolique réel).

## 1. Objectif biologique et périmètre M1

### 1.1 Objectif

Modéliser un organisme unicellulaire primitif évoluant dans un environnement aquatique simplifié, capable :
- d'exister, de se déplacer et d'interagir avec les ressources de son environnement ;
- de disposer de réserves énergétiques ;
- d'exploiter les substances disponibles par l'intermédiaire de son métabolisme ;
- d'effectuer des réactions métaboliques ;
- de récupérer une partie de l'énergie associée à ces réactions ;
- de dépenser de l'énergie pour sa maintenance et son déplacement ;
- de survivre lorsque son métabolisme et ses ressources le permettent ;
- de mourir lorsque ses fonctions vitales ne peuvent plus être maintenues.

### 1.2 Exclusions explicites (milestones suivants)

- Aucun génome, mutation, reproduction ou sélection naturelle.
- Aucune caractéristique génétique ou héréditaire.
- Pas de chimiotaxie, courants environnementaux ou réponse de gradient.
- Pas de génération automatique de réactions, de chimies alternatives complètes, ou de voies métaboliques complexes.
- Pas de simulation atomistique, de chimie quantique, ou de génération automatique de molécules.

### 1.3 Contraintes M0 respectées

- Godot 4.x, GDScript 4.x typé.
- Simulation à fréquence fixe de 30 Hz (Δt = 1.0 / 30.0 s, expression conforme à §9.0), indépendante du rendu.
- Données biologiques indépendantes des Nodes ; aucun Node par organisme.
- Aucune bibliothèque externe imposée ; aucune optimisation prématurée.
- Déterminisme : **objectif architectural** de reproductibilité sur une même configuration (graine, ordre, version). Les **exigences** sont spécifiées (§12) ; la **démonstration** (implémentation + tests, notamment T-15) dépend du choix de stratégie RNG, désormais arbitrée en faveur de l'Option 2. La reproductibilité n'est **pas déclarée démontrée** tant que la stratégie n'est pas implémentée et testée.

## 2. Terminologie et notions fondamentales

Le modèle distingue explicitement quatre notions. Elles ne doivent jamais être confondues.

### 2.1 Composition

La **composition** désigne les substances et matières constituant l'organisme ou présentes dans son environnement. Une substance est identifiée individuellement (par exemple : glucose, oxygène, dioxyde de carbone, eau, composés soufrés). En M1, l'organisme ne transporte pas de composition interne détaillée : les substances existent dans l'environnement et sont consommées ou produites par les réactions.

### 2.2 Métabolisme

Le **métabolisme** désigne l'ensemble des réactions chimiques qu'un organisme est capable d'effectuer. En M1, le métabolisme est représenté par une liste de réactions configurables, chacune consommant des réactifs et produisant des produits.

### 2.3 Énergie

L'**énergie** désigne la capacité à effectuer un travail. Elle est représentée dans le simulateur par une quantité abstraite d'énergie associée à chaque réaction configurée. Une fraction de cette quantité peut être récupérée par l'organisme et stockée dans ses réserves. Cette représentation ne constitue pas, en M1, un calcul thermodynamique de l'énergie chimique réellement libérée.

**Important** : la matière consommée n'est pas de l'énergie. L'énergie récupérée est liée à la réaction réalisée, et non à une conversion générique de toute substance absorbée.

### 2.4 Environnement

L'**environnement** désigne les substances disponibles et les conditions physiques locales (température, pH, concentration) au voisinage de l'organisme. L'environnement ne doit pas imposer de métabolisme universel : il fournit des substances, et c'est le métabolisme de l'organisme qui détermine lesquelles peuvent être exploitées.

### 2.5 Exemples de distinction

- Une substance peut servir de source de carbone sans être la source d'énergie du métabolisme (le glucose est une source de carbone et d'énergie pour un organisme hétérotrophe ; le dioxyde de carbone est une source de carbone pour un organisme autotrophe mais pas une source d'énergie, sous réserve de disposer d'une source d'énergie et d'un mécanisme métabolique approprié).
- Une cellule peut utiliser des composés soufrés dans certaines réactions métaboliques (par exemple, les bactéries sulfato-réductrices utilisent le sulfate comme accepteur d'électrons terminal dans des conditions anaérobies).
- L'oxygène est une substance pouvant intervenir dans certaines réactions (accepteur d'électrons terminal de la respiration aérobie), mais il ne constitue pas une condition universelle de vie.
- Un organisme peut exploiter des réactions différentes selon son métabolisme et les conditions de son environnement.

### 2.6 Termes interdits comme catégories universelles

Les termes « nutriment », « nourriture » et « énergie alimentaire » ne sont pas utilisés comme catégories universelles. Une substance est nommée et identifiée individuellement, et son rôle (réactif d'une réaction, produit d'une réaction) est explicite. Le terme générique « substance » est préféré, qualifié par un identifiant.

## 3. Modèle conceptuel de l'organisme

### 3.1 Données de l'organisme (M1)

Structure de données conceptuelle. L'implémentation GDScript précisera les types exacts.

| Propriété | Type | Unité | Signification | Détermination initiale | Évolution |
|-----------|------|-------|---------------|------------------------|-----------|
| **identité et état** | | | | | |
| `id` | int | — | Identifiant unique, stable pour la durée de vie. | Attribué séquentiellement à la création. | Immuable. |
| `alive` | bool | — | État : vivant ou mort. | `true` à la création. | Devient `false` au décès ; immuable ensuite. |
| `cycles_lived` | int | cycles | Nombre de cycles biologiques vécus (y compris le cycle au terme duquel l'organisme meurt). | `0` à la création. | Incrémenté de 1 à chaque cycle pour les organismes vivants au début du cycle. |
| **position et mouvement** | | | | | |
| `position` | `Vec3d` (float64, §9.0) | m | Position dans le volume aquatique. | **Création** : (1) chaque composante doit être une valeur numérique **finie** (`NaN`, `+∞`, `-∞` rejetés) ; (2) **après** validation de finitude, chaque composante doit appartenir à `[world_min, world_max]`. Toute position initiale qui échoue est **rejetée** — jamais corrigée silencieusement par un clamp à la création. **En cours de simulation** : le clamp aux bornes du monde s'applique uniquement aux positions tentatives de déplacement (§10.3). | Évolue par déplacement à chaque cycle. |
| `direction` | `Vec3d` (float64, unitaire, §9.0) | — | Direction du mouvement actuelle. | Selon l'origine : configuration (Cas A) ou RNG (Cas B) — voir §10.2. Toujours normalisée avant utilisation effective. | Renouvelée à expiration du compteur de persistance selon §10.2. |
| `direction_cycles_remaining` | int | cycles | Cycles restants avant renouvellement de direction. | `direction_persistence_cycles` à la création. | Décrémenté chaque cycle ; remis à `direction_persistence_cycles` à chaque renouvellement. |
| **réserves énergétiques** | | | | | |
| `reserves` | float | unités énergie (UE) | Énergie stockée disponible. | Initialisé à `reserves_initiales` (voir §15.1). | Δréserves = E_récupérée − E_dépensée, bornée dans [0, `SimulationConfig.reserves_max`]. |

**Capacité de stockage (décision D5).** L'organisme ne possède pas de champ `reserves_max`. La capacité maximale de stockage est un paramètre de `SimulationConfig` (§15.1) et son unique source normative. Elle borne les réserves de tous les organismes, sans copie dans l'état vivant d'un organisme.
| **métabolisme** | | | | | |
| `reactions` | liste de réactions | — | Liste des réactions métaboliques que l'organisme peut effectuer. | Définie par la configuration de l'espèce/scénario. | Fixe en M1 (pas d'évolution métabolique). |

### 3.2 Paramètres de mouvement (conservés de la V2.3)

| Paramètre | Type | Unité | Signification |
|-----------|------|-------|---------------|
| `movement_speed` | float | m/s | Vitesse de déplacement de base (`≥ 0`). |
| `movement_cost` | float | UE / m | Coût énergétique par mètre réellement parcouru (`≥ 0`). |
| `direction_persistence_cycles` | int | cycles | Durée de persistance d'une direction avant renouvellement (`≥ 1`). |
| `maintenance_cost_per_second` | float | UE / s | Dépense énergétique de maintenance par seconde (`≥ 0`). |

## 4. Modèle des substances

### 4.1 Définition

Une **substance** est une entité identifiable participant aux réactions métaboliques ou présente dans l'environnement. Chaque substance dispose :
- d'un identifiant unique (par exemple `substance_id`) ;
- d'un nom lisible (par exemple `glucose`, `oxygen`, `carbon_dioxide`, `hydrogen_sulfide`, `lactate`) ;
- éventuellement d'une formule chimique, lorsque la substance correspond à une entité chimique réelle (par exemple `C6H12O6`, `O2`, `CO2`) ;
- d'une unité de quantité (moles, unités abstraites de quantité de substance, ou concentration).

### 4.2 Quantités (UQS)

En M1, chaque substance présente dans l'environnement dispose d'une **quantité disponible** au voisinage de l'organisme, exprimée en **unités abstraites de quantité de substance (UQS)**.

- Une UQS est une **unité de quantité** (comptabilité de substance), pas une concentration physique.
- Aucune conversion automatique UQS → concentration (mol/L, etc.) n'est définie en M1 : une telle conversion exigerait un volume de cellule et des unités physiques non introduites dans le périmètre.
- L'expression « concentration locale simplifiée » n'est pas utilisée : le modèle manipule uniquement des quantités disponibles par cellule.
- Cette abstraction est explicitement identifiée comme simplification de simulation. Une UQS pourra être rapprochée de la mole dans une évolution ultérieure si les données et le volume le justifient.

### 4.3 Accès local

L'organisme accède aux substances dans la **cellule environnementale** qui contient sa position de début de cycle. L'accès se fait via `get_local_substance(cellule, substance_id) -> quantité_disponible`, où `quantité_disponible` désigne la **quantité réelle comptable** du stock de la cellule (§9.1). La **quantité exploitable** utilisée pour le calcul de ξ (§5.2, §9.3) en est dérivée après application des tolérances numériques du domaine. Il n'y a pas d'inventaire interne de substances en M1 (les réserves sont uniquement énergétiques) : les substances sont consommées depuis l'environnement et les produits sont rejetés dans l'environnement au cours du même cycle. Le modèle spatial est détaillé en §9.1–9.2.

## 5. Modèle des réactions métaboliques

### 5.1 Abstraction fonctionnelle

Une réaction métabolique est représentée par une structure conceptuelle (nom provisoire : `MetabolicReaction`, à valider). Le niveau minimal retenu pour M1 :

| Champ | Type | Signification |
|-------|------|---------------|
| `reaction_id` | identifiant | Identifiant unique de la réaction dans la configuration. |
| `réactifs` | liste `(substance_id, coefficient)` | Substances consommées et leurs coefficients stœchiométriques. |
| `produits` | liste `(substance_id, coefficient)` | Substances produites et leurs coefficients stœchiométriques. |
| `delta_g_reaction` | float (optionnel) | Variation d'énergie libre de Gibbs de **référence** (en kJ/mol de réaction telle qu'écrite). Voir §5.1.1 pour la sémantique précise. |
| `delta_g_type` | enum | Nature de la valeur renseignée dans `delta_g_reaction` : `STANDARD_BIOCHEMICAL` (ΔG°') ou `CONDITIONAL` (ΔG dans des conditions précises). **Obligatoire dès que `delta_g_reaction` est renseigné** ; absent uniquement si `delta_g_reaction` est absent. |
| `delta_g_conditions` | texte | Description des conditions auxquelles la valeur `CONDITIONAL` s'applique (température, pH, concentrations, etc.). **Obligatoire et non vide** si `delta_g_type = CONDITIONAL` ; **doit être absent** si `delta_g_type = STANDARD_BIOCHEMICAL` ou si `delta_g_reaction` est absent. Métadonnée descriptive, jamais évaluée par le moteur en M1. |
| `energie_attribuee_par_UR` | float | Quantité d'énergie abstraite attribuée à une unité de réaction dans le modèle de simulation, exprimée en UE/UR (`≥ 0`). Valeur strictement positive : énergie abstraite attribuée ; valeur nulle : aucune énergie abstraite attribuée. **Une valeur négative est invalide et entraîne le rejet.** Indépendante numériquement de `delta_g_reaction`, sans conversion UE ↔ kJ/mol en M1. *(Anciennement nommé `energie_libre`.)* |
| `fraction_recuperee` | float (0–1) | Fraction de l'énergie attribuée effectivement captée par l'organisme (le reste est dissipé). Paramètre de la réaction, pas un rendement universel. |
| `conditions` | liste de conditions | Conditions de fonctionnement (voir §5.3). En M1, la liste **doit être vide** ; une liste non vide est rejetée à la validation de configuration. |
| `limite_debit` | float | Quantité maximale de réaction réalisable par cycle (plafond de débit métabolique), exprimée en **UR/cycle**. |

#### 5.1.1 Sémantique de `delta_g_reaction` et distinction ΔG°' / ΔG

La relation thermodynamique fondamentale est :

$$\Delta G = \Delta G^{\circ\prime} + RT \ln Q'$$

où \(Q'\) est le **quotient réactionnel biochimique transformé**, cohérent avec la convention \(\Delta G^{\circ\prime}\) (notamment lorsque le pH est maintenu constant). Cette relation dépend de la convention thermodynamique retenue. Le signe de \(\Delta G\) peut donc différer de celui de \(\Delta G^{\circ\prime}\).

**Le moteur M1 ne calcule ni \(Q'\) ni \(\Delta G\)** : ces grandeurs restent des métadonnées de configuration et de documentation scientifique.

**Définitions retenues :**

| Nature (`delta_g_type`) | Signification | Utilisation en M1 |
|-------------------------|---------------|-------------------|
| `STANDARD_BIOCHEMICAL` (ΔG°') | Valeur standard biochimique de référence. | Métadonnée scientifique pure. **Ne permet pas** de conclure automatiquement au caractère exergonique ou endergonique dans un environnement quelconque. |
| `CONDITIONAL` (ΔG) | Valeur calculée ou mesurée dans des conditions précises. | Peut servir de contrôle de cohérence de configuration **uniquement** pour les conditions déclarées dans `delta_g_conditions`. |

**Règles de validation de configuration (avant exécution) :**

- Chaque réaction possède **au moins un réactif** et **au moins un produit**. Une réaction sans produit (ex. : « glucose → ∅ ») est rejetée : la matière consommée ne peut pas disparaître sans produit associé dans la comptabilité M1.
- Les coefficients stœchiométriques sont strictement positifs (`> 0`).
- **Doublons de substances** : une même `substance_id` ne doit pas apparaître plus d'une fois dans la liste des réactifs, ni plus d'une fois dans la liste des produits. Les doublons **intra-liste** sont rejetés à la validation (politique unique pour M1).
- **Chevauchement réactifs / produits** : une même `substance_id` **peut** apparaître à la fois comme réactif et comme produit (ex. : cofacteur régénéré, transformation nette avec d'autres substances). Interprétation stœchiométrique : pour chaque substance, le **solde net** par unité de réaction est `coefficient_produit − coefficient_réactif` (coefficient absent = 0). L'effet net sur le stock doit correspondre à ce solde net.
  - **Interdit** : une réaction dont **tous** les soldes nets de substances sont nuls **et** `energie_attribuee_par_UR > 0` (attribution artificielle d'énergie sans transformation nette de matière) — configuration **rejetée**.
  - **Autorisé** : soldes nets nuls avec `energie_attribuee_par_UR = 0` ; ou soldes nets non tous nuls avec énergie ≥ 0 selon les règles habituelles.
  - Les catalyseurs et mécanismes enzymatiques complexes **ne sont pas modélisés** en M1 ; le chevauchement n'introduit pas de statut « catalyseur » distinct.
- Les quantités disponibles ne peuvent pas être négatives (`≥ 0`).
- `limite_debit` est positive ou nulle (`≥ 0`), exprimée en UR/cycle.
- `fraction_recuperee` appartient à `[0, 1]` (y compris 0 : voir terminologie énergétique ci-dessous).
- Toutes les valeurs numériques (`energie_attribuee_par_UR`, `fraction_recuperee`, `limite_debit`, coefficients, quantités, et `delta_g_reaction` si renseigné) sont finies et non `NaN`.
- **Typage obligatoire de ΔG** :
  - Si `delta_g_reaction` est absent : aucune donnée thermodynamique renseignée ; `delta_g_type` et `delta_g_conditions` doivent être absents.
  - Si `delta_g_reaction` est présent : `delta_g_type` est **obligatoire**.
  - Si `delta_g_type = CONDITIONAL` : `delta_g_conditions` est **obligatoire** et **non vide**.
  - Si `delta_g_type = STANDARD_BIOCHEMICAL` : `delta_g_conditions` doit être **absent** (un champ renseigné puis ignoré est rejeté).
- **Politique unique de validation de `energie_attribuee_par_UR`** :
  - Contrainte : `energie_attribuee_par_UR ≥ 0` (fini, non NaN). **Une valeur négative est invalide et entraîne le rejet de la configuration.**
  - `energie_attribuee_par_UR > 0` : réaction à **énergie abstraite attribuée positive**.
  - `energie_attribuee_par_UR = 0` : réaction **sans énergie abstraite attribuée** ; elle peut consommer et produire des substances, mais ne crédite aucune réserve et ne génère aucune énergie dissipée dans le modèle (`E_récupérée = 0`, `E_dissipée = 0` pour cette réaction).
  - **Terminologie — gain effectif en réserves** : le gain réel crédité aux réserves est strictement positif seulement si ξ > 0, `energie_attribuee_par_UR > 0` **et** `fraction_recuperee > 0`. Une réaction avec `energie_attribuee_par_UR > 0` et `fraction_recuperee = 0` consomme des substances et se voit attribuer une énergie abstraite, mais **ne crédite aucune réserve** (toute l'énergie attribuée est dissipée). `fraction_recuperee = 0` n'est pas interdit.
  - Les réactions endergoniques et les réactions couplées restent **hors périmètre M1**. Cette règle ne signifie pas qu'une réaction non exergonique est scientifiquement impossible ; elle délimite uniquement le modèle énergétique abstrait de M1.
- **Cohérence avec `delta_g_reaction`** (contrôle de configuration uniquement) :
  - Si `delta_g_type = CONDITIONAL` et que `delta_g_reaction` est renseigné, une réaction configurée avec `energie_attribuee_par_UR > 0` doit vérifier strictement $\Delta G < 0$ (valeur fournie). Ce contrôle structurel est **automatisable** (validateur de configuration).
  - Si `delta_g_type = STANDARD_BIOCHEMICAL`, la valeur de \(\Delta G^{\circ\prime}\) **ne suffit pas** à déterminer le caractère exergonique ou endergonique dans un environnement quelconque. Elle est conservée comme métadonnée de référence scientifique et **n'entraîne pas de rejet automatique**.
  - Le moteur M1 ne calcule **jamais** \(\Delta G\) à partir des concentrations. Aucune conversion entre kJ/mol et UE n'est introduite.

  **Deux niveaux de contrôle distincts (ΔG conditionnel) :**
  1. **Contrôle structurel automatisable** (validateur de configuration) : présence et typage des champs (`delta_g_type`, `delta_g_reaction`, `delta_g_conditions` si CONDITIONAL), finitude de `delta_g_reaction`, et — uniquement si `delta_g_type = CONDITIONAL` et `delta_g_reaction` renseigné — vérification que `energie_attribuee_par_UR > 0` implique `delta_g_reaction < 0`. Ce contrôle **ne prouve pas** que les conditions documentées correspondent au scénario réel.
  2. **Contrôle scientifique documentaire** (humain, hors moteur) : vérifier que les conditions associées à la valeur de ΔG correspondent bien au scénario considéré, et que le signe est compatible avec l'attribution d'énergie. Le moteur **ne peut pas** déterminer automatiquement si une valeur ΔG conditionnelle est applicable aux conditions du scénario, puisqu'il n'évalue pas ces conditions en M1.

  Un futur validateur de réactions ne doit **pas** prétendre effectuer le contrôle scientifique (2) ; il se limite au contrôle structurel (1).
- **Conditions M1** : la liste `conditions` doit être vide. Une liste non vide est rejetée (les conditions génériques ne sont pas évaluées en M1).
- **Distinction `conditions` / `delta_g_conditions`** :
  - `conditions` : mécanisme opérationnel de fonctionnement de la réaction (évalué par le moteur). En M1 : liste vide obligatoire.
  - `delta_g_conditions` : **métadonnée scientifique descriptive** documentant les conditions auxquelles une valeur `CONDITIONAL` de \(\Delta G\) s'applique. Elle n'est **jamais évaluée** par le moteur environnemental en M1 (pas de test de température, pH ou concentration à partir de ce champ).
- **Intégrité des identifiants et références** :
  - Les `id` d'organismes doivent être uniques.
  - Les `substance_id` doivent être uniques dans le registre des substances.
  - Les `reaction_id` doivent être uniques dans une même configuration métabolique.
  - Chaque référence à un `substance_id` dans une réaction (réactifs ou produits) doit correspondre à une substance déclarée dans le registre.
  - Chaque substance présente dans les stocks environnementaux doit être déclarée dans le registre des substances.
  - Une référence inconnue ou un identifiant dupliqué entraîne le **rejet** de la configuration.
- Toute réaction ou configuration mal formée selon les règles ci-dessus est rejetée ou signalée avant son exécution.

### 5.2 Quantité de réaction réalisée

Pendant un cycle, pour un organisme et une réaction donnée :

- la **quantité de réaction réalisée** ξ (extent of reaction) est le nombre d'unités de réaction effectuées ;
- les réactifs consommés sont ξ × coefficient pour chaque réactif ;
- les produits générés sont ξ × coefficient pour chaque produit ;
- **l'énergie abstraite attribuée** à la réaction est `energie_attribuee_par_UR × ξ` ;
- **l'énergie récupérée** (ajoutée aux réserves) est `E_récupérée = ξ × energie_attribuee_par_UR × fraction_recuperee` ;
- **l'énergie dissipée** par la réaction est `ξ × energie_attribuee_par_UR × (1 − fraction_recuperee)` et n'est pas stockée.

ξ est limité par :
1. la disponibilité locale **exploitable** des réactifs : ξ ≤ min(quantité_exploitable_r / coefficient_r) pour tous les réactifs ;
2. le plafond de débit : ξ ≤ limite_debit ;
3. le cas échéant, les conditions de fonctionnement (§5.3).

**Trois situations distinctes (réactifs) :**

**Cas 1 — Réactif absent ou quantité exploitable nulle**  
Le réactif est absent du stock local (quantité réelle = 0, §9.1 Cas B) **ou** sa quantité positive est entièrement neutralisée par la tolérance numérique applicable (§9.3), de sorte que `quantité_exploitable = 0` (sans objet pour les stocks en M1, décision τ-01). Si ce réactif est indispensable, alors **ξ = 0** pour la réaction : aucun gain énergétique, **aucune** consommation de réactifs, **aucune** production de produits liée à cette réaction.

**Cas 2 — Réactif présent en quantité positive mais limitante**  
`quantité_exploitable > 0` mais insuffisante pour atteindre l'avancement maximal théorique (débit ou autres réactifs). La réaction **progresse partiellement** :  
ξ = min(limite_debit, min_s (quantité_exploitable_s / coefficient_s)).  
Consommations, productions et attribution énergétique (`E_récupérée`, `E_dissipée`) sont **proportionnelles à ξ**. Les règles d'allocation concurrentielle (§9.3) s'appliquent sur ces quantités exploitables.

**Cas 3 — Réactifs disponibles en quantité suffisante**  
Tous les réactifs ont une `quantité_exploitable` permettant d'atteindre la limite de débit (ou un autre réactif devient limitant au même niveau). La réaction progresse jusqu'à ξ = limite_debit (sous réserve de l'allocation concurrentielle §9.3).

La **quantité exploitable** d'un réactif est la quantité retenue pour les calculs d'avancement après application des tolérances numériques du domaine (§9.3) ; elle est distincte de la quantité réelle comptable (voir §9.3).

**Réactions concurrentes d'un même organisme :**
- Toutes les réactions de la configuration métabolique d'un organisme sont **candidates** à chaque cycle.
- Une réaction est réalisable si ses réactifs ont une quantité exploitable permettant ξ > 0 et si `limite_debit > 0`.
- Chaque réaction candidate est évaluée **une seule fois** par cycle.
- Toutes les demandes (tous organismes, toutes réactions) sont calculées sur le **même état initial** des ressources (§11.1).
- Les réactions d'un même organisme qui consomment une même substance **entrent en concurrence** pour cette substance, au même titre que des réactions d'organismes distincts.
- L'allocation proportionnelle de §9.3 s'applique sans distinction d'organisme d'origine.
- **Aucune priorité** biologique, fonctionnelle ou configurable entre réactions n'est introduite en M1.
- Si une réaction n'est pas réalisée (ξ = 0), elle ne produit ni consommation, ni produit, ni gain énergétique.

### 5.3 Conditions de fonctionnement

Il faut distinguer **capacité future du modèle** et **fonctionnalité active en M1** :
- **Capacité future (non implémentée en M1)** : des conditions génériques pourraient exprimer la présence minimale d'une substance non consommée (`quantité_disponible(substance_id) ≥ seuil`), ou des plages de température et de pH. **Aucun de ces mécanismes génériques (substance non consommée, température, pH) n'est évalué ni implémenté en M1.**
- **Fonctionnalité active en M1** : la seule condition évaluée est la **présence des réactifs consommés en quantité suffisante**. Une réaction dont un réactif manque n'est simplement pas réalisée (ξ = 0) : l'organisme ne récupère pas l'énergie associée. **Aucun mécanisme universel de pénalité ou de compteur de privation n'est introduit** : les conséquences découlent du bilan énergétique (perte des gains, dépenses qui continuent, épuisement éventuel des réserves).
- **Règle de configuration M1** : la liste `conditions` d'une réaction **doit être vide**. Une liste non vide est rejetée à la validation de configuration, afin d'éviter toute fausse impression de fonctionnalité active.
- **`delta_g_conditions`** (métadonnée) n'est pas une condition de fonctionnement : elle documente uniquement le contexte scientifique d'une valeur \(\Delta G\) conditionnelle et n'est pas évaluée en M1.

### 5.4 Ce que le modèle de réaction n'est pas

- Ce n'est pas un moteur chimique complet : pas de simulation atomistique, pas d'équilibre chimique dynamique, pas de cinétique chimique.
- Ce n'est pas un réseau métabolique : les réactions sont indépendantes ; les produits d'une réaction peuvent servir de réactifs à une autre réaction (au cycle suivant), mais M1 ne gère pas de chaînes complexes au sein d'un même cycle (voir §12).
- Ce n'est pas une source d'énergie universelle : une substance consommée par une réaction qui libère peu ou pas d'énergie ne fournit pas d'énergie ; une réaction endergonique (qui consomme de l'énergie) n'est pas représentable comme source d'énergie en M1 et n'est pas nécessaire pour le périmètre.

## 6. Modèle énergétique

### 6.1 Principe

L'énergie récupérée par l'organisme provient exclusivement des réactions métaboliques réalisées. Il n'existe pas de conversion générique de matière en énergie. La **comptabilité énergétique du simulateur** (gains et dépenses calculés selon les paramètres configurés) doit être distinguée de la **conservation thermodynamique physique**, qui n'est pas garantie par M1 faute de modèle reliant les variations d'énergie libre des réactions aux UE.

### 6.2 Bilan énergétique par cycle

Pour un organisme vivant, chaque cycle :


```

E_récupérée = Σ (ξ_r × energie_attribuee_par_UR_r × fraction_recuperee_r)   pour chaque réaction r réalisée

E_dépensée = E_maintenance + E_déplacement
E_maintenance = maintenance_cost_per_second × Δt
E_déplacement = movement_cost × distance_réelle

réserves_finales = clamp(réserves_initiales + E_récupérée − E_dépensée, 0, reserves_max)

```

Le clamp est appliqué **une seule fois**, sur le solde net du cycle (voir §6.5). L'énergie récupérée au-delà de `reserves_max` est dissipée (simplification explicite).

### 6.3 Contraintes dimensionnelles

- ξ s'exprime en unités de réaction (UR) ; coefficient en UQS/UR ; `energie_attribuee_par_UR` en UE/UR ; `fraction_recuperee` est sans dimension ; `E_récupérée` en UE.
- `delta_g_reaction` est un champ de référence exprimé en kJ/mol (par **mole de réaction telle qu'écrite**, sans correspondance automatique avec une UR abstraite) ; il n'est PAS directement utilisé dans les calculs du simulateur en M1 (pas de conversion UE ↔ kJ/mol définie).
- `maintenance_cost_per_second` en UE/s ; Δt en s ; `E_maintenance` en UE.
- `movement_cost` en UE/m ; `distance_réelle` en m ; `E_déplacement` en UE.
- Les réserves sont en UE.

### 6.4 Règles de conservation

- **Énergie (comptabilité du simulateur)** — distinction des origines des UE :
  - **Initialisation** : les réserves d'un organisme à la création sont fixées à `reserves_initiales` (paramètre de configuration, §15.1). Ce n'est **pas** un gain de réaction.
  - **Gains durant la simulation** : les UE **créditées** aux réserves après la création proviennent exclusivement de `E_récupérée` issue des réactions réalisées (`energie_attribuee_par_UR × ξ × fraction_recuperee`). Le moteur ne crée pas d'UE de gain en dehors de ces réactions.
  - **Dépenses** : maintenance et déplacement soustraient des UE des réserves.
  - **Dissipation** : fraction non récupérée des réactions, et surplus au-delà de `reserves_max` (clamp), non stockés.
  - Cette comptabilité ne démontre pas la conservation thermodynamique physique : aucune correspondance quantitative UE ↔ kJ/mol n'est définie en M1.
- **Matière** : voir §7.

### 6.5 Limites des réserves

La convention unique du bilan des réserves est appliquée une seule fois par cycle, dans l'ordre suivant :

1. Calculer `E_récupérée` (§6.2) ;
2. Calculer `E_dépensée` (§6.2) ;
3. Appliquer le bilan net : `réserves_int = réserves_initiales + E_récupérée − E_dépensée` ;
4. Bornage unique : `réserves_finales = clamp(réserves_int, 0, reserves_max)` ;
5. Déterminer la mortalité (§8.2) : si `réserves_finales ≤ 0`, l'organisme meurt.

L'énergie dépassant la capacité de stockage (`réserves_int > reserves_max`) est dissipée ; cette simplification est explicitement identifiée. Les réserves ne peuvent pas devenir négatives.

### 6.6 Précisions sur les termes énergétiques (Correction B)

#### 6.6.1 Énergie attribuée par unité de réaction (`energie_attribuee_par_UR`)

`energie_attribuee_par_UR` (anciennement `energie_libre`) représente une quantité d'énergie abstraite attribuée à une unité de réaction (ξ = 1) dans le modèle de simulation, exprimée en UE/UR.

**Convention scientifique** : la variation d'énergie libre de Gibbs suit la convention usuelle `ΔG < 0` pour une réaction exergonique, `ΔG > 0` pour une réaction endergonique et `ΔG = 0` à l'équilibre. Il faut distinguer \(\Delta G^{\circ\prime}\) (valeur standard biochimique) de \(\Delta G\) dans les conditions réelles via \(\Delta G = \Delta G^{\circ\prime} + RT\ln Q'\).

`delta_g_reaction` est une grandeur de **référence scientifique** (en kJ/mol), purement métadonnée :
- si `delta_g_type = STANDARD_BIOCHEMICAL`, la valeur est un \(\Delta G^{\circ\prime}\) et **ne détermine pas** le caractère exergonique ou endergonique dans les conditions réelles ;
- si `delta_g_type = CONDITIONAL`, la valeur est un \(\Delta G\) associé à des conditions documentées et peut servir de contrôle de cohérence de configuration uniquement pour ces conditions.

`delta_g_reaction` **ne pilote pas** le moteur énergétique M1. Le champ `energie_attribuee_par_UR` (paramètre abstrait du moteur, en UE/UR, `≥ 0`) est défini par configuration, indépendamment de `delta_g_reaction` sur le plan numérique, tout en respectant les règles de cohérence de §5.1.1 lorsqu'une valeur conditionnelle applicable est renseignée. Seules les valeurs `≥ 0` sont admises ; les valeurs négatives sont rejetées (voir §6.6.3).

**Unité et conversion** : `energie_attribuee_par_UR` est exprimée en UE/UR. La variation d'énergie libre de Gibbs standard ΔG°' est exprimée en kJ/mol en référence scientifique (valeur de littérature à vérifier, citée à titre indicatif). **M1 ne définit pas de conversion entre UE et kJ/mol** ; une éventuelle calibration quantitative relève d'une évolution ultérieure hors périmètre M1.

#### 6.6.2 Fraction récupérée (`fraction_recuperee`)

`fraction_recuperee` représente le rendement de capture d'énergie de la réaction par l'organisme. Elle est propre à chaque réaction et dépend du mécanisme métabolique.

- **Statut** : paramètre de simulation à calibrer. La plage 0,5–1,0 mentionnée en V2.3 est une estimation pour le développement initial, **pas une vérité biologique générale**.
- **Limites** : ne doit pas être présentée comme une constante universelle. Les rendements cités dans la littérature sont des estimations ; ils ne doivent pas servir à déduire une valeur universelle de `fraction_recuperee`. En M1, cette valeur est fixée par configuration et non calculée dynamiquement.
- **Unité** : sans dimension.

#### 6.6.3 Réactions endergoniques, à l'équilibre et couplées

Le modèle M1 **limite** le périmètre énergétique aux réactions configurées avec `energie_attribuee_par_UR ≥ 0`.

- `energie_attribuee_par_UR > 0` : énergie abstraite attribuée positive (peut créditer les réserves si `fraction_recuperee > 0`).
- `energie_attribuee_par_UR = 0` : aucune énergie abstraite attribuée ; pas de gain ni de dissipation dans le modèle pour cette réaction.
- `energie_attribuee_par_UR < 0` : **invalide**, configuration rejetée (éviterait une dissipation négative dans `E_dissipée = ξ × energie_attribuee_par_UR × (1 − fraction_recuperee)`).
- Le signe de `delta_g_reaction` (métadonnée de référence) est contrôlé uniquement lorsque `delta_g_type = CONDITIONAL` et que les conditions documentées sont applicables (§5.1.1). Il n'entre **pas** dans le calcul de l'énergie abstraite et un \(\Delta G^{\circ\prime}\) positif n'entraîne pas de rejet.
- Les réactions endergoniques, à l'équilibre et les couplages réactionnels **ne sont pas modélisés comme sources d'énergie en M1**.

#### 6.6.4 Flux énergétiques détaillés

Le bilan énergétique distingue explicitement cinq flux :

1. **Énergie associée aux réactions** : Σ (ξ_r × energie_attribuee_par_UR_r)
2. **Énergie récupérée (stockée)** : Σ (ξ_r × energie_attribuee_par_UR_r × fraction_recuperee_r) — s'ajoute aux réserves
3. **Énergie dissipée par la réaction** : Σ (ξ_r × energie_attribuee_par_UR_r × (1 − fraction_recuperee_r)) — dissipée et non suivie par le modèle
4. **Énergie de maintenance** : maintenance_cost_per_second × Δt — soustraite des réserves
5. **Énergie de déplacement** : movement_cost × distance_réelle — soustraite des réserves

La matière et l'énergie restent deux comptabilités distinctes. Aucune conversion matière↔énergie n'est effectuée hors des réactions.

## 7. Conservation de la matière

### 7.1 Ce que M1 garantit : conservation comptable

Pour chaque réaction réalisée avec une quantité ξ :

- les réactifs sont retirés de l'environnement en quantités exactes ξ × coefficient ;
- les produits sont ajoutés à l'environnement en quantités exactes ξ × coefficient.

Le moteur garantit que les quantités consommées et produites correspondent exactement aux coefficients configurés. La conservation physique de la matière dépend de l'exactitude de la configuration stœchiométrique et de l'équilibrage des réactions. Elle n'est pas vérifiée automatiquement par le moteur.

**Limite** : le moteur garantit la conservation **comptable** selon les coefficients fournis. Il ne garantit pas la **conservation atomique** stricte.

### 7.2 Ce que M1 ne garantit pas : conservation atomique

M1 ne représente pas la composition moléculaire ou atomique réelle des substances. Une « substance » est un identifiant avec une quantité ; l'équilibrage des équations repose sur les coefficients stœchiométriques configurés, qui doivent être corrects dans la configuration (vérifiés par les tests de validation scientifique, §14). Le moteur ne peut pas vérifier lui-même qu'une configuration est chimiquement correcte : il applique les coefficients fournis.

### 7.3 Détection des erreurs de configuration

Une réaction mal configurée (coefficients non équilibrés) n'est pas automatiquement garantie comme valide par le moteur. La responsabilité de l'équilibrage chimique relève de la **configuration des réactions** (et de la validation préalable des configurations). Les tests de validation scientifique (§14) vérifient que des réactions terrestres documentées peuvent être représentées avec leurs équations équilibrées réelles.

**Exemple de configuration inacceptable** : une réaction définie avec des coefficients qui ne respectent pas la conservation atomique (ex : « H2 → O » sans justification) ne doit pas être acceptée dans la configuration de validation.

**Exemple de configuration valable** : `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O` (coefficients 1, 6, 6, 6) respecte la conservation atomique pour C, H, O.

### 7.4 Bilan matière de l'organisme

L'organisme ne stocke pas de matière (pas de biomasse, pas de composition interne). La croissance, la division, la biosynthèse ne sont pas modélisées.

## 8. Conditions environnementales et mortalité

### 8.1 Suppression des règles universelles

La V2.4.1 supprime tout mécanisme universel basé sur :
- un seuil d'oxygène (`seuil_oxygène_min`) ;
- un état d'asphyxie (`mode = "asphyxie"`, `asphyxia_counter`) ;
- un compteur de privation avec seuil de mortalité (`seuil_mortalité_par_asphyxie`).

L'oxygène redevient une **substance environnementale parmi d'autres**. Il intervient dans une réaction si et seulement si cette réaction est configurée pour le consommer (par exemple, la respiration aérobie). Si l'oxygène vient à manquer, la réaction concernée n'est plus réalisée et l'organisme ne récupère plus l'énergie associée.

### 8.2 Mécanisme de mortalité (simplification de simulation)

**Mortalité énergétique** : si `réserves ≤ 0` après le bilan énergétique du cycle, l'organisme meurt (`alive = false`). C'est l'unique mécanisme de mortalité en M1. Il couvre naturellement tous les cas de privation : si aucune réaction n'est réalisable (quelle que soit la substance manquante), `E_récupérée = 0`, les dépenses continuent, et les réserves s'épuisent.

**Priorité entre gains et dépenses** : les gains et les dépenses sont calculés dans un ordre fixe (`E_récupérée`, puis `E_maintenance` et `E_déplacement`), mais ils sont appliqués **en une seule opération nette** : `réserves_finales = clamp(réserves + E_récupérée − E_dépensée, 0, reserves_max)`, une seule fois par cycle (§6.5). Le plafonnement n'est jamais appliqué entre les gains et les dépenses : le solde net est calculé en premier, borné une seule fois ensuite.

**Comportement post-mortem** : un organisme décédé conserve son `id` et son état final ; il n'est plus traité dans les cycles suivants ; ses substances ne sont plus prélevées ; il n'y a pas de décomposition ni de restitution de biomasse en M1.

**Important** : ce mécanisme de mortalité est une **simplification de simulation**, pas une description exhaustive des causes de mortalité biologique.

### 8.3 Privation d'une substance

Une réaction dont un réactif manque n'est pas réalisée. Il n'y a ni pénalité immédiate ni compteur : la seule conséquence est l'absence de gain énergétique, qui entraîne l'érosion des réserves puis éventuellement la mort énergétique.

### 8.4 Conséquence sur les tests

Les anciens tests « oxygène suffisant », « asphyxie » et « récupération après asphyxie » sont remplacés par des tests de réaction réalisable / non réalisable selon la disponibilité des réactifs (§13, §14).

## 9. Environnement et gestion des ressources

### 9.0 Représentation numérique (contrat M1)

Ce paragraphe définit les règles numériques communes à tout le document. Il porte les décisions D1 à D5 et les arbitrages A1 à A5 de la synchronisation M1. Il ne modifie aucune formule biologique.

- **Type numérique** : `float` désigne un nombre float64 (IEEE 754 binary64). Toute grandeur `float` de ce document est float64.
- **Structure vectorielle** : positions, directions, `world_min`, `world_max` et `grid_origin` sont représentées par une structure dédiée `Vec3d` (composantes `x`, `y`, `z` de type `float`). « `Vec3d` » est un nom de travail. Le type `Vector3` de Godot (float32) **n'est pas** la représentation de référence. Les entiers (`grid_dims`) restent en `Vector3i`.
- **Opérations** : produit scalaire, distance, normalisation et clamp composante par composante doivent être réimplémentés sur `Vec3d` en float64, avec tests. Ils n'utilisent pas `Vector3`. Cette exigence n'est pas encore satisfaite par le code.
- **Opérations autorisées** : arithmétique IEEE 754 (`+ − × ÷`), comparaisons, `floor`, `clamp`, racine carrée (`sqrt`). Les fonctions transcendantes (`sin`, `cos`, `exp`, `log`) ne sont pas utilisées pour la génération de directions déterministes en M1 (A5).
- **Frontières avec Godot** : toute conversion vers `Vector3` ou un autre type natif (rendu, API de physique, `Transform3D`, export) est explicite, localisée à la frontière d'intégration et à sens unique, depuis la valeur de référence float64. Elle ne remplace jamais la valeur de référence. Une valeur relue depuis un type natif n'est pas une source de vérité.
- **Couverture géométrique (D4)** : la comparaison de couverture porte sur les valeurs float64 effectivement représentées après conversion des paramètres de configuration. Aucune tolérance géométrique implicite n'est appliquée. Les tolérances des autres domaines (§9.3, §10) restent distinctes.
- **Entrées décimales** : la règle normative est définie en 02 §6.1 et n'est pas redéfinie ici (15 chiffres significatifs maximum pour une saisie décimale directe ; expressions de littéraux conformes et résultats de calcul float64 autorisés ; restauration exacte en hexadécimal, 02 §8.3). Exemple non normatif : le pas de temps par défaut s'écrit `1.0 / 30.0` s ; sa valeur float64 de référence n'est pas modifiée.
- **Persistance** : les valeurs float64 autoritaires sont persistées en hexadécimal binary64 (02 §8.3). Une représentation décimale n'est jamais autoritaire.
- **Reproductibilité** : IEEE 754 spécifie les opérations arithmétiques de base et `sqrt` avec arrondi correct. Cette spécification ne suffit pas, à elle seule, à démontrer des résultats identiques d'une plateforme à l'autre : la contraction FMA (fusion `a × b + c`) et la compilation peuvent modifier les résultats, et ce point est **à vérifier**. Les fonctions transcendantes ne sont pas utilisées pour les directions (A5). Aucune reproductibilité multiplateforme n'est garantie à ce stade.
- **Statut** : contrat cible, documentaire. Il n'est pas implémenté. Le code actuel (Implémentation 03, `Vector3` float32) n'est pas encore migré.

### 9.1 Modèle environnemental minimal

L'environnement fournit, dans chaque **cellule discrète** de l'espace aquatique, un ensemble de quantités disponibles par substance : `get_local_substance(cellule, substance_id) -> quantité_disponible`.

**Modèle spatial retenu pour M1 : grille discrète régulière** (confirmé).

- L'espace aquatique est un **pavé droit borné** de dimensions finies, défini par `world_min` et `world_max` (`Vec3d`, float64, §9.0), avec `world_min < world_max` composante par composante. Toutes les coordonnées sont finies (non NaN, non ±∞).
- Ce volume est subdivisé en une grille 3D régulière de cellules cubiques.
- Paramètres de la grille :
  - `grid_origin` (`Vec3d`) : coin d'origine de la grille. **Contrainte M1 (arbitrage A3)** : `grid_origin == world_min`, égalité stricte des trois composantes en float64, sans tolérance géométrique implicite. La relation `grid_origin ≤ world_min` n'est plus admise.
  - `cell_size` (float, `> 0`, fini) : taille de côté en mètres ;
  - `grid_dims` (Vector3i) : nombre de cellules par axe (`≥ 1` par composante), tel que `grid_origin + grid_dims * cell_size ≥ world_max` composante par composante (couverture supérieure garantie).
- **Contrôles de validité de configuration (environnement)** :
  - `world_min`, `world_max`, `grid_origin`, `cell_size` finis et non NaN ;
  - `world_min < world_max` composante par composante ;
  - `grid_origin == world_min` (égalité stricte, trois composantes float64) ;
  - `cell_size > 0` ;
  - `grid_dims ≥ 1` par axe ;
  - `grid_origin + grid_dims * cell_size ≥ world_max` composante par composante, comparaison stricte sur les valeurs float64 représentées, sans epsilon (D4) ;
  - **Débordements intermédiaires** : les résultats de `grid_dims * cell_size` et de `grid_origin + grid_dims * cell_size` doivent rester **finis** sur chaque composante. Toute opération produisant `NaN` ou ±∞ entraîne le **rejet** de la configuration de l'environnement **avant** le début de la simulation.
- Chaque position `p` (`Vec3d`, float64) **valide** (après clamp aux bornes du monde, §10.3) appartient à une cellule d'indice :
  ```
  cell_index(p) = clamp( floor((p − grid_origin) / cell_size) , 0, grid_dims − 1 )
  ```
  composante par composante. L'indice est **toujours borné** à `[0, grid_dims−1]`, de sorte qu'une position située exactement sur `world_max` (après clamp) est affectée à la dernière cellule valide et non à une cellule hors volume.
- Les bornes des cellules sont des intervalles semi-ouverts : `[grid_origin + k·cell_size, grid_origin + (k+1)·cell_size[` pour `k ∈ [0, grid_dims−1[`, la dernière cellule absorbant la limite supérieure.
- Chaque cellule maintient un dictionnaire `{substance_id: quantité_disponible}` (quantités en UQS, §4.2).
- **Sémantique de `get_local_substance(cellule, substance_id)`** :
  - **Cas A — Substance déclarée et présente** comme clé dans le dictionnaire de la cellule : retourner sa quantité disponible. La quantité doit être **finie et ≥ 0**.
  - **Cas B — Substance déclarée dans le registre mais absente** du dictionnaire de cette cellule : retourner **0 UQS**. Ce n'est **pas** une erreur de configuration ; la réaction qui en a besoin ne peut simplement pas être réalisée (ξ = 0 pour manque de réactif). L'absence d'une substance dans une cellule ne doit **jamais** être confondue avec une référence à une substance inexistante (Cas C).
  - **Cas C — Substance inconnue du registre** : référence **invalide** ; la configuration est **rejetée** (ou l'erreur signalée explicitement) **avant exécution**. Une substance inconnue n'est **jamais** assimilée à une substance simplement absente du stock local.

- **Stocks invalides : initialisation vs exécution**

  **A. Initialisation / validation de configuration** (avant simulation) :
  - quantité initiale finie et ≥ 0 → acceptée ;
  - quantité négative → **rejet de configuration** ;
  - quantité `NaN` ou ±∞ → **rejet de configuration** ;
  - substance inconnue du registre → **rejet de configuration**.

  **B. Exécution de la simulation** (après chaque mise à jour des stocks) :
  - les quantités doivent rester **finies et ≥ 0** ;
  - une quantité négative ou non finie constitue une **violation d'invariant du moteur** ;
  - cette violation doit être **signalée explicitement** ;
  - elle ne doit **jamais** être corrigée silencieusement (ni clamp à zéro, ni autre valeur de substitution) ;
  - les erreurs d'arrondi **ne justifient pas** la disparition d'une quantité négative par correction automatique ;
  - la politique de tolérance numérique (§9.3) **ne remplace jamais** la validation des invariants.
- La position d'un organisme reste une coordonnée continue (`Vec3d`, float64) ; seul l'accès aux substances est discretisé via la cellule contenant la position de début de cycle.
- Deux organismes dans la même cellule partagent exactement le même stock de substances. Deux organismes dans des cellules différentes n'y accèdent pas directement (pas de diffusion, pas de gradient, pas de chimiotaxie en M1).
- Les quantités consommées sont retirées de la cellule de la position de début de cycle ; les produits y sont ajoutés mais marqués indisponibles pour le cycle en cours (disponibles au cycle suivant, §9.4).

**Statut de la grille (trois niveaux distincts)** :
1. **Spécification opérationnelle** : le modèle de grille 3D régulière est **entièrement spécifié** ci-dessus (indices, bornes, couverture, débordements, sémantique des stocks).
2. **Décision de scénario** : confirmée l'utilisation de cette grille (vs alternative « zone = position exacte, sans partage »). Ce n'est pas une lacune de spécification.
3. **Implémentation** : **non réalisée** dans le cadre de ce document de conception.

Les paramètres `world_min`, `world_max`, `grid_origin`, `cell_size` et `grid_dims` doivent être explicitement définis dans la configuration de scénario lorsque la grille est retenue.

### 9.2 Zones locales et accès concurrent

**Définition de la zone locale** : en M1, la zone locale d'un organisme est définie par la **cellule de la grille discrète** contenant sa position de début de cycle (§11). Deux organismes partagent exactement le même stock local **s'ils se trouvent dans la même cellule de la grille**.

**Réponses explicites aux questions de définition** :

1. **Deux organismes dans la même cellule partagent-ils exactement le même stock ?** Oui.
2. **Deux organismes dans des cellules différentes peuvent-ils partager un stock ?** Non en M1.
3. **Comment déterminer si deux positions appartiennent à la même cellule ?** Par l'indice `cellule(p)` calculé ci-dessus.
4. **Comment gérer les quantités disponibles par substance dans une cellule ?** Dictionnaire `{substance_id: quantité_disponible}` ; produits indisponibles jusqu'au cycle suivant (§9.4).
5. **Comment éviter qu'une même quantité soit comptabilisée plusieurs fois ?** Calcul des demandes sur l'état initial, allocation simultanée (§9.3), mise à jour unique en fin d'étape.
6. **Comment garantir la stabilité vis-à-vis de l'ordre d'itération ?** Ordre canonique imposé (ID croissant, `reaction_id` croissant) et calcul sur l'état initial.

### 9.3 Allocation concurrentielle avec stœchiométrie (Correction A)

#### Solution : allocation sur la quantité de réaction (ξ)

Pour chaque substance `s` dans une zone locale, à chaque cycle :

**Étape 1 — Calcul des quantités de réaction réalisables par organisme**

`ξ_max_i,r = min(limite_debit_i,r, min sur tous les réactifs s' de r de (quantité_exploitable_i,s' / coefficient_r,s'))`

où `quantité_exploitable` est dérivée de la quantité réelle comptable après application des tolérances numériques du domaine (§9.3).

**Étape 2 — Demandes de réactifs**

`demande_i,r,s = ξ_max_i,r × coefficient_r,s`

**Étape 3 — Comparaison par substance**

- `D_s = Σ demande_i,r,s` sur tous les organismes et toutes les réactions nécessitant `s`
- `Q_s = quantité_exploitable de s dans la zone` (après tolérances ; la quantité réelle comptable n'est diminuée que par les consommations effectives ξ > 0)

**Étape 4 — Allocation proportionnelle des quantités de réaction**

- Si `D_s == 0` (aucune demande positive pour `s`) : `f_s = 0`, sans aucun calcul de division ; `ξ_alloué_i,r,s = 0`.
- En M1 (décision τ = 0), toute demande positive `D_s > 0` est **exploitable, même très petite** : aucune tolérance ni seuil n'annule une demande positive. `D_s == 0` est une égalité exacte, sans tolérance (05 §6.3).
- Si `0 < D_s ≤ Q_s` : chaque organisme obtient sa demande complète (`ξ_alloué_i,r,s = ξ_max_i,r`).
- Si `D_s > Q_s` : `f_s = Q_s / D_s` et `ξ_alloué_i,r,s = ξ_max_i,r × f_s`.

**Étape 5 — Résolution des réactifs limitants**

`ξ_effectif_i,r = min sur tous les réactifs s de r de (ξ_alloué_i,r,s)`

**Étape 6 — Abandon de la notion de « reliquat restitué »**

`Q_final(s) = Q_initial(s) − C(s) + P(s)`

**Étape 7 — Mise à jour finale (débit réel uniquement)**

Débit unique sur `ξ_effectif_i,r` ; produits marqués indisponibles pour le cycle en cours.

**Limite assumée (non-optimalité)** : cette allocation est conservatrice et ne garantit pas l'utilisation maximale possible des ressources disponibles au sein d'un même cycle. Les quantités non consommées restent dans le stock et sont disponibles au cycle suivant.

**Recalage numérique des facteurs (correction explicite, non tolérance ; décisions M-B.1 et M-B.2).** En arithmétique float64, le calcul des étapes 3 à 5 peut produire une consommation `C_total(s) = Σ ξ_effectif × coefficient` supérieure de quelques unités d'arrondi à `Q_s`, alors que la quantité exacte satisfait `C_total(s) ≤ Q_s`. L'implémentation applique alors un recalage déterministe :
1. seuls les facteurs `f_s` des substances pour lesquelles `C_total(s) > Q_s` sont réduits, par un pas multiplicatif fixe, **sans jamais être augmentés** ;
2. les avancements effectifs et les consommations sont **entièrement recalculés** à partir des facteurs corrigés ; la consommation finale n'est jamais corrigée directement ;
3. le recalage est répété jusqu'à ce que tous les couples respectent `C_total(s) ≤ Q_s` exactement, dans une **borne de passes** dérivée du nombre de demandes concurrentes sur chaque substance (05 §6.5). Cette borne est une **limite opérationnelle d'arrêt** : elle n'est pas une preuve générale de convergence ;
4. le recalage **n'est pas une tolérance** : aucun seuil n'est introduit, et une consommation supérieure au stock n'est jamais acceptée ;
5. le recalage **ne modifie pas les stocks** ; il n'agit que sur les avancements et consommations calculés, avant la mise à jour unique de la phase réactionnelle ;
6. si la borne est atteinte sans que `C_total(s) ≤ Q_s` soit établi, le calcul **échoue** (erreur `INVARIANT_VIOLATION`) : aucun succès non vérifié n'est produit.

#### Ordre de calcul, absence de priorité et arithmétique flottante

Les organismes sont triés par `id` croissant et les réactions par `reaction_id` afin d'imposer un **ordre canonique de traitement** uniquement. Ce tri :
- stabilise l'accumulation en arithmétique flottante (l'addition n'étant pas strictement associative) ;
- **ne confère aucune priorité biologique ni avantage d'allocation** à une réaction ou à un organisme ;
- ne dépend pas de l'ordre d'enregistrement des réactions dans la configuration : après tri canonique, les résultats doivent être identiques (sous tolérances documentées).

Toutes les réactions candidates (y compris plusieurs réactions du même organisme) participent à la **même phase globale** de calcul des demandes, établies **avant** la résolution concurrentielle. L'allocation repose exclusivement sur les quantités exploitables, les coefficients stœchiométriques et les limites de débit.

**Décision τ-01 (2026-12-30, ADR-0002)** : en M1, `τ = 0` pour les stocks UQS. Toute quantité strictement positive, finie et valide est exploitable ; un stock nul donne une quantité exploitable nulle ; un stock négatif est une violation d'invariant, jamais corrigée silencieusement. **La neutralisation des petites quantités positives est désactivée en M1** : les règles de neutralisation qui suivent, le cas « neutralisation totale » de T-07 et les cas de T-14 sous le seuil ne s'appliquent qu'à un éventuel seuil `τ > 0` futur, non décidé. Aucune quantité positive n'est supprimée ou ignorée par un seuil. Cette décision ne fixe ni les tolérances des bilans matière et énergie, ni `ε_dir`, ni les règles de dépassement dus aux arrondis.

**Politique de tolérance numérique (exigence d'implémentation)** :

Les grandeurs du modèle possèdent des unités et des ordres de grandeur différents (UQS, UE, mètres, directions sans dimension). Une tolérance absolue unique n'est **pas** appropriée.

L'implémentation **doit** documenter une **politique de tolérances par domaine**, comprenant :
- une tolérance **absolue** adaptée à chaque domaine numérique (quantités UQS, réserves UE, distances m, etc.) ;
- une tolérance **relative** lorsque cela est pertinent (comparaisons de bilans, allocations) ;
- une tolérance **spécifique** pour la normalité des directions (`|‖d‖ − 1| ≤ ε_dir`) ;
- les règles de comparaison des quantités proches de zéro (`D_s ≈ 0`, stocks nuls) ;
- les règles de contrôle des bilans matière et énergie ;
- le traitement des **petites valeurs positives** (traçabilité et conservation comptable) :

  **Définitions :**
  - **Quantité réelle comptable** : quantité effectivement présente dans l'état de référence du stock (dictionnaire de la cellule).
  - **Quantité exploitable** : quantité retenue par les algorithmes d'avancement et d'allocation **après** application des tolérances numériques du domaine.
  - **Quantité neutralisée** : portion de la quantité réelle qui n'est **pas** prise en compte dans les calculs (ξ, demandes) en raison de la règle de tolérance.
  - **Écart numérique** : différence induite par cette neutralisation ; doit rester **traçable** dans les bilans.

  **Règle de conservation :**
  - La neutralisation numérique d'une petite quantité positive **ne doit pas** entraîner sa suppression silencieuse de l'état comptable de référence. La quantité réelle **reste conservée** dans le stock comptable.
  - Les calculs d'avancement (§5.2) et d'allocation (§9.3) utilisent exclusivement la **quantité exploitable**, pas la quantité réelle brute.
  - Une quantité neutralisée **n'est pas consommée** comme si elle était exploitable (elle ne contribue pas à ξ).
  - Une même quantité neutralisée ne doit **pas** être comptabilisée deux fois : une fois comme encore « disponible pour réaction » et une fois dans les écarts. Elle apparaît dans le stock comptable et, le cas échéant, dans la trace d'état de neutralisation — pas dans les consommations de réaction.
  - Les calculs ultérieurs (cycles suivants) repartent de la **quantité réelle comptable** mise à jour uniquement par les consommations/productions effectives (ξ > 0) ; la neutralisation est réévaluée à chaque cycle sur l'état courant.

  **Quantité neutralisée vs écart numérique cumulé (multi-cycles) :**
  - Une **quantité neutralisée** est un **état observable du stock** à un instant donné : la matière est toujours présente, mais momentanément non exploitable. Ce n'est **ni** une consommation **ni** une perte de matière.
  - Si la même quantité réelle reste sous le seuil pendant N cycles, elle est **constatée** comme neutralisée à chaque cycle, mais elle **ne doit pas** être additionnée N fois comme N pertes. Le stock comptable conserve **une seule** fois cette quantité.
  - Un **écart numérique cumulé** ne doit être enregistré que lorsqu'une **opération numérique** produit effectivement un écart de comptabilité (arrondi, agrégation, etc.), de façon distincte de la simple observation « stock encore sous le seuil ».
  - Les **bilans matière** utilisent les stocks comptables réels, les consommations et les productions effectives (ξ > 0). La neutralisation répétée d'une même quantité n'altère pas ces bilans.
  - Les tests (T-14) doivent vérifier qu'une quantité neutralisée pendant plusieurs cycles n'est comptabilisée qu'**une seule fois** dans le stock et ne génère **pas** artificiellement un cumul de pertes.

  - Le seuil est **documenté pour chaque domaine** ; aucune valeur arbitraire n'est fixée dans ce document.
  - Traiter une petite valeur positive comme non exploitable est une **règle numérique explicite**, jamais une consommation physique ni une production réelle.
  - L'implémentation doit permettre d'**identifier les quantités neutralisées** (état) et les **écarts numériques d'opération** (s'il y en a) séparément ; les bilans matière et énergie restent contrôlables.
  - Les tests doivent couvrir des valeurs **proches des seuils** définis ;
- le **rejet ou le signalement explicite** des valeurs négatives résultant d'erreurs d'arrondi (jamais converties silencieusement en zéro).

Les tolérances doivent être choisies en fonction des unités et des ordres de grandeur, documentées et couvertes par les tests (cas proches de zéro). Aucun seuil numérique n'est fixé arbitrairement dans ce document de conception. L'égalité bit à bit n'est **pas** garantie. Les tests d'indépendance à l'ordre (T-09) et de reproductibilité utilisent les tolérances applicables au domaine concerné.

**Politique centralisée (exigence d'implémentation)** : les seuils et tolérances d'un même domaine (UQS, UE, distances, directions, etc.) doivent être définis **une seule fois** dans une politique partagée, documentée, et utilisés de façon uniforme par le calcul d'avancement (§5.2), l'allocation (§9.3) et les bilans. Il est interdit que chaque composant invente sa propre tolérance. En particulier, une quantité ne doit pas être traitée comme exploitable par le calcul de réaction puis neutralisée par l'allocateur (ou l'inverse) sous des règles divergentes. La convention pour une quantité **exactement égale** au seuil de neutralisation doit être documentée (inclus ou exclus) et appliquée partout de la même façon.

#### Exemple numérique (recalculé intégralement)

- Réaction : `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O`
- `Q_g = 10`, `Q_o = 24`, organismes A et B (`limite_debit = 10`)
- `ξ_max_A = ξ_max_B = 4`
- `D_g = 8 ≤ 10` (`f_g = 1`) ; `D_o = 48 > 24` (`f_o = 0,5`)
- `ξ_effectif_A = ξ_effectif_B = 2`
- `C_g = 4` → `Q_final(g) = 6` (`6 + 4 = 10`) ; `C_o = 24` → `Q_final(o) = 0` (`0 + 24 = 24`)

### 9.4 Produits des réactions

Les produits générés sont ajoutés à la zone locale et deviennent disponibles **au cycle suivant**.

## 10. Mouvement et locomotion

### 10.1 Paramètres

| Paramètre | Type | Unité | Signification |
|-----------|------|-------|---------------|
| `direction` | `Vec3d` (float64, unitaire, §9.0) | — | Direction actuelle (selon la stratégie RNG retenue). |
| `movement_speed` | float | m/s | Vitesse de déplacement de base (`≥ 0`). |
| `movement_cost` | float | UE / m | Coût énergétique par mètre parcouru (`≥ 0`). |
| `direction_persistence_cycles` | int | cycles | Durée de persistance d'une direction (`≥ 1`). |

### 10.2 Règle de direction

- **Initialisation** : `direction_cycles_remaining = direction_persistence_cycles` à la création. L'origine de la direction initiale (configuration ou RNG) détermine le chemin de validation (Cas A ou Cas B ci-dessous).
- **Deux chemins distincts de validation et normalisation** :

**Cas A — Direction fournie par une configuration** (valeur explicitement renseignée, non générée) :
1. Vérifier que les composantes sont finies.
2. Vérifier que la direction est non nulle.
3. Vérifier que sa norme vaut 1 à la tolérance applicable près (`|‖d‖ − 1| ≤ ε_dir`).
4. Si l'une de ces contraintes échoue : **rejet** de la configuration — aucune correction silencieuse.
5. Si valide : **normalisation** `d ← d / ‖d‖` avant utilisation effective.

**Cas B — Direction produite par le RNG** (vecteur brut issu d'un tirage, stratégie retenue Option 2 §12) :
1. Le mécanisme de génération doit produire un vecteur **fini et non nul**.
2. Si le vecteur généré est nul ou non fini : l'événement est **invalide** et doit être traité explicitement (rejet de l'événement ou signalement d'erreur) — **aucune** direction de remplacement arbitraire, **aucune** normalisation artificielle d'un vecteur nul ou non fini.
3. Si le vecteur est fini et non nul : **normalisation** `d ← d / ‖d‖` avant utilisation effective.
4. La règle de normalité « norme ≈ 1 avant normalisation » du Cas A **ne s'applique pas** au vecteur aléatoire brut : un générateur n'a aucune obligation de produire un vecteur déjà unitaire.

- **Décrémentation** : à chaque cycle, `direction_cycles_remaining -= 1`.
- **Renouvellement** : lorsque `direction_cycles_remaining` atteint 0, une nouvelle direction est obtenue selon la stratégie RNG retenue (Cas B), puis normalisée selon les règles du Cas B.
- **Règle de persistance** : persistance pendant N cycles ; la reproductibilité reste à implémenter et à tester (stratégie Option 2, §12).
- **Important** : cette section ne choisit **aucune** stratégie RNG et ne définit **aucune** méthode mathématique de génération aléatoire définitive.

### 10.3 Déplacement par cycle (ordre conservé de la V2.3)

Toutes les opérations de ce paragraphe sont effectuées en float64 sur `Vec3d` (§9.0).

1. Lire `direction`.
2. `distance_proposée = movement_speed × Δt`.
3. `position_initiale = position`.
4. `position_tentative = position_initiale + direction × distance_proposée`.
5. Limites du monde : bornage dans le volume aquatique → `position_finale` (`position_réelle`).
6. `distance_réelle = longueur(position_finale − position_initiale)`.
7. `E_deplacement = movement_cost × distance_réelle`, facturé une seule fois.

**Comportement aux limites du monde (règle déterministe retenue pour M1)** :

Le volume aquatique est un pavé droit borné (`world_min`, `world_max`). Lorsqu'une position tentative sort du volume :
- la position est **clampée** composante par composante aux bornes du volume (comportement « mur ») ;
- la direction n'est **pas** automatiquement réfléchie ;
- le renouvellement de direction reste régi uniquement par le compteur `direction_cycles_remaining`.

**Conséquence** : si l'organisme est déjà contre un mur et que sa direction pointe vers l'extérieur, `distance_réelle` peut être nulle. Dans ce cas, `E_déplacement = 0`, mais la maintenance continue d'être prélevée. L'organisme peut donc rester immobile contre une limite tout en consommant de l'énergie de maintenance.

Cette règle est simple, déterministe et évite toute ambiguïté d'implémentation. Des comportements alternatifs (réflexion, wrap-around) pourront être introduits ultérieurement si nécessaire.

### 10.4 Limites du modèle de mouvement

Mouvement actif uniquement ; pas de courants, pas de chimiotaxie, pas de gradients en M1.

## 11. Cycle biologique complet

### 11.1 Ordre unique imposé (phases globales simultanées)

**Règle fondamentale de simultanéité** : pour chaque cycle, les demandes de tous les organismes vivants et de toutes leurs réactions sont calculées à partir du même état initial des ressources locales. L'allocation est ensuite résolue globalement pour chaque cellule. Les consommations et productions ne sont appliquées qu'après la résolution complète de cette allocation. Aucun organisme ne peut consommer ses ressources avant que les demandes concurrentes du cycle aient été prises en compte.

Pour chaque cycle (Δt = 1.0 / 30.0 s), organismes vivants triés par ID croissant :

1. **Lecture globale de l'état initial** de tous les organismes vivants.
2. **Lecture globale de l'environnement** à la position de début de cycle (la cellule de début de cycle détermine les ressources utilisées pour les réactions de ce cycle, même si l'organisme se déplace ensuite).
3. **Phase globale — Évaluation des réactions possibles (`ξ_max`)** pour tous les organismes et toutes leurs réactions sur l'état initial.
4. **Phase globale — Calcul des demandes en réactifs** pour tous les organismes et toutes leurs réactions.
5. **Phase globale — Résolution concurrentielle (§9.3)** par cellule, avant toute modification de stock.
6. **Application des consommations et productions** (produits marqués indisponibles jusqu'au cycle suivant). Les gains énergétiques (`E_récupérée`) sont calculés exclusivement à partir des ξ effectivement alloués ; ils ne dépendent pas de l'ordre d'écriture des stocks.
7. Récupération de l'énergie (`E_récupérée`).
8. Calcul de la maintenance (`E_maintenance = maintenance_cost_per_second × Δt`).
9. Calcul et application du déplacement : déterminer `position_finale` après limites du monde et `distance_réelle = longueur(position_finale − position_initiale)` ; mettre à jour `position` (sans réévaluer les réactions du cycle courant).
10. Calcul du coût énergétique du déplacement (`E_déplacement = movement_cost × distance_réelle`).
11. Bilan net des réserves et bornage unique : `réserves_finales = clamp(réserves + E_récupérée − (E_maintenance + E_déplacement), 0, reserves_max)`.
12. Vérification de survie : si `réserves_finales ≤ 0` → `alive = false`.
13. Mise à jour de l'historique : incrémenter `cycles_lived` pour les organismes **vivants au début du cycle** (y compris ceux qui meurent à l'étape 12).
14. Mise à jour des compteurs de direction : décrémenter `direction_cycles_remaining` **uniquement pour les organismes encore vivants** après le bilan énergétique (étape 12). Identifier les organismes dont le compteur atteint 0 (nécessitant un renouvellement de direction).
15. Gestion RNG et application des nouvelles directions (conditionnelle) : pour les organismes identifiés à l'étape 14 comme nécessitant un renouvellement, effectuer les tirages aléatoires nécessaires (selon la stratégie RNG retenue) et appliquer les nouvelles directions. Mettre à jour les identifiants d'événements nécessaires (seed, organism.id, cycle, type d'événement, contexte) et les états RNG uniquement si la stratégie retenue maintient des identifiants d'événements persistants.

### 11.2 Points d'ambiguïté résolus

Consommation avant déplacement (les réactions utilisent toujours la cellule de début de cycle), allocation globalement simultanée avant tout débit, produits disponibles au cycle suivant, pas de chaînage intra-cycle, allocation indépendante de l'ordre canonique, traitement explicite des organismes morts aux étapes 13–15, séparation claire entre identification du besoin de renouvellement (étape 14) et exécution des tirages RNG (étape 15).

## 12. Déterminisme et RNG

### 12.1 Stratégie de génération de nombres pseudo-aléatoires

La stratégie retenue est **Option 2** : génération déterministe par événement sans état supplémentaire. L'identifiant d'un événement aléatoire doit distinguer :
1. la **graine** de simulation ;
2. l'**organisme** (`organisme.id`) ;
3. le **cycle** courant (numéro de cycle absolu ou `cycles_lived` au début du cycle) ;
4. le **type d'événement** (ex. : renouvellement de direction) ;
5. un **indice ou contexte** lorsque plusieurs événements du même type peuvent survenir pour le même organisme dans le même cycle.

L'identifiant est le **tuplet** `(seed, organism.id, cycle, event_type, context_index)`. La notation « + » de la version précédente désignait une juxtaposition de champs, non une somme arithmétique : une somme de ces entiers peut produire la même valeur pour deux événements différents. Un identifiant réduit à `(seed, organism.id)` est insuffisant.

### 12.2 Restauration de l'état RNG

La restauration directe d'un état courant ne s'applique pas car la stratégie retenue (Option 2) ne maintient pas d'état entre les tirages. La reproductibilité est assurée par la sérialisation des identifiants d'événements (seed, id, cycle, type, contexte), non par la restauration d'état du générateur. Cette décision rend T-15 (reproductibilité implémentée) conditionnelle à l'implémentation de la stratégie Option 2 et à ses tests associés, mais compatible avec les exigences architecturales M0.

### 12.3 Règle de direction

Avec la stratégie Option 2, l'utilisation d'un générateur dédié (`organism_[id]`) avec état n'est pas nécessaire : chaque tirage est dérivé de manière déterministe de l'identifiant d'événement (§12.1), sans état persistant par organisme.

### 12.4 Reproductibilité

Distinction obligatoire :

| Niveau | Statut en M1 conception |
|--------|-------------------------|
| **Exigences architecturales** (M0 / §1.3) | Spécifiées : même graine, configuration, version, ordre → mêmes résultats |
| **Critères de reproductibilité** (§12) | Spécifiés ci-dessous ; identifiant d'événement défini |
| **Reproductibilité implémentée** | **Non** — choix de stratégie RNG arbitrée (Option 2), implémentation et tests à réaliser |
| **Reproductibilité testée** (T-15) | **Non** — T-15 conditionnel à l'implémentation de la stratégie RNG (Option 2) et aux tests associés |

La stratégie retenue (Option 2, cf §12.1) devra satisfaire :
- même graine et même état initial ;
- même configuration et même version ;
- même ordre d'exécution ;
- mêmes événements et mêmes tirages aléatoires ;
- mêmes résultats après sauvegarde puis restauration (lorsqu'applicable) ;
- tests spécifiques pour les organismes effectuant plusieurs tirages pendant un même cycle.

### 12.5 Conversion RNG vers float64 et tirage de direction (arbitrages A4 et A5)

- **Conversion** : un entier non signé `n` de 53 bits, avec `0 ≤ n < 2^53`, est converti en `u = n × 2^-53`. Le résultat appartient à `[0, 1)` et est représentable exactement en float64.
- **Transcendantes** : le tirage des directions déterministes en M1 n'utilise ni `sin`, ni `cos`, ni `exp`. Seules les opérations arithmétiques IEEE 754 et la racine carrée sont autorisées.
- **Méthode envisagée** : une méthode de type Marsaglia (tirage dans un carré, rejet hors du disque ou de la boule, puis normalisation) est privilégiée. Elle n'est **pas** spécifiée en détail dans ce document.
- **Points ouverts**, à spécifier avant toute implémentation :
  1. sélection des bits de `n` à partir de l'identifiant d'événement (§12.1) ;
  2. ordre des tirages successifs et attribution aux composantes ;
  3. règle de rejet, avec un nombre maximal de tirages et un comportement explicite à ce maximum : erreur, sans direction de remplacement (§10.2, Cas B) ;
  4. normalisation `d ← d / sqrt(d·d)`, avec rejet du vecteur nul ou non fini (`RNG_INVALID`) ;
  5. fonction de dérivation de l'identifiant vers `n` (§12.1 ; 03 §10). L'identifiant est un tuplet (§12.1), et sa sérialisation vers les entrées du générateur reste à spécifier sans collision entre champs.
- **Reproductibilité** : la conformité de cette méthode dépend de la vérification de la contraction FMA et du comportement de `sqrt` sur les plateformes visées. Aucune reproductibilité multiplateforme n'est garantie à ce stade.

**Ne pas déclarer la reproductibilité démontrée** tant que la stratégie n'est pas implémentée et testée.

## 13. Tests techniques

### 13.1.1 Tests de fonctionnement et de configuration du moteur (T-01 à T-20)

Les tests ci-dessous sont dérivés des fonctionnalités M1 explicitement spécifiées dans le présent document. (Les formulations historiques des versions antérieures à V2.4.7 n'étaient plus présentes dans le dépôt ; le contenu a été reconstitué pour que le document soit autonome.)

- **T-01 — Création d'organisme** : un organisme créé possède un `id` unique, `alive = true`, `reserves = reserves_initiales`, `cycles_lived = 0`, et une liste de réactions conforme à la configuration.
- **T-02 — Bilan énergétique net unique** : pour un cycle donné, `réserves_finales = clamp(réserves + E_récupérée − E_dépensée, 0, reserves_max)` est appliqué une seule fois ; pas de double clamp.
- **T-03 — Mortalité énergétique** : si `réserves_finales ≤ 0`, alors `alive = false` ; l'organisme n'est plus traité aux cycles suivants.
- **T-04 — Maintenance** : `E_maintenance = maintenance_cost_per_second × Δt` est prélevé même en l'absence de déplacement.
- **T-05 — Déplacement et coût** : `distance_réelle` et `E_déplacement = movement_cost × distance_réelle` sont cohérents ; contre un mur, `distance_réelle` peut être nulle et `E_déplacement = 0`.
- **T-06 — Réaction réalisable (totale ou partielle)** :
  - **Cas suffisant** : si tous les réactifs ont une `quantité_exploitable` (après tolérances, §9.3) permettant d'atteindre `limite_debit`, alors ξ = limite_debit (sous allocation concurrentielle) ; consommations/produits/énergie proportionnels à ξ.
  - **Cas partiel (réactif limitant)** : si au moins un réactif a `0 < quantité_exploitable < besoin_max`, alors ξ = min(limite_debit, min_s quantité_exploitable_s/coefficient_s) **> 0** ; consommations, productions et attribution énergétique **proportionnelles à ξ** ; les stocks sont modifiés en conséquence.
  - T-06 suppose des quantités **effectivement exploitables** après application des tolérances numériques.
- **T-07 — Réaction non réalisable (ξ = 0)** :
  - **Absence réelle** : réactif déclaré absent du stock local (quantité réelle = 0, §9.1 Cas B) → `quantité_exploitable = 0` → ξ = 0 ; aucun gain énergétique ; **aucune** modification de stock pour cette réaction.
  - **Neutralisation totale** (non applicable en M1, décision τ-01) : quantité réelle positive mais entièrement sous le seuil de tolérance → `quantité_exploitable = 0` → ξ = 0 ; aucun gain ; **aucune** consommation ; la quantité réelle **reste** dans le stock comptable (voir §9.3).
  - **Insuffisance ≠ absence** : une quantité exploitable strictement positive mais limitante relève de T-06 (réaction partielle), **pas** de T-07.
  - Une substance **inconnue du registre** (§9.1 Cas C) est un **rejet de configuration**, pas un simple ξ = 0.
- **T-08 — Plafond de débit** : ξ ≤ `limite_debit` (UR/cycle).
- **T-09 — Allocation concurrentielle et indépendance à l'ordre d'entrée** :
  - deux organismes dans la même cellule se partagent proportionnellement les réactifs limitants ;
  - **deux réactions d'un même organisme** consommant une substance commune entrent en concurrence selon la même allocation proportionnelle ;
  - **Test d'indépendance** : présenter deux jeux d'entrée contenant exactement les mêmes organismes et réactions, mais dans des **ordres initiaux différents** (y compris ordre des `reaction_id` dans la configuration) ; après tri canonique et calcul, les résultats (ξ, stocks, réserves) doivent être identiques **selon la tolérance numérique documentée** (§9.3) ;
  - le tri par `reaction_id` ne confère **aucune priorité** d'allocation ;
  - l'ordre canonique stabilise les calculs ; ce test ne prétend pas à un déterminisme bit à bit.
- **T-10 — Produits au cycle suivant** : les produits d'une réaction du cycle n ne sont pas disponibles comme réactifs au cycle n.
- **T-11 — Cellule de début de cycle** : les réactions utilisent la cellule de la position de début de cycle, même si l'organisme se déplace ensuite.
- **T-12 — Persistance, validation et normalisation de direction** :
  - la direction reste stable pendant `direction_persistence_cycles` cycles, puis est renouvelée ;
  - **Cas A (configuration)** — rejet explicite des trois cas invalides : direction non finie ; direction nulle ; direction dont la norme est hors de la tolérance applicable (`ε_dir`) ; une direction valide fournie par configuration est normalisée avant utilisation ;
  - **Cas B (RNG)** — un vecteur brut fini et non nul est normalisé avant utilisation ; un vecteur nul ou non fini rend l'événement invalide (traitement explicite, pas de remplacement silencieux) ; la contrainte « norme ≈ 1 avant normalisation » du Cas A ne s'applique pas au vecteur aléatoire brut ;
  - aucune stratégie RNG particulière n'est imposée.
- **T-13 — Post-mortalité** : un organisme mort n'incrémente plus `cycles_lived` aux cycles suivants, ne reçoit plus de tirage RNG ni de mise à jour de direction.
- **T-14 — Conservation comptable de la matière et tolérances** (cas de neutralisation non applicables en M1, décision τ-01 ; la conservation comptable et le rejet des valeurs négatives restent applicables) : pour chaque réaction, Δréactifs = −ξ × coefficients et Δproduits = +ξ × coefficients ; une réaction sans produit est rejetée à la configuration. Vérifications numériques explicites :
  - valeur positive **juste au-dessus** du seuil de domaine → non neutralisée (`quantité_exploitable = quantité_réelle`) ;
  - (non applicable en M1, τ-01) valeur positive **juste en dessous** du seuil → `quantité_exploitable = 0`, mais **quantité réelle conservée** dans le stock comptable (pas de suppression silencieuse) ;
  - valeur **égale au seuil** → selon la convention de comparaison documentée ;
  - une quantité neutralisée **n'est pas consommée** par une réaction (ξ calculé sans elle) et **n'est pas** supprimée du stock ;
  - **identification** des quantités neutralisées et observation des écarts ; **pas de double comptabilisation** (ni comme réactif consommé, ni deux fois dans les écarts) ;
  - contrôle des écarts dans le bilan matière (écarts ≤ tolérances documentées) ;
  - **multi-cycles** : une même quantité réelle restant sous le seuil pendant N cycles est constatée neutralisée à chaque cycle, mais n'est comptabilisée qu'**une fois** dans le stock et ne génère **pas** N pertes cumulées ;
  - les **écarts numériques d'opération** (s'il y en a) sont suivis séparément de l'état « neutralisé » ; leur somme sur plusieurs opérations reste compatible avec les tolérances documentées ;
  - valeur **négative** (arrondi) → rejet ou signalement, jamais conversion silencieuse en zéro.
  La neutralisation n'équivaut pas à une disparition physique de matière. Si la même politique s'applique aux réserves ou flux énergétiques, les mêmes contrôles d'écarts s'appliquent côté énergie.
- **T-15** : Reproductibilité avec restauration RNG — **non exécutable tant que la stratégie RNG n'est pas implémentée et testée** ; ne démontre pas la reproductibilité à ce stade. S'applique pleinement si une stratégie avec état (Option 1) est retenue ; avec Option 2, T-15 vérifie que les mêmes identifiants d'événements (tuplet `(seed, organism.id, cycle, type, contexte)`) produisent les mêmes résultats.
- **T-16 — Bornes du monde et initialisation** :
  - **Position initiale (création)** — ordre de contrôle : (1) finitude de **chaque** composante (`NaN`, `+∞`, `-∞` rejetés) ; (2) appartenance à `[world_min, world_max]` composante par composante. Rejet explicite si l'une des étapes échoue (jamais de clamp silencieux). Une position initiale valide (finie, dans le volume) est acceptée.
  - **Position en cours de simulation** : une position tentative hors volume est **clampée** (§10.3) ; `cell_index` de la position clampée appartient toujours à `[0, grid_dims−1]`.
  - **Direction fournie par configuration** (Cas A, §10.2) : non finie, nulle ou hors tolérance de normalité → rejet ; valide → normalisation avant usage.
  - **Direction issue du RNG** (Cas B) : voir T-12.
- **T-17 — Cohérence de configuration des réactions** : vérifie que :
  - chaque réaction a au moins un réactif et au moins un produit ;
  - les doublons de `substance_id` **intra-liste** (réactifs ou produits) sont rejetés ;
  - un chevauchement réactif/produit est autorisé ; une réaction à soldes nets tous nuls avec `energie_attribuee_par_UR > 0` est **rejetée** ;
  - **Matrice de validation ΔG** (`delta_g_reaction` / `delta_g_type` / `delta_g_conditions`) :

    | delta_g_reaction | delta_g_type | delta_g_conditions | Résultat attendu |
    |------------------|--------------|--------------------|------------------|
    | Absent | Absent | Absent | Accepté |
    | Absent | Renseigné | Absent | Rejeté |
    | Absent | Absent | Renseigné | Rejeté |
    | Présent | Absent | Absent | Rejeté |
    | Présent | CONDITIONAL | Absent / vide | Rejeté |
    | Présent | CONDITIONAL | Non vide | Accepté si les autres règles sont respectées (dont signe ΔG < 0 si energie_attribuee_par_UR > 0) |
    | Présent | STANDARD_BIOCHEMICAL | Absent | Accepté si les autres règles sont respectées ; **aucun** rejet automatique sur le seul signe de ΔG°' |
    | Présent | STANDARD_BIOCHEMICAL | Renseigné | Rejeté |

  - le contrôle du signe de ΔG ne s'applique **qu'au cas CONDITIONAL** ;
  - `energie_attribuee_par_UR < 0` → rejet ; `= 0` accepté (pas de gain ni dissipation) ; `> 0` avec `fraction_recuperee = 0` accepté (pas de gain en réserves) ;
  - toute valeur numérique non finie, `NaN` ou infinie → rejet ;
  - une liste `conditions` non vide est rejetée.
- **T-18 — Cohérence de configuration de l'environnement** : vérifie les contraintes géométriques et numériques (§9.1, §15.3) :
  - `world_min < world_max`, `grid_origin == world_min` (égalité stricte), `cell_size > 0`, `grid_dims ≥ 1` ;
  - couverture `grid_origin + grid_dims · cell_size ≥ world_max` ;
  - toutes les coordonnées et quantités finies, non NaN ;
  - quantités initiales `≥ 0` ;
  - résultats intermédiaires `grid_dims * cell_size` et `grid_origin + grid_dims * cell_size` **finis** sur chaque composante ; `NaN` ou ±∞ → rejet avant simulation.
- **T-19 — Intégrité des identifiants et références** : vérifie que :
  - les `id` d'organismes sont uniques ;
  - les `substance_id` sont uniques dans le registre ;
  - les `reaction_id` sont uniques dans une configuration métabolique ;
  - toute référence `substance_id` dans une réaction pointe vers une substance déclarée ;
  - toute substance présente dans un stock environnemental est déclarée ;
  - un identifiant dupliqué ou une référence inconnue entraîne le rejet.
- **T-20 — Invariants de stock en exécution** : après une mise à jour de stocks, une quantité négative ou non finie (`NaN`, ±∞) est **détectée et signalée** comme violation d'invariant ; elle n'est **jamais** corrigée silencieusement en zéro. Distinct du rejet de configuration à l'initialisation (quantités initiales invalides).

### 13.1.2 Tests de validation scientifique (S-01)

- **S-01 : Réaction de respiration aérobie** — scénario de référence provisoire. Couvre :
  1. *Validation stœchiométrique* (coefficients de l'équation de référence équilibrée, fournis par configuration) ;
  2. *Validation comptable du moteur* : consommation/production conformes aux coefficients ;
  3. *Validation énergétique du modèle abstrait* : bilan UE cohérent (`E = ξ × energie_attribuee_par_UR × fraction_recuperee`, non-réalisation sans O₂).
  Il **ne constitue pas** une validation biologique et thermodynamique expérimentale complète (niveau 4). L'exigence de reproductibilité relève de T-15.

### 13.2 Critères de validation scientifique

Quatre niveaux distincts sont explicitement conservés et ne doivent pas être confondus :

1. **Validation stœchiométrique** : l'équation chimique de référence est équilibrée atomiquement et ses coefficients sont corrects. **Le moteur M1 ne vérifie pas lui-même l'équilibrage atomique** ; cette validation relève de la configuration et des tests de scénario.
2. **Validation comptable du moteur** : les consommations et productions correspondent aux coefficients configurés. Les tests techniques peuvent vérifier la comptabilité **sans** démontrer la validité biologique.
3. **Validation énergétique du modèle abstrait** : les UE sont correctement calculées selon les paramètres de simulation (`energie_attribuee_par_UR`, `fraction_recuperee`, ξ).
4. **Validation biologique et thermodynamique expérimentale** : les paramètres et résultats sont cohérents avec des phénomènes réels documentés et des données scientifiques vérifiables. **Hors périmètre complet de S-01 en M1.**

## 14. Validation scientifique : Respiration aérobie

### 14.1 Réaction de référence

`C6H12O6 + 6 O2 → 6 CO2 + 6 H2O` — équation globale simplifiée de la respiration aérobie du glucose (et non une réaction élémentaire unique réalisée directement par une cellule).

### 14.2 Données énergétiques

La valeur `ΔG°' ≈ −2870 kJ/mol` et le rendement `30–32 ATP/glucose` sont des **estimations indicatives** de littérature dont les sources restent à vérifier avant validation bibliographique. Elles **ne sont pas validées** tant que les références précises n'ont pas été consultées et ajoutées. Aucune valeur expérimentale ne doit être inventée pour compléter la documentation. Le rendement ATP n'est **pas un rendement universel** : il dépend de l'organisme, des conditions physiologiques et des mécanismes de transport membranaire. `fraction_recuperee` reste un paramètre de simulation à calibrer, indépendant de ces estimations. Le scénario de respiration aérobie demeure une **référence scientifique provisoire**, non une validation expérimentale complète.

### 14.3 Sources scientifiques

Pistes bibliographiques non consultées directement dans cette mission (à vérifier). La respiration aérobie constitue à ce stade un **scénario de référence** qui permet de couvrir les niveaux 1 à 3 de §13.2 (stœchiométrique, comptable du moteur, énergétique du modèle **abstrait**). Cela **n'équivaut pas** à une validation bibliographique ni expérimentale complète : le niveau 4 (validation biologique et thermodynamique expérimentale) reste à effectuer séparément, hors S-01.

### 14.4 Validation du test

S-01 couvre les niveaux **1 à 3** de §13.2 (validation stœchiométrique de la configuration de référence, validation comptable du moteur, validation énergétique du modèle abstrait). Il **ne couvre pas** le niveau **4** (validation biologique et thermodynamique expérimentale). Les valeurs ΔG°' et ATP de §14.2 restent indicatives et non validées bibliographiquement.

## 15. Paramètres et valeurs numériques

### 15.1 Paramètres de simulation et contraintes de validité

| Paramètre | Type | Unité | Contrainte de validité | Valeur initiale | Statut |
|-----------|------|-------|------------------------|-----------------|--------|
| `Δt` | float | s | `> 0`, fini | `1.0 / 30.0` s (expression conforme, §9.0) | Contrainte M0 |
| `direction_persistence_cycles` | int | cycles | `≥ 1` | 30 | Provisoire |
| `maintenance_cost_per_second` | float | UE/s | `≥ 0`, fini | 0,1 | Provisoire |
| `movement_speed` | float | m/s | `≥ 0`, fini | — | Provisoire |
| `movement_cost` | float | UE/m | `≥ 0`, fini | 1,0 | Provisoire |
| `reserves_initiales` | float | UE | `> 0`, fini, `≤ reserves_max` | À définir | Provisoire |
| `reserves_max` | float | UE | `> 0`, fini | 500,0 | Provisoire (paramètre de `SimulationConfig`, source unique, D5 ; valeur non validée, D2) |
| `cell_size` | float | m | `> 0`, fini | — | À valider (grille §9.1) |
| `world_min` | `Vec3d` (float64) | m | — | — | À valider (grille §9.1) |
| `world_max` | `Vec3d` (float64) | m | `> world_min` composante par composante | — | À valider (grille §9.1) |
| `grid_dims` | Vector3i | cellules | `≥ 1` par axe | — | À valider (grille §9.1) |

**Note** : `reserves_initiales` initialise `reserves` à la création de l'organisme. Ce n'est pas un paramètre évolutif ; seul `reserves` évolue ensuite selon le bilan énergétique.

### 15.2 Paramètres de réaction (à valider)

| Paramètre | Type | Unité | Signification | Valeur initiale | Statut |
|-----------|------|-------|---------------|---------------|--------|
| `energie_attribuee_par_UR` | float | UE/UR | Quantité d'énergie abstraite par unité de réaction (`≥ 0` ; négatif = rejet) | Paramètre expérimental | Paramètre abstrait, à calibrer |
| `fraction_recuperee` | float | — | Fraction d'énergie récupérable (`[0, 1]`) | Paramètre expérimental | Paramètre de calibration |
| `limite_debit` | float | UR/cycle | Plafond de débit métabolique par cycle (`≥ 0`) | Paramètre expérimental (10) | Valeur provisoire de simulation |

*(Note : le champ `energie_libre` est renommé `energie_attribuee_par_UR` pour éviter toute confusion avec l'énergie libre de Gibbs.)*

### 15.3 Paramètres de l'environnement

| Paramètre | Type | Unité | Contrainte de validité | Signification | Statut |
|-----------|------|-------|------------------------|---------------|--------|
| `world_min` | `Vec3d` (float64) | m | fini, non NaN | Coin minimal du volume aquatique | À valider |
| `world_max` | `Vec3d` (float64) | m | fini, `> world_min` composante par composante | Coin maximal du volume aquatique | À valider |
| `grid_origin` | `Vec3d` (float64) | m | fini, `== world_min` (égalité stricte) | Origine de la grille (convention M1, arbitrage A3) | À valider |
| `cell_size` | float | m | `> 0`, fini | Taille de côté d'une cellule | À valider |
| `grid_dims` | Vector3i | cellules | `≥ 1` par axe ; `grid_origin + grid_dims·cell_size ≥ world_max` | Nombre de cellules par axe | À valider |
| quantités initiales par cellule | dict `{substance_id: float}` | UQS | `≥ 0`, fini | Stock initial de chaque substance dans chaque cellule | Provisoire |

Les quantités sont en **UQS** (unité abstraite de quantité de substance, §4.2), pas en concentration.

## 16. Périmètre M1 et évolutivité

### 16.1 Périmètre strict

Cycle biologique (15 étapes ordonnées, allocation globalement simultanée, ordre canonique ; reproductibilité comme objectif soumis à la décision RNG).

### 16.2 Évolutivité

Le modèle M1 est conçu pour permettre, sans rupture architecturale, les extensions suivantes (hors périmètre M1) :
- introduction de conditions de fonctionnement génériques (température, pH, substances non consommées) ;
- calcul de \(\Delta G\) à partir des concentrations et conversion éventuelle UE ↔ kJ/mol ;
- composition interne / biomasse, croissance et division ;
- réseaux métaboliques avec chaînage intra-cycle ;
- chimies alternatives et formes de vie hypothétiques ;
- diffusion, gradients et chimiotaxie ;
- génome, mutation, reproduction et sélection.

Ces extensions ne doivent pas être anticipées par des optimisations prématurées ni par des hypothèses universelles dans le code M1.

## 17. Conservation des corrections techniques de la V2.3

Les corrections de la V2.3 sont conservées ; la restauration directe de l'état RNG n'est plus applicable avec la stratégie Option 2 retenue (§12.2) — la reproductibilité repose sur les identifiants d'événements, non sur des états persistants.

## 18. Auto-audit obligatoire

### Audit A — Cohérence scientifique

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Pas de règle universelle (O₂, C, nutriment) | PASS | §0.1, §2.5, §5.4 |
| Équation globale de respiration aérobie qualifiée | PASS | §14.1 |
| Distinction ΔG°' / ΔG et sémantique de `delta_g_reaction` | PASS | §5.1.1, §6.6.1, §6.6.3 |
| Typage obligatoire de ΔG lorsque renseigné | PASS | §5.1.1 |
| Cohérence énergie abstraite / gain effectif (`energie_attribuee_par_UR ≥ 0`) | PASS | §5.1, §6.6.3, §13.1.1 (T-17) |
| Produit obligatoire et rejet des doublons | PASS | §5.1 |
| Conditions non vides rejetées en M1 | PASS | §5.1, §5.3 |
| Distinction capacité future vs fonctionnalité active (§5.3) | PASS | §5.3 |
| Conservation atomique non garantie par le moteur | PASS | §7.1–§7.3 |
| Sources bibliographiques non consultées | NON VÉRIFIÉ | §14.3 (scénario de référence, validation scientifique non complète) |

### Audit B — Cohérence conceptuelle

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Quatre notions distinctes | PASS | §2 |
| Réactifs/produits et coefficients | PASS | §5.2 |
| Énergie abstraite (`energie_attribuee_par_UR`) distincte de ΔG et de la matière | PASS | §2.3, §5.1, §6.1, §6.4 |
| Réserves bornées `[0, reserves_max]` | PASS | §6.5 |
| Mortalité énergétique (`réserves ≤ 0`) | PASS | §8.2 |
| Environnement sans métabolisme universel | PASS | §2.4 |
| `cycles_lived` présent dans le modèle de données | PASS | §3.1 |

### Audit C — Cohérence mathématique

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Unités et équations dimensionnelles (dont `delta_g_reaction` par mole de réaction, `limite_debit` en UR/cycle) | PASS | §5.1, §6.3, §15.2 |
| Bilan des réserves (`Δréserves = E_récupérée − E_dépensée`) | PASS | §6.5 |
| Bilan matière (`Q_final = Q_initial − C + P`) | PASS | §9.3 |
| Contraintes numériques de configuration | PASS | §5.1, §15.1 |
| Politique de tolérances par domaine exigée et documentée | PASS (exigence) | §9.3 |
| Non-optimalité assumée de l'allocation | PASS | §9.3 |
| `reserves_initiales` défini et ≤ `reserves_max` | PASS | §3.1, §15.1 |

### Audit D — Cohérence du cycle

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Allocation globalement simultanée (étapes 3–5) | PASS | §11.1 |
| Position mise à jour avant calcul du coût de déplacement | PASS | §11.1 (étapes 8–12) |
| Lecture à la position de début de cycle conservée | PASS | §11.1 étape 2 |
| Produits au cycle suivant | PASS | §9.4 |
| Traitement explicite des organismes morts (étapes 13–15) | PASS | §11.1 |
| Séparation identification renouvellement (14) / tirages RNG (15) | PASS | §11.1 |
| Gestion RNG conforme à la stratégie arbitrée (Option 2) | PASS (spécifié, décision arbitrée) | §11.1 étapes 14–15, §12 |

### Audit E — Cohérence architecturale

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Contraintes M0 | PASS | §1.3 |
| Séparation simulation / rendu | PASS | §1.3, §3.1 |
| Stratégie RNG | PASS (spécifié, décision arbitrée Option 2) | §12.1 |
| Grille spatiale discrète + cohérence bornes/indices | PASS (spécifié ; confirmation confirmée) | §9.1 |
| `grid_origin == world_min` (égalité stricte) et contrôles de finitude | Spécifié. Implémentation actuelle float32 : migration float64 non réalisée | §9.1, §15.3 |
| Comportement aux limites du monde défini | PASS | §10.3 |
| Directions config (Cas A) vs RNG (Cas B) distincts | PASS | §10.2, T-12 |
| Positions initiales finies et dans le volume (rejet, pas clamp) | PASS | §3.1, T-16 |
| Substances absentes (0 UQS) vs inconnues (rejet) | PASS | §9.1, T-06, T-07 |
| Réactions partielles (ξ > 0 limitant) vs ξ = 0 | PASS | §5.2, T-06, T-07 |
| Quantités neutralisées conservées comptablement (historique V2.5.2 ; sans objet en M1, décision τ-01) | PASS | §9.3, T-14 |
| Neutralisation multi-cycles ≠ cumul de pertes (historique V2.5.2 ; sans objet en M1, décision τ-01) | PASS | §9.3, T-14 |
| Réactions concurrentes même organisme, sans priorité | PASS | §5.2, §9.3, T-09 |
| Invariants stock init vs exécution (T-20) | PASS | §9.1, T-20 |
| Débordements géométriques intermédiaires | PASS | §9.1, T-18 |
| Quatre niveaux de validation scientifique | PASS | §13.2, §14 |
| UQS distinctes des concentrations | PASS | §4.2 |
| Pas d'optimisation prématurée | PASS | §9.3 |

### Audit F — Recherche résiduelle des anciennes hypothèses

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Absence d'anciennes règles actives | PASS | §8.1, §9.3 |

### Audit G — Encodage et structure du document

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Encodage UTF-8 vérifié techniquement | NON VÉRIFIÉ | Aucun contrôle binaire effectué dans ce document |
| Tables et sections cohérentes | PASS | §15.1, §15.2, §18, §19 |

## 19. Clôture de validation — Conception M1

**Statut historique** : **VALIDÉ en V2.5.2** (2026-12-23). Ce statut ne couvre ni la synchronisation float64 du 2026-12-30, ni une réévaluation des critères de §19.3 pour la version synchronisée. Validation humaine de la version synchronisée : en attente.

Cette validation porte sur la **conception et la spécification** du modèle d'organisme unicellulaire M1. Elle **ne constitue pas** :
- une validation de l'implémentation logicielle (non écrite) ;
- une validation expérimentale ou bibliographique complète des paramètres énergétiques de référence (§14) ;
- un arbitrage des décisions restantes listées ci-dessous (§19.2).

### 19.1 Limites connues ne bloquant pas la validation

1. **Stratégie RNG** : arbitrée en faveur de **l'Option 2** (§12.1, décision M1) ; les critères de reproductibilité et d'identifiant d'événement sont définis ; T-15 reste à implémenter et tester.
2. **Grille spatiale** : le modèle de grille 3D régulière est **entièrement spécifié** (§9.1) et **confirmé** (décision de scénario arbitrée).
3. **Paramètres expérimentaux** (`reserves_initiales`, vitesses, coûts, `energie_attribuee_par_UR`, `fraction_recuperee`, seuils de tolérance) : valeurs provisoires ou à calibrer ; la structure des paramètres et leurs contraintes de validité sont définies.
4. **Validation bibliographique** de ΔG°' et du rendement ATP : hors périmètre de la validation de conception ; S-01 couvre les niveaux stœchiométrique, comptable et énergétique abstrait uniquement.
5. **Texte historique des tests T-01–T-14** antérieurs à V2.4.7 : reconstitué à partir des comportements spécifiés ; une confrontation avec une archive externe reste optionnelle.

### 19.2 Décisions restantes (n'empêchent pas l'implémentation des règles fondamentales)

| Décision | Statut | Pourquoi non bloquante pour M1 conception |
|----------|--------|-------------------------------------------|
| Stratégie RNG | **Arbitrée : Option 2** (§12.1) | Critères et interfaces définis ; algorithme de dérivation à documenter à l'implémentation |
| Confirmation grille 3D | **Confirmée** (décision de scénario arbitrée, §9.1) | Spécification opérationnelle suffisante pour coder |
| Calibration paramètres | Expérimental | Contraintes et sémantique définies |
| Seuils de tolérance numériques | Par domaine, à documenter à l'implémentation | Politique et tests imposés |
| Sources bibliographiques respiration | Mission distincte | Niveaux de validation séparés ; pas de prétention abusive |

### 19.3 Critères de validation de conception — état

| # | Critère | État |
|---|---------|------|
| 1 | Aucun P0 non résolu | SATISFAIT |
| 2 | Aucun P1 bloquant une implémentation cohérente | SATISFAIT |
| 3 | Aucune contradiction scientifique ou mathématique identifiée | SATISFAIT |
| 4 | Conservation et traçabilité de la matière définies | SATISFAIT |
| 5 | Comptabilisation de l'énergie définie | SATISFAIT |
| 6 | Gestion des ressources concurrentes déterminée | SATISFAIT |
| 7 | Cycle de simulation cohérent et non ambigu | SATISFAIT |
| 8 | Valeurs invalides et erreurs numériques traitées | SATISFAIT |
| 9 | Reproductibilité M1 conforme aux décisions M0 (objectif + critères) | SATISFAIT |
| 10 | Tests couvrant règles essentielles et cas limites | SATISFAIT |
| 11 | Absence de règle scientifique inventée ou présentée abusivement | SATISFAIT |
| 12 | Respect philosophie scientifique A/B/C et décisions M0 | SATISFAIT |
| 13 | Décisions utilisateur indispensables non laissées artificiellement dans le flou | SATISFAIT |

### 19.4 Historique succinct de stabilisation

Série V2.4.x : sémantique ΔG/ΔG°', énergie ≥ 0, UQS, grille, directions config/RNG, réactions partielles, quantités neutralisées multi-cycles, concurrence intra-organisme, invariants, débordements géométriques, quatre niveaux de validation. **V2.5.0** : validation finale de conception. **V2.5.1** : correctifs ciblés post-validation (chevauchement réactifs/produits, harmonisation S-01 / niveaux de validation, distinction exigences vs démonstration de reproductibilité, origines des UE, statut grille en trois niveaux). **V2.5.2** : clarifications d'implémentabilité (contrôle ΔG conditionnel structurel vs documentaire ; politique de tolérances centralisée ; formulation §14.3 / niveau 3).

**Le modèle M1 est prêt à servir de référence de conception pour l'implémentation**, sous réserve de l'arbitrage des décisions restantes ci-dessus au moment opportun du développement.
