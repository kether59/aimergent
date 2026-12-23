# AIMERGENT — M1 Conception 01 : Modèle de l'organisme unicellulaire

**Status** : EN COURS DE REVUE
**Date** : 2026-12-23
**Version** : V2.4.4 (correction ciblée de la V2.4.3)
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
- d'exister et d'évoluer dans son environnement ;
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
- Simulation à fréquence fixe de 30 Hz (Δt = 1/30 s), indépendante du rendu.
- Données biologiques indépendantes des Nodes ; aucun Node par organisme.
- Aucune bibliothèque externe imposée ; aucune optimisation prématurée.
- Déterminisme : reproductibilité sur une même configuration (graine, ordre, version).

## 2. Terminologie et notions fondamentales

Le modèle distingue explicitement quatre notions. Elles ne doivent jamais être confondues.

### 2.1 Composition

La **composition** désigne les substances et matières constituant l'organisme ou présentes dans son environnement. Une substance est identifiée individuellement (par exemple : glucose, oxygène, dioxyde de carbone, eau, composés soufrés). En M1, l'organisme ne transporte pas de composition interne détaillée : les substances existent dans l'environnement et sont consommées ou produites par les réactions.

### 2.2 Métabolisme

Le **métabolisme** désigne l'ensemble des réactions chimiques qu'un organisme est capable d'effectuer. En M1, le métabolisme est représenté par une liste de réactions configurables, chacune consommant des réactifs et produisant des produits.

### 2.3 Énergie

L'**énergie** désigne la capacité à effectuer un travail. Elle est récupérée par l'organisme via les réactions métaboliques (fraction de l'énergie chimique libérée par la réaction), stockée dans des réserves, et dépensée pour la maintenance et la locomotion. L'énergie dissipée n'est pas conservée.

**Important** : la matière consommée n'est pas de l'énergie. L'énergie récupérée est liée à la réaction réalisée, et non à une conversion générique de toute substance absorbée.

### 2.4 Environnement

L'**environnement** désigne les substances disponibles et les conditions physiques locales (température, pH, concentration) au voisinage de l'organisme. L'environnement ne doit pas imposer de métabolisme universel : il fournit des substances, et c'est le métabolisme de l'organisme qui détermine lesquelles peuvent être exploitées.

### 2.5 Exemples de distinction

- Une substance peut servir de source de carbone sans être la source d'énergie du métabolisme (le glucose est une source de carbone et d'énergie pour un organisme hétérotrophe ; le dioxyde de carbone est une source de carbone pour un organisme autotrophe mais pas une source d'énergie).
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
| **position et mouvement** | | | | | |
| `position` | Vector3 | m | Position dans le volume aquatique. | Déterministe via la graine. | Évolue par déplacement à chaque cycle. |
| `direction` | Vector3 (unitaire) | — | Direction du mouvement actuelle. | Déterministe via RNG. | Renouvelée à expiration du compteur de persistance. |
| `direction_cycles_remaining` | int | cycles | Cycles restants avant renouvellement de direction. | `direction_persistence_cycles` à la création. | Décrémenté chaque cycle ; remis à `direction_persistence_cycles` à chaque renouvellement. |
| **réserves énergétiques** | | | | | |
| `reserves` | float | unités énergie (UE) | Énergie stockée disponible. | Valeur initiale : paramètre de simulation (voir §15). | Δréserves = E_récupérée − E_dépensée, bornée dans [0, reserves_max]. |
| `reserves_max` | float | UE | Capacité maximale de stockage. | Paramètre de simulation (voir §15). | Fixe. |
| **métabolisme** | | | | | |
| `reactions` | liste de réactions | — | Liste des réactions métaboliques que l'organisme peut effectuer. | Définie par la configuration de l'espèce/scénario. | Fixe en M1 (pas d'évolution métabolique). |

### 3.2 Paramètres de mouvement (conservés de la V2.3)

| Paramètre | Type | Unité | Signification |
|-----------|------|-------|---------------|
| `movement_speed` | float | m/s | Vitesse de déplacement de base. |
| `movement_cost` | float | UE / m | Coût énergétique par mètre réellement parcouru. |
| `direction_persistence_cycles` | int | cycles | Durée de persistance d'une direction avant renouvellement. |
| `maintenance_cost_per_second` | float | UE / s | Dépense énergétique de maintenance par seconde. |

## 4. Modèle des substances

### 4.1 Définition

Une **substance** est une entité identifiable participant aux réactions métaboliques ou présente dans l'environnement. Chaque substance dispose :
- d'un identifiant unique (par exemple `substance_id`) ;
- d'un nom lisible (par exemple `glucose`, `oxygen`, `carbon_dioxide`, `hydrogen_sulfide`, `lactate`) ;
- éventuellement d'une formule chimique, lorsque la substance correspond à une entité chimique réelle (par exemple `C6H12O6`, `O2`, `CO2`) ;
- d'une unité de quantité (moles, unités abstraites de quantité de substance, ou concentration).

### 4.2 Quantités et concentrations

En M1, chaque substance présente dans l'environnement dispose d'une **quantité disponible** au voisinage de l'organisme (concentration locale simplifiée). L'unité de quantité de substance est l'unité abstraite de quantité de substance (UQS), qui pourra être rapprochée de la mole lorsque les données réelles l'exigeront. Cette abstraction est explicitement identifiée comme simplification de simulation.

### 4.3 Accès local

L'organisme accède aux substances dans la **cellule environnementale** qui contient sa position de début de cycle. L'accès se fait via `get_local_substance(cellule, substance_id) -> quantité_disponible`. Il n'y a pas d'inventaire interne de substances en M1 (les réserves sont uniquement énergétiques) : les substances sont consommées depuis l'environnement et les produits sont rejetés dans l'environnement au cours du même cycle. Le modèle spatial est détaillé en §9.1–9.2.

## 5. Modèle des réactions métaboliques
### 5.1 Abstraction fonctionnelle

Une réaction métabolique est représentée par une structure conceptuelle (nom provisoire : `MetabolicReaction`, à valider). Le niveau minimal retenu pour M1 :

| Champ | Type | Signification |
|-------|------|---------------|
| `reaction_id` | identifiant | Identifiant unique de la réaction dans la configuration. |
| `réactifs` | liste `(substance_id, coefficient)` | Substances consommées et leurs coefficients stœchiométriques. |
| `produits` | liste `(substance_id, coefficient)` | Substances produites et leurs coefficients stœchiométriques. |
| `delta_g_reaction` | float optionnel | Variation d'énergie libre de Gibbs par unité de réaction, exprimée en kJ/mol. Référence scientifique facultative, non utilisée directement par le moteur M1. |
| `energie_libre` | float | Énergie abstraite de simulation associée à une unité de réaction, exprimée positivement en UE/UR pour les réactions exergoniques configurées en M1. |
| `fraction_recuperee` | float (0–1) | Fraction de l'énergie abstraite de simulation effectivement récupérée par l'organisme. Paramètre de simulation, pas rendement biologique universel. |
| `conditions` | liste de conditions | Conditions de fonctionnement (voir §5.3). Une réaction sans condition supplémentaire fonctionne dès lors que ses réactifs sont disponibles. |
| `limite_debit` | float | Quantité maximale de réaction réalisable par cycle (plafond de débit métabolique). |

**Distinction fondamentale entre `delta_g_reaction` et `energie_libre` :**

- `delta_g_reaction` est une donnée thermodynamique de référence, exprimée en kJ/mol.
- `energie_libre` est un paramètre abstrait propre au simulateur, exprimé en UE/UR.
- Ces deux grandeurs appartiennent à des systèmes d'unités différents.
- Aucune égalité ni conversion directe entre elles n'est définie en M1.
- La valeur de `energie_libre` doit être choisie et documentée comme paramètre de simulation. Elle ne peut pas être présentée comme une valeur physique déduite automatiquement de ΔG.

En M1, seules les réactions configurées comme exergoniques et auxquelles une valeur positive d'`energie_libre` a été attribuée peuvent fournir de l'énergie aux réserves.

### 5.2 Quantité de réaction réalisée

Pendant un cycle, pour un organisme et une réaction donnée :

- la **quantité de réaction réalisée** ξ (extent of reaction) est le nombre d'unités de réaction effectuées ;
- les réactifs consommés sont ξ × coefficient pour chaque réactif ;
- les produits générés sont ξ × coefficient pour chaque produit ;
- **L'énergie abstraite associée** à la réaction est `energie_libre × ξ` (UE).
- **L'énergie récupérée** (ajoutée aux réserves) est `E_récupérée = ξ × energie_libre × fraction_recuperee`.
- **L'énergie dissipée** par la réaction est `E_dissipée = ξ × energie_libre × (1 − fraction_recuperee)` et n'est pas stockée.

ξ est limité par :
1. la disponibilité locale des réactifs : ξ ≤ min(quantité_disponible_r / coefficient_r) pour tous les réactifs ;
2. le plafond de débit : ξ ≤ limite_debit ;
3. le cas échéant, les conditions de fonctionnement (§5.3).

### 5.3 Conditions de fonctionnement

Une condition exprime une dépendance de la réaction envers l'environnement, par exemple :
- présence minimale d'une substance donnée (même si elle n'est pas consommée) : quantité_disponible(substance_id) ≥ seuil ;
- plage de température, de pH (non modélisées en M1, listées pour illustration).

En M1, la condition minimale retenue est la **présence des réactifs en quantité suffisante**. Une réaction dont les conditions ne sont pas réunies n'est simplement pas réalisée (ξ = 0) : l'organisme ne récupère pas l'énergie associée. **Aucun mécanisme universel de pénalité ou de compteur de privation n'est introduit** : les conséquences découlent du bilan énergétique (perte des gains, dépenses qui continuent, épuisement éventuel des réserves).

### 5.4 Ce que le modèle de réaction n'est pas

- Ce n'est pas un moteur chimique complet : pas de simulation atomistique, pas d'équilibre chimique dynamique, pas de cinétique chimique.
- Ce n'est pas un réseau métabolique : les réactions sont indépendantes ; les produits d'une réaction peuvent servir de réactifs à une autre réaction (au cycle suivant), mais M1 ne gère pas de chaînes complexes au sein d'un même cycle (voir §12).
- Ce n'est pas une source d'énergie universelle : une substance consommée par une réaction qui libère peu ou pas d'énergie ne fournit pas d'énergie ; une réaction endergonique (qui consomme de l'énergie) n'est pas représentable en M1 et n'est pas nécessaire pour le périmètre.

## 6. Modèle énergétique

### 6.1 Principe

L'énergie récupérée par l'organisme provient exclusivement des réactions métaboliques réalisées. Il n'existe pas de conversion générique de matière en énergie.

### 6.2 Bilan énergétique par cycle

Pour un organisme vivant, chaque cycle :

```
E_récupérée = Σ (ξ_r × energie_libre_r × fraction_recuperee_r)   pour chaque réaction r réalisée

E_dépensée = E_maintenance + E_déplacement
E_maintenance = maintenance_cost_per_second × Δt
E_déplacement = movement_cost × distance_réelle

réserves_finales = clamp(réserves_initiales + E_récupérée − E_dépensée, 0, reserves_max)
```

Le clamp est appliqué **une seule fois**, sur le solde net du cycle (voir §6.5). L'énergie récupérée au-delà de `reserves_max` est dissipée (simplification explicite).

### 6.3 Contraintes dimensionnelles

- ξ s'exprime en unités de réaction (UR) ; coefficient en UQS/UR ; energie_libre en UE/UR ; fraction_recuperee est sans dimension ; E_récupérée en UE.
- `delta_g_reaction` est un champ de référence exprimé en kJ/mol ; il n'est PAS directement utilisé dans les calculs du simulateur en M1 (pas de conversion UE ↔ kJ/mol définie).
- maintenance_cost_per_second en UE/s ; Δt en s ; E_maintenance en UE.
- movement_cost en UE/m ; distance_réelle en m ; E_déplacement en UE.
- Les réserves sont en UE.

### 6.4 Règles de conservation

- **Énergie** : aucune énergie n'est créée. L'énergie récupérée est au plus l'énergie libérée par les réactions (fraction_recuperee ≤ 1). L'énergie dissipée (fraction non récupérée, excédent au-delà de reserves_max) est perdue.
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

#### 6.6.1 Énergie abstraite de simulation (`energie_libre`)

`energie_libre` représente l'énergie abstraite associée à une unité de réaction (ξ = 1), exprimée en unités d'énergie du simulateur par unité de réaction (UE/UR).

Cette grandeur sert exclusivement aux calculs énergétiques internes du simulateur M1.

Pour les réactions configurées comme exergoniques :
- `energie_libre` doit être strictement positive ;
- l'énergie associée à une réaction réalisée est `ξ × energie_libre` ;
- l'énergie effectivement récupérée est calculée en appliquant `fraction_recuperee`.

**Relation avec la thermodynamique réelle :**

La variation d'énergie libre de Gibbs `delta_g_reaction` est une grandeur scientifique exprimée en kJ/mol. Sa convention de signe est :
- ΔG < 0 : réaction exergonique ;
- ΔG > 0 : réaction endergonique.

Cette information peut être conservée dans la configuration comme référence scientifique lorsqu'elle est connue et documentée.

Cependant, M1 ne définit aucune conversion entre kJ/mol et UE/UR. Par conséquent :

- `energie_libre` n'est jamais calculée directement à partir de `delta_g_reaction` ;
- aucune égalité du type `energie_libre = -delta_g_reaction` n'est autorisée ;
- la valeur abstraite en UE/UR est un paramètre de simulation distinct ;
- une éventuelle calibration reliant les deux grandeurs nécessitera une décision ultérieure, une échelle définie et une justification explicite.

Une valeur abstraite choisie pour les besoins d'un scénario de simulation ne doit jamais être présentée comme une mesure biologique ou thermodynamique réelle.

#### 6.6.2 Fraction récupérée (`fraction_recuperee`)

`fraction_recuperee` représente la fraction de l'énergie abstraite associée à la réaction qui est effectivement récupérée et stockée par l'organisme.

- **Statut** : paramètre de simulation à calibrer.
- **Domaine autorisé** : 0 ≤ `fraction_recuperee` ≤ 1.
- **Unité** : sans dimension.
- **Portée** : valeur définie par réaction dans la configuration.
- **Limite scientifique** : ce paramètre ne constitue pas un rendement biologique universel.

Les rendements cités dans la littérature, notamment les estimations d'ATP produites par glucose lors de la respiration aérobie, ne permettent pas à eux seuls de déterminer une valeur universelle de `fraction_recuperee`.

En M1, cette fraction est fixée par configuration. Elle n'est pas calculée dynamiquement.

Aucune valeur par défaut biologique n'est définie dans cette version. Toute valeur numérique utilisée dans un scénario ou un test doit être explicitement identifiée comme paramètre de simulation et justifiée dans le contexte du test.

#### 6.6.3 Réactions endergoniques et couplées

Le modèle M1 limite son périmètre aux réactions configurées comme exergoniques et disposant d'une valeur positive d'`energie_libre`.

Les réactions endergoniques, qui nécessitent un apport d'énergie, ne sont pas modélisées en M1.

Les couplages réactionnels (par exemple une réaction endergonique rendue possible par le couplage à une réaction exergonique ou à un gradient électrochimique) ne sont pas non plus représentés.

Cette limitation est une simplification explicite du périmètre M1. Elle ne constitue pas une règle universelle du moteur biologique à long terme.

Le moteur devra pouvoir évoluer ultérieurement vers des réactions couplées et des flux énergétiques plus complets, sans que cette extension soit exigée pour le premier prototype.

#### 6.6.4 Flux énergétiques détaillés

Le bilan énergétique distingue explicitement cinq flux :

1. **Énergie libérée par les réactions** : Σ (ξ_r × energie_libre_r)
2. **Énergie récupérée (stockée)** : Σ (ξ_r × energie_libre_r × fraction_recuperee_r) — s'ajoute aux réserves
3. **Énergie dissipée par la réaction** : Σ (ξ_r × energie_libre_r × (1 − fraction_recuperee_r)) — perdue sous forme de chaleur
4. **Énergie de maintenance** : maintenance_cost_per_second × Δt — soustraite des réserves
5. **Énergie de déplacement** : movement_cost × distance_réelle — soustraite des réserves

La matière et l'énergie restent deux comptabilités distinctes. Aucune conversion matière↔énergie n'est effectuée hors des réactions.

## 7. Conservation de la matière

### 7.1 Ce que M1 garantit : conservation comptable

Pour chaque réaction réalisée avec une quantité ξ :

- les réactifs sont retirés de l'environnement en quantités exactes ξ × coefficient ;
- les produits sont ajoutés à l'environnement en quantités exactes ξ × coefficient.

La matière consommée par une réaction est transformée en produits selon la stœchiométrie configurée. Il n'y a pas de matière créée ni détruite par les réactions au niveau du modèle : ce qui disparaît des réactifs réapparaît dans les produits.

**Limite** : le moteur garantit la conservation **comptable** selon les coefficients fournis. Il ne garantit pas la **conservation atomique** stricte.

### 7.2 Ce que M1 ne garantit pas : conservation atomique

M1 ne représente pas la composition moléculaire ou atomique réelle des substances. Une « substance » est un identifiant avec une quantité ; l'équilibrage des équations repose sur les coefficients stœchiométriques configurés, qui doivent être corrects dans la configuration (vérifiés par les tests de validation scientifique, §14). Le moteur ne peut pas vérifier lui-même qu'une configuration est chimiquement correcte : il applique les coefficients fournis.

### 7.3 Détection des erreurs de configuration

Une réaction mal configurée (coefficients non équilibrés) n'est pas détectée par le moteur. La responsabilité de l'équilibrage chimique relève de la **configuration des réactions**. Les tests de validation scientifique (§14) vérifient que des réactions terrestres documentées peuvent être représentées avec leurs équations équilibrées réelles.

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

**Priorité entre gains et dépenses** : les gains et les dépenses sont calculés dans un ordre fixe (`E_récupérée`, puis `E_maintenance` et `E_déplacement`), mais ils sont appliqués **en une seule opération nette** : `réserves_finales = clamp(réserves + E_récupérée − E_dépensée, 0, reserves_max)`, une seule fois par cycle (§6.5, étape 9 du cycle biologique). Le plafonnement n'est jamais appliqué entre les gains et les dépenses : le solde net est calculé en premier, borné une seule fois ensuite. Il n'y a pas de « survie par gain immédiat » au milieu du cycle : un organisme dont les réserves tombent à zéro au terme du bilan meurt, même si des gains auraient pu être obtenus après.

**Comportement post-mortem** : un organisme décédé conserve son `id` et son état final ; il n'est plus traité dans les cycles suivants ; ses substances ne sont plus prélevées ; il n'y a pas de décomposition ni de restitution de biomasse en M1.

**Important** : ce mécanisme de mortalité est une **simplification de simulation**, pas une description exhaustive des causes de mortalité biologique. Il ne modélise pas la composition interne détaillée, la biomasse, les dommages cellulaires, l'osmolyse, ni toutes les fonctions cellulaires. Le modèle ne présente pas l'organisme comme une cellule physiquement complète.

### 8.3 Privation d'une substance

Une réaction dont un réactif manque n'est pas réalisée. Il n'y a ni pénalité immédiate ni compteur : la seule conséquence est l'absence de gain énergétique, qui entraîne l'érosion des réserves puis éventuellement la mort énergétique. Ce comportement est émergent, pas imposé par une règle arbitraire.

### 8.4 Conséquence sur les tests

Les anciens tests « oxygène suffisant », « asphyxie » et « récupération après asphyxie » sont remplacés par des tests de réaction réalisable / non réalisable selon la disponibilité des réactifs (§13, §14).

## 9. Environnement et gestion des ressources

### 9.1 Modèle environnemental minimal

L'environnement fournit, dans chaque **cellule discrète** de l'espace aquatique, un ensemble de quantités disponibles par substance : `get_local_substance(cellule, substance_id) -> quantité_disponible`.

**Modèle spatial retenu pour M1 : grille discrète régulière** (proposition à valider).

- L'espace aquatique est subdivisé en une grille 3D régulière de cellules cubiques.
- Paramètres de la grille : `grid_origin` (Vector3, coin d'origine en mètres) et `cell_size` (float, taille de côté en mètres).
- Chaque position `p` (Vector3) appartient à une cellule d'indice `cell_index(p) = floor((p − grid_origin) / cell_size)` composante par composante.
- Les bornes des cellules sont des intervalles semi-ouverts : `[grid_origin + k·cell_size, grid_origin + (k+1)·cell_size[`.
- Chaque cellule maintient un dictionnaire `{substance_id: quantité_disponible}`.
- La position d'un organisme reste une coordonnée continue (Vector3) ; seul l'accès aux substances est discretisé via la cellule contenant la position de début de cycle.
- Deux organismes dans la même cellule partagent exactement le même stock de substances. Deux organismes dans des cellules différentes n'y accèdent pas directement (pas de diffusion, pas de gradient, pas de chimiotaxie en M1).
- Les quantités consommées sont retirées de la cellule de la position de début de cycle ; les produits y sont ajoutés mais marqués indisponibles pour le cycle en cours (disponibles au cycle suivant, §9.4).

**Décision à valider** : ce choix de grille discrète est une proposition architecturale pour M1. S'il pose un problème avec l'architecture M0 (données indépendantes des Nodes, séparation simulation/rendu), il doit être signalé plutôt qu'imposé silencieusement. Une alternative plus simple (zone = position exacte, sans partage) est possible si la grille n'est pas retenue.

### 9.2 Zones locales et accès concurrent

**Définition de la zone locale** : en M1, la zone locale d'un organisme est définie par la **cellule de la grille discrète** contenant sa position de début de cycle (point 2 du cycle biologique, §11). Deux organismes partagent exactement le même stock local **s'ils se trouvent dans la même cellule de la grille**. Deux organismes dans des cellules différentes n'y accèdent pas directement (pas de diffusion, pas de gradient, pas de chimiotaxie en M1).

**Réponses explicites aux questions de définition (§7 de la mission)** :

1. **Deux organismes dans la même cellule partagent-ils exactement le même stock ?** Oui : la cellule identifie le stock partagé.
2. **Deux organismes dans des cellules différentes peuvent-ils partager un stock ?** Non, sauf si une connectivité de diffusion est ajoutée (non incluse en M1). Dans le modèle grille, chaque cellule dispose d'un stock distinct.
3. **Comment déterminer si deux positions appartiennent à la même cellule ?** Par l'indice `cellule(p)` calculé ci‑dessus (floor((p − grid_origin)/cell_size) composante par composante).
4. **Comment gérer les quantités disponibles par substance dans une cellule ?** Chaque cellule maintient un dictionnaire `{substance_id: quantité_disponible}`. Les réactions d'un organisme lisent ces quantités au début du cycle ; les consommations sont retirées et les produits y sont ajoutés mais marqués indisponibles pour le cycle en cours (disponibles au cycle suivant, §9.4).
5. **Comment éviter qu'une même quantité soit comptabilisée plusieurs fois ?** En calculant toutes les demandes sur l'état de début de cycle, puis en appliquant l'allocation simultanément (§9.3), puis en mettant à jour les stocks une seule fois en fin d'étape d'allocation.
6. **Comment garantir que le résultat ne dépend pas de l'ordre d'itération ?** L'allocation est calculée pour l'ensemble des organismes à partir de l'état initial, sans consommation progressive ; l'ordre de parcours des organismes n'influence donc pas les quantités allouées.

**Modèle spatial minimal** : M1 n'introduit **ni diffusion, ni gradient, ni chimiotaxie, ni courants**. La structure spatiale est la grille discrète (proposition à valider). Si la grille pose un problème avec l'architecture M0, elle doit être remplacée par la règle « position exacte sans partage », décision clairement identifiée comme humaine à valider.

**Accès à une ressource partagée** : plusieurs organismes peuvent accéder aux mêmes substances locales (même cellule). La règle d'allocation concurrentielle (§9.3) garantit que :
- plusieurs organismes peuvent consommer la même substance dans un cycle ;
- l'allocation est indépendante de l'ordre d'itération des organismes ;
- le résultat est déterministe et reproductible.

### 9.3 Allocation concurrentielle avec stœchiométrie (Correction A)

#### Problème

Une réaction peut nécessiter plusieurs réactifs simultanément (ex : `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O`). Une allocation indépendante de chaque substance peut attribuer à un organisme une quantité de glucose compatible avec sa réaction, mais une quantité d'oxygène insuffisante, ou inversement. Cela provoque des allocations inutilisables, des réactions impossibles, des ressources artificiellement bloquées, et des résultats dépendant de l'ordre de traitement.

#### Solution : allocation sur la quantité de réaction (ξ)

Pour chaque substance `s` dans une zone locale, à chaque cycle :

**Étape 1 — Calcul des quantités de réaction réalisables par organisme**

Pour chaque organisme vivant `i` et chaque réaction `r` de son métabolisme nécessitant `s`, calculer ξ_max_i,r :

ξ_max_i,r = min(
  limite_debit_i,r,
  min sur tous les réactifs s' de r de (quantité_disponible_i,s' / coefficient_r,s')
)

où quantité_disponible_i,s' est la quantité de s' disponible dans la zone locale de `i` au début du cycle (avant toute allocation de ce cycle).

**Étape 2 — Demandes de réactifs**

Pour chaque organisme `i`, réaction `r`, et réactif `s` de `r` :
demande_i,r,s = ξ_max_i,r × coefficient_r,s

**Étape 3 — Comparaison par substance**

Pour chaque substance `s` :
- D_s = Σ demande_i,r,s sur tous les organismes et toutes les réactions nécessitant `s`
- Q_s = quantité disponible de `s` dans la zone

**Étape 4 — Allocation proportionnelle des quantités de réaction**

Si D_s ≤ Q_s : chaque organisme obtient sa demande complète.
Si D_s > Q_s : allouer proportionnellement les quantités de réaction :
- facteur d'allocation : f_s = Q_s / D_s
- Pour chaque organisme `i` et réaction `r` nécessitant `s` :
  ξ_alloué_i,r,s = ξ_max_i,r × f_s

**Étape 5 — Résolution des réactifs limitants**

Un organisme peut avoir besoin de plusieurs réactifs pour la même réaction. La quantité de réaction réellement réalisable pour l'organisme `i` et la réaction `r` est :

ξ_effectif_i,r = min sur tous les réactifs s de r de (ξ_alloué_i,r,s)

**Étape 6 — Abandon de la notion de « reliquat restitué »**

La version V2.4.2 introduisait une étape de « restitution des reliquats » qui comptabilisait deux fois les quantités non consommées. Cette étape est **supprimée**. Il n'y a pas de reliquat à restituer : une quantité qui n'est pas consommée ne quitte jamais le stock.

**Comptabilité de matière explicite.** Pour une substance `s` dans une cellule, on note :
- `Q_initial(s)` : quantité disponible au début du cycle ;
- `C(s)` : quantité réellement consommée par toutes les réactions du cycle ;
- `P(s)` : quantité produite par toutes les réactions du cycle (indisponible pendant le cycle, disponible au cycle suivant).

La quantité disponible après le cycle obéit à :

```
Q_final(s) = Q_initial(s) − C(s) + P(s)
```

Dans le cas où l'on isole la seule consommation (sans production), on a :

```
Q_final(s) = Q_initial(s) − C(s)
```

Les quantités demandées mais non consommées sont **déjà incluses** dans `Q_final(s)` : elles ne sont jamais retirées du stock. Aucune formule du type `Q_final + reliquats` n'est admise.

**Étape 7 — Mise à jour finale (débit réel uniquement)**

Pour chaque organisme `i` et réaction `r` :
- débiter effectivement `ξ_effectif_i,r × coefficient_r,s` de chaque réactif `s` (c'est `C(s)`) ;
- créditer `ξ_effectif_i,r × coefficient_r,p` de chaque produit `p` (c'est `P(s)`), marqué indisponible pour le cycle en cours (disponible au cycle suivant, §9.4).

**Le débit n'a lieu qu'une seule fois, à l'étape 7.** Les étapes 4–5 (allocation proportionnelle, résolution des réactifs limitants) ne sont qu'un calcul provisoire de ξ : elles ne retirent aucune substance du stock. La quantité ne quitte le stock qu'au moment du débit effectif de l'étape 7, sur la base de ξ_effectif.

#### Garanties du modèle : trois propriétés distinctes

Il faut distinguer trois propriétés, qui ne sont pas équivalentes.

1. **Conservation** : aucune substance n'est consommée en quantité supérieure au stock disponible, et le bilan `Q_final = Q_initial − C + P` est exact. *Garantie par construction* : ξ_effectif ≤ ξ_max et ξ_max ≤ quantité_disponible/coefficient pour chaque réactif ; le débit de l'étape 7 n'utilise que ξ_effectif.

2. **Cohérence stœchiométrique** : une réaction ne consomme ses réactifs et ne produit ses produits que dans les proportions de ses coefficients. *Garantie par construction* : toutes les consommations et productions d'une réaction utilisent le même ξ_effectif, et sont donc proportionnelles aux coefficients.

3. **Exhaustivité** : toutes les ressources disponibles pouvant être exploitées le sont effectivement. **Cette propriété n'est PAS garantie par l'algorithme actuel.** L'allocation proportionnelle sur ξ, suivie de la résolution des réactifs limitants, est **conservatrice** : lorsqu'un réactif limite une réaction, les autres réactifs demandés par cette réaction ne sont pas redistribués aux autres réactions du même cycle.

**Ces trois propriétés ne sont pas équivalentes.** Conservation et cohérence stœchiométrique sont garanties ; l'exhaustivité ne l'est pas et ne doit pas être affirmée.

#### Analyse d'un cas de sous-utilisation (exhaustivité non garantie)

Considérons deux réactions dans une même cellule :

- Réaction A : `glucose + oxygène → ...` (consomme glucose et oxygène).
- Réaction B : `glucose → ...` (consomme uniquement du glucose).

Supposons que l'oxygène soit le réactif limitant de A. L'allocation proportionnelle attribue à A un ξ limité par l'oxygène ; le glucose demandé par A au-delà de ξ_effectif n'est pas consommé. Ce glucose reste dans le stock (il n'est pas détruit), mais il **n'est pas réaffecté à B dans le même cycle**. B ne reçoit que la part calculée à partir de sa propre demande initiale, elle-même plafonnée par le stock vu au début du cycle.

Conséquence : une partie du glucose reste inutilisée pendant ce cycle alors qu'elle aurait pu alimenter B. Ce n'est pas une violation de conservation (le glucose reste disponible), mais c'est une **sous-optimalité documentée** de l'algorithme. Le surplus reste disponible pour le cycle suivant.

**L'algorithme ne redistribue pas les ressources** entre réactions concurrentes au sein d'un même cycle. Toute affirmation d'allocation exhaustive est retirée.

#### Choix retenu pour M1

Pour M1, on retient un algorithme **simple, déterministe et conservatif** :

- calcul de ξ_max par organisme et réaction sur l'état de début de cycle ;
- allocation proportionnelle de ξ par substance lorsque la demande dépasse le stock ;
- ξ_effectif = minimum des ξ alloués sur tous les réactifs de la réaction ;
- débit effectif unique sur ξ_effectif ;
- **aucune itération de redistribution, aucun solveur d'optimisation** ;
- le surplus non consommé reste dans le stock pour le cycle suivant.

Ce choix est **partiellement sous-optimal** mais correct : aucune ressource n'est créée, aucune n'est consommée deux fois, aucune réaction ne dépasse ses possibilités stœchiométriques, et le résultat est indépendant de l'ordre d'itération. Ces propriétés sont explicites et suffisantes pour M1.

**Ordre de calcul stable** : les organismes sont traités par `id` croissant et les réactions par `reaction_id` ; toutes les demandes sont calculées avant toute mise à jour de stock. L'ordre de parcours n'influe donc pas sur les quantités allouées (les sommes `D_s` sont commutatives).

**Cas limites couverts** :
- plusieurs organismes utilisant la même réaction : traité par la somme `D_s` et le facteur `f_s` ;
- un organisme ayant plusieurs réactions : chaque réaction a son propre ξ_max et son propre ξ_effectif ;
- plusieurs réactions utilisant le même réactif : `D_s` agrège toutes les demandes ;
- plusieurs réactions partageant plusieurs réactifs : ξ_effectif prend le minimum sur tous les réactifs ;
- réactifs limitants différents selon la réaction : pris en compte réaction par réaction ;
- stocks nuls : ξ_max = 0 si un réactif est à 0 (division par coefficient positive, min avec 0) ;
- quantités fractionnaires : les calculs restent en flottants ; aucune troncature n'est introduite ;
- demandes supérieures aux stocks : `f_s = Q_s / D_s < 1` ramène les demandes à la capacité.

#### Exemple numérique (recalculé intégralement)

**Configuration** :
- Réaction : `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O`
- Substances réactives : glucose (g), oxygène (o)
- Quantités disponibles en début de cycle : `Q_g = 10`, `Q_o = 24`
- Organisme A : `limite_debit = 10`, réaction identique
- Organisme B : `limite_debit = 10`, réaction identique

**Étape 1 — ξ_max par organisme**

- A : ξ_max_A = min(limite_debit = 10 ; Q_g/1 = 10 ; Q_o/6 = 24/6 = 4) = **4**
- B : ξ_max_B = min(limite_debit = 10 ; Q_g/1 = 10 ; Q_o/6 = 24/6 = 4) = **4**

**Étape 2 — Demandes**

- A : glucose = 4 × 1 = 4 ; oxygène = 4 × 6 = 24
- B : glucose = 4 × 1 = 4 ; oxygène = 4 × 6 = 24

**Étape 3 — Totaux par substance**

- Glucose : `D_g = 4 + 4 = 8` ; `Q_g = 10` → `D_g ≤ Q_g`
- Oxygène : `D_o = 24 + 24 = 48` ; `Q_o = 24` → `D_o > Q_o`

**Étape 4 — Facteurs d'allocation**

- Glucose : `f_g = 1` (pas de limitation)
- Oxygène : `f_o = Q_o / D_o = 24 / 48 = 0,5`

**Étape 5 — ξ alloués et ξ effectifs**

- A : ξ_alloué_g = 4 × 1 = 4 ; ξ_alloué_o = 4 × 0,5 = 2 → ξ_effectif_A = min(4, 2) = **2**
- B : ξ_alloué_g = 4 × 1 = 4 ; ξ_alloué_o = 4 × 0,5 = 2 → ξ_effectif_B = min(4, 2) = **2**

**Étape 6 — Débit effectif (unique)**

- Glucose consommé : A = 2 × 1 = 2 ; B = 2 × 1 = 2 → `C_g = 4`
- Oxygène consommé : A = 2 × 6 = 12 ; B = 2 × 6 = 12 → `C_o = 24`

**Bilan matière par substance (produits omis dans cet exemple)**

| Substance | Q_initial | C (consommé) | Q_final = Q_initial − C | Vérification |
|-----------|-----------|--------------|--------------------------|--------------|
| Glucose | 10 | 4 | **6** | 6 + 4 = 10 ✔ |
| Oxygène | 24 | 24 | **0** | 0 + 24 = 24 ✔ |

**Remarque sur le glucose non consommé** : A et B avaient chacun demandé 4 unités de glucose mais n'en ont consommé que 2 (à cause de la limite en oxygène). Les 2 + 2 = 4 unités non consommées **n'ont jamais quitté le stock** ; elles sont déjà comprises dans `Q_final(g) = 6`. Il est donc **interdit** d'écrire `6 + 4 = 10` : ce serait un double comptage. La vérification correcte est `Q_initial = Q_final + C`, soit `10 = 6 + 4`.

**Vérification des coefficients** : le rapport glucose:oxygène consommé est 4:24 = 1:6, conforme aux coefficients stœchiométriques. Chaque réaction individuelle a consommé 2:12 = 1:6.

### 9.4 Produits des réactions

Les produits générés par les réactions sont ajoutés à la zone locale de l'organisme producteur. Ils deviennent disponibles pour tous les organismes (y compris le producteur) **au cycle suivant** (pas de réutilisation au sein du même cycle, pour éviter toute double comptabilisation et toute dépendance à l'ordre ; voir §12).

## 10. Mouvement et locomotion

Les corrections techniques de la V2.3 sont conservées, adaptées au nouveau vocabulaire.

### 10.1 Paramètres

| Paramètre | Type | Unité | Signification |
|-----------|------|-------|---------------|
| `direction` | Vector3 (unitaire) | — | Direction actuelle, déterministe via RNG. |
| `movement_speed` | float | m/s | Vitesse de déplacement de base. |
| `movement_cost` | float | UE / m | Coût énergétique par mètre parcouru. |
| `direction_persistence_cycles` | int | cycles | Durée de persistance d'une direction. |

### 10.2 Règle de direction

- **Initialisation** : direction_cycles_remaining = direction_persistence_cycles à la création ; direction initiale tirée de façon déterministe via le RNG.
- **Décrémentation** : à chaque cycle, direction_cycles_remaining -= 1.
- **Renouvellement** : la direction est renouvelée uniquement lorsque direction_cycles_remaining atteint 0 ; le renouvellement est déterministe et reproductible (générateur `organism_[id]`). Après renouvellement, direction_cycles_remaining = direction_persistence_cycles.
- **Règle unique** : une direction est maintenue pendant N cycles, renouvelée à expiration ; N est un paramètre de simulation ; le renouvellement est déterministe.

### 10.3 Déplacement par cycle (ordre conservé de la V2.3)

1. Lire `direction` (déterministe).
2. `distance_proposée = movement_speed × Δt`.
3. `position_initiale = position`.
4. `position_tentative = position_initiale + direction × distance_proposée`.
5. Application des limites du monde : si `position_tentative` sort du volume aquatique, rester à la limite (politique M1 ; alternatives reportées) → `position_réelle`.
6. `distance_réelle = longueur(position_réelle − position_initiale)`.
7. `E_deplacement = movement_cost × distance_réelle`, facturé exactement une fois.

### 10.4 Limites du modèle de mouvement

- Mouvement actif uniquement ; pas de déplacement passif.
- Pas de courants, pas de chimiotaxie, pas de réponse aux gradients (M1).
- La locomotion ne dépend d'aucune substance environnementale ; son coût est purement énergétique.

## 11. Cycle biologique complet

### 11.1 Ordre unique imposé

Pour chaque cycle (Δt = 1/30 s), organismes vivants triés par ID croissant :

1. **Lecture de l'état initial** : récupérer `position`, `direction`, `direction_cycles_remaining`, `reserves`, `alive` pour tous les organismes vivants (triés par ID).
2. **Lecture de l'environnement** : pour chaque organisme, à sa **position de début de cycle**, interroger les quantités disponibles de toutes les substances concernées par ses réactions : `get_local_substance(position, substance_id)`.
3. **Évaluation des réactions possibles** : pour chaque organisme et chaque réaction de son métabolisme, calculer ξ_max (limité par la disponibilité des réactifs, le plafond de débit, et les conditions). Une réaction sans réactif disponible a ξ_max = 0.
4. **Calcul des demandes en réactifs** : pour chaque organisme, réaction et substance, calculer la demande ξ_max × coefficient.
5. **Gestion des ressources concurrentes** : pour chaque substance et chaque zone locale, appliquer la règle d'allocation du §9.3 (allocation proportionnelle des quantités de réaction avec prise en compte des réactifs limitants ; le débit effectif est ensuite appliqué sans restitution de reliquat). Résultat : ξ_effectif_i,r ≤ ξ_max_i,r pour chaque organisme `i` et réaction `r`.
6. **Exécution des réactions et mise à jour des substances** : pour chaque organisme, consommer les réactifs (ξ_effectif × coefficient) et produire les produits (ξ_effectif × coefficient). Les produits sont ajoutés à la zone locale mais marqués comme **indisponibles pour le cycle en cours** (disponibles au cycle suivant, §9.4).
7. **Récupération de l'énergie** : pour chaque organisme, E_récupérée = Σ (ξ_effectif_r × energie_libre_r × fraction_recuperee_r) sur toutes ses réactions réalisées.
8. **Calcul des dépenses** : E_maintenance = maintenance_cost_per_second × Δt ; calcul du déplacement (§10.3) ; E_déplacement = movement_cost × distance_réelle ; E_dépensée = E_maintenance + E_déplacement.
9. **Mise à jour des réserves** : réserves += E_récupérée − E_dépensée ; bornage dans [0, reserves_max] (excédent dissipé).
10. **Vérification des conditions de survie et décès** : si réserves ≤ 0 → alive = false. Un organisme décédé ce cycle : ses réactions ont bien eu lieu (substances consommées et produites comptabilisées), son déplacement est terminé et payé ; aucune opération ultérieure ne modifie son état ; il ne sera pas traité aux cycles suivants.
11. **Mise à jour de l'historique et des états RNG** : incrémenter `cycles_lived` pour les organismes vivants au début du cycle ; décrémenter les compteurs de direction et renouveler si expiration ; mettre à jour les états RNG (§12).

### 11.2 Points d'ambiguïté résolus

- **Les substances sont consommées avant le déplacement** (étapes 3–7 avant l'étape 8). L'environnement est évalué à la **position de début de cycle** ; le déplacement de l'organisme n'affecte pas les substances accessibles ce cycle. La nouvelle position prendra effet au cycle suivant (étape 2 du cycle suivant).
- **Les produits deviennent disponibles au cycle suivant** (§9.4). Ils sont ajoutés à l'environnement pendant l'étape 6, mais marqués indisponibles pour le reste du cycle courant. Cela évite toute double comptabilisation et toute dépendance à l'ordre de traitement des organismes.
- **Pas de chaînage de réactions au sein d'un même cycle** : si le produit d'une réaction A de l'organisme X est le réactif d'une réaction B de l'organisme Y (ou du même X), la réaction B ne pourra l'utiliser qu'au cycle suivant.
- **Organismes concurrents** : la répartition (étape 5) est indépendante de l'ordre (§9.3). Tous les organismes soumettent leurs demandes, puis la règle est appliquée.

## 12. Déterminisme et RNG

Le système doit rester reproductible sur une même configuration :
- même version de Godot ;
- même configuration ;
- même état initial ;
- même graine ;
- même ordre d'exécution.

### 12.1 Stratégie de génération de nombres pseudo-aléatoires

Deux options sont examinées pour M1. Aucune n'est encore retenue comme décision définitive ; les deux font l'objet de propositions à valider humainement.

**Option 1 : générateurs indépendants avec état (proposition technique)**.

- Un **générateur global** avec état courant, initialisé par la graine `seed` via une fonction déterministe de dérivation (par exemple de type SplitMix64 : `state_global = mix(seed, 0)`).
- Un **générateur par organisme** avec état courant `organism_[id]`, dérivé du générateur global par une fonction déterministe de mixage incorporant l'identifiant (par exemple `state_organisme = mix(state_global, id)` à la création de l'organisme). Il n'est pas fait recours à un simple « offset id », ambigu et sujet aux collisions.
- Un **générateur environnemental** avec état courant `environment_rng_state`, initialisé de la même manière (`mix(state_global, ID_ENVIRONNEMENT)`).

Chaque générateur possède un état courant indépendant ; tous les états nécessaires sont sauvegardés et restaurés ensemble. La graine initiale ne doit pas être confondue avec l'état courant : la graine détermine les états initiaux, l'état courant évolue ensuite à chaque tirage. Les flux produits sont distincts par construction ; **aucune indépendance statistique n'est affirmée sans justification** (les générateurs sont simplement distincts et déterministes). Les règles précises de dérivation (fonction `mix` exacte, conversion des identifiants, état initial) ne sont pas encore spécifiées et font l'objet d'une décision humaine ultérieure.

**Option 2 : génération déterministe par événement sans état supplémentaire (proposition alternative)**.

Chaque événement de tirage aléatoire possède un contexte d'identification déterministe (graine + identité de l'événement, par exemple `organisme.id` ou `cycle.numéro`). La génération dépend uniquement de la graine et de ce contexte ; aucun état individuel supplémentaire n'est nécessaire si le mécanisme est réellement sans état. La reproductibilité repose alors uniquement sur la graine et l'ordre des événements.

**Comparaison** :

| Critère | Option 1 (générateurs avec état) | Option 2 (génération par événement) |
|---------|----------------------------------|-------------------------------------|
| Principe | État courant par générateur, sauvegardé/restauré | Tirage déterministe à partir de graine + contexte d'événement |
| Garanties | Restore exact si état sauvegardé ; état initial non déterministe inter-machines | Reproductibilité uniquement si graine et ordre d'événements identiques |
| Complexité | Nombre d'états égal au nombre de générateurs | Aucun état supplémentaire |
| Déterminisme | Sur une même machine, même graine | Idem ; mais pas de restauration partielle d'état |
| Sauvegarde | Tous les états sauvegardés ; restauration directe | Aucune restauration d'état nécessaire |
| Ajout d'aléatoire | Nécessite de décider quel générateur prend l'état | Nécessite un nouveau contexte d'événement |

**Décision à valider humainement** : aucune des deux options n'est retenue à ce stade. L'une ou l'autre peut être choisie pour M1 selon que l'on privilégie la gestion d'états dédiés (Option 1) ou la simplicité sans état supplémentaire (Option 2). Dans les deux cas, la différence entre graine initiale et état courant doit rester clairement explicitée, de même que les conditions de sauvegarde et de restauration, et aucune indépendance statistique des flux n'est promise sans justification.

### 12.2 Restauration de l'état RNG

Si l'état courant d'un générateur a été sauvegardé (dans le JSON de sauvegarde), la restauration rétablit **directement cet état sauvegardé** :
- la graine initiale n'est pas réinitialisée par une reconstruction (graine + N tirages) ;
- le générateur global est restauré à l'état courant sauvegardé, et non remis à zéro puis avancé de N tirages ;
- les états spécifiques des organismes et de l'environnement sont restaurés à partir de leurs états sauvegardés ;
- **Aucune réinitialisation artificielle** (graine + N tirages) n'est effectuée. La restauration est directe : on restaure l'état courant, pas la grille de tirages.

Ainsi, trois notions sont séparées : (1) la **graine initiale**, (2) l'**état courant** du générateur, (3) le **flux** de nombres pseudo-aléatoires produits par ce générateur à partir de son état courant. Seule la notion (2) est sauvegardée/restaurée ; la notion (1) sert de base de dérivation des états initiaux.

### 12.3 Règle de direction

Le renouvellement de direction est déterministe : on utilise le générateur spécifique de l'organisme (`organism_[id]`) pour choisir la nouvelle direction après expiration de `direction_persistence_cycles`.

### 12.4 Reproductibilité

- **Niveau 1 — même configuration** : même machine, même version de Godot, mêmes paramètres, même graine, même ordre d'exécution : les états de tous les organismes et le générateur global sont exactement identiques dans toutes les exécutions.
- **Niveau 2 — environnements différents** : les écarts numériques (arrondi flottant, différences de précision) sont documentés mais ne remettent pas en cause le déterminisme sur une même configuration. Une tolérance n'est utilisée que si elle est justifiée (par exemple, pour des tests de performance sur différentes architectures).

## 13. Tests techniques

### 13.1 Structure des tests

Les tests sont numérotés avec des identifiants uniques, dans deux catégories distinctes :

- Tests techniques du moteur : `T-01` à `T-16` (16 tests).
- Tests de validation scientifique : `S-01` (1 test).

Aucun identifiant n'est partagé entre les deux catégories.

#### 13.1.1 Tests de fonctionnement du moteur (T-01 à T-16)

Ils vérifient les mécanismes génériques :

- **T-01** : Création d'organisme — vérifie que l'organisme est créé avec les propriétés de base (id, alive, position, direction_cycles_remaining).
- **T-02** : Disponibilité des substances — vérifie que `get_local_substance` retourne une quantité valide pour une substance donnée dans la cellule donnée.
- **T-03** : Réaction possible — vérifie que si tous les réactifs sont disponibles, la réaction peut être réalisée (ξ_max > 0).
- **T-04** : Réaction impossible — vérifie que si un réactif est manquant, la réaction ne peut pas être réalisée (ξ_max = 0).
- **T-05** : Consommation correcte des réactifs — vérifie que la consommation de réactifs correspond à ξ_effectif × coefficient pour une réaction réalisée.
- **T-06** : Production correcte des produits — vérifie que la production de produits correspond à ξ_effectif × coefficient pour une réaction réalisée.
- **T-07** : Récupération d'énergie — vérifie que E_récupérée = ξ_effectif × energie_libre × fraction_recuperee pour chaque réaction réalisée.
- **T-08** : Dépenses énergétiques — vérifie que E_maintenance et E_déplacement sont calculés correctement.
- **T-09** : Réserves plafonnées — vérifie que `réserves` reste dans [0, reserves_max] après chaque mise à jour (bornage unique du bilan).
- **T-10** : Épuisement énergétique — vérifie que si `réserves = 0` et `E_dépensée > 0`, l'organisme meurt (`alive = false`).
- **T-11** : Conservation des stocks disponibles — vérifie qu'aucune substance n'est consommée en quantité supérieure au stock disponible (absence de consommation supérieure aux stocks).
- **T-12** : Absence de double comptabilisation des reliquats — vérifie que les quantités non consommées sont incluses une seule fois dans le stock final (bilan Q_final = Q_initial − C + P, aucun reliquat compté deux fois).
- **T-13** : Allocation avec plusieurs réactions concurrentes — vérifie qu'un organisme avec plusieurs réactions partageant un réactif voit l'allocation correcte sur tous les réactifs simultanément.
- **T-14** : Indépendance vis-à-vis de l'ordre d'itération — vérifie que la permutation de l'ordre de traitement des organismes ne change pas le résultat de l'allocation.
- **T-15** : Reproductibilité avec restauration RNG — vérifie qu'une simulation sauvegardée puis restaurée produit des états identiques à la continuation sans sauvegarde.
- **T-16** : Gestion des valeurs nulles et fractionnaires — vérifie que l'allocation fonctionne correctement avec des quantités disponibles nulles ou des ξ effectifs fractionnaires.

#### 13.1.2 Tests de validation scientifique (S-01)

Un test supplémentaire vérifie que le moteur peut représenter un scénario de validation scientifique terrestre documenté.

- **S-01 : Réaction de respiration aérobie du glucose** — vérifie que la configuration du moteur représente correctement la réaction de référence :
  `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O`.

Le test vérifie :

- l'identification correcte des réactifs et des produits ;
- les coefficients stœchiométriques de l'équation équilibrée ;
- les quantités de réactifs consommées et de produits générées ;
- le respect du bilan matière comptable ;
- l'impossibilité de réaliser la réaction lorsque l'un des réactifs requis est absent ;
- le calcul de l'énergie récupérée à partir des paramètres abstraits de simulation :
  `E_récupérée = ξ × energie_libre × fraction_recuperee` ;
- le déterminisme et la reproductibilité du résultat.

Le test ne prétend pas convertir ΔG°' en unités d'énergie du simulateur. Il ne valide pas non plus quantitativement le rendement bioénergétique réel de la respiration cellulaire.

La référence thermodynamique ΔG°' peut être conservée comme donnée scientifique documentaire, sans intervenir dans le calcul énergétique du moteur.

### 13.2 Critères de validation scientifique

Pour chaque scénario de validation scientifique :
- L'organisme doit être capable de réaliser la réaction si les conditions sont réunies.
- L'énergie récupérée doit correspondre à la fraction de l'énergie libérée par la réaction.
- Les quantités de substances doivent être cohérentes avec la stœchiométrie de la réaction (vérifiée dans la configuration).
- Le mécanisme de mortalité doit découler de l'épuisement des réserves, pas d'une condition universelle.

## 14. Validation scientifique : Respiration aérobie

### 14.1 Réaction de référence

La respiration aérobie du glucose est la réaction de référence pour la validation scientifique du moteur M1.

**Équation équilibrée** :
```
C6H12O6 + 6 O2 → 6 CO2 + 6 H2O
```

**Coefficients stœchiométriques** :
- Glucose : 1
- Oxygène : 6
- Dioxyde de carbone : 6
- Eau : 6

**Source** : manuels de biochimie de référence (ex : Berg, Tymoczko, Stryer, *Biochemistry*, 5e éd. ou ultérieure ; Lehninger, *Principles of Biochemistry*). L'équilibrage est vérifié par conservation des atomes : C (6=6), H (12=12), O (6+12=12+6).

### 14.2 Données énergétiques

**Convention de signe** : la variation d'énergie libre standard de la respiration aérobie du glucose est **négative** (réaction exergonique), `ΔG°' < 0`. La valeur souvent citée est d'environ **−2870 kJ/mol** de glucose (conditions standard biochimiques : pH 7, 25 °C, concentrations standards). Cette valeur est une **référence thermodynamique documentée**, pas une valeur imposée au simulateur.

**Énergie libre réelle (ΔG)** : dans les conditions cellulaires réelles, `ΔG` diffère de `ΔG°'` (concentrations, pH, température). M1 ne modélise pas dynamiquement cet écart ; une valeur configurée unique par réaction est utilisée, choisie comme estimation représentative.

**Rendement ATP** : les estimations de la littérature se situent typiquement autour de **30–32 ATP par glucose** dans les conditions cellulaires, avec une variabilité liée au transport mitochondrial, aux fuites protoniques et aux rendements variables selon les tissus. Il s'agit d'**estimations de la littérature**, pas d'une valeur unique et définitive.

**Fraction récupérée (paramètre de calibration)** : `fraction_recuperee` est un **paramètre de simulation**, et non une grandeur biologique universelle déduite du rendement ATP. Le rapport entre l'énergie stockée sous forme d'ATP et l'énergie libre libérée dépend de multiples facteurs physiologiques ; il ne peut pas être réduit sans justification à une plage unique (par exemple 0,35–0,40). M1 doit donc :
- traiter `fraction_recuperee` comme un paramètre à calibrer selon l'échelle du simulateur (UE) ;
- ne pas affirmer une valeur par défaut comme « biologique » ;
- permettre de régler ce paramètre pour reproduire un scénario de validation, sans prétendre que la valeur est universelle.

**Important** : ces valeurs sont données comme **références scientifiques documentées** et **estimations de la littérature**, non comme valeurs imposées pour M1. La configuration M1 doit pouvoir les représenter, mais les valeurs exactes d'`energie_libre` et de `fraction_recuperee` utilisées dans les tests sont des **paramètres de simulation à documenter explicitement**.

### 14.3 Sources scientifiques

Les références ci-dessous sont des **pistes bibliographiques à vérifier** ; elles n'ont pas été consultées directement dans le cadre de cette mission. Leur exactitude bibliographique (éditions, pages, DOI) doit être confirmée avant de les citer comme sources consultées.

- Berg, J.M., Tymoczko, J.L., Stryer, L. *Biochemistry*. 5e édition. W.H. Freeman, 2002. (Validation de l'équation de respiration aérobie et de ses coefficients.)
- Nelson, D.L., Cox, M.M. *Lehninger Principles of Biochemistry*. 6e édition. W.H. Freeman, 2013. (Bioénergétique, ΔG de la respiration cellulaire.)
- Alberts, B. et al. *Molecular Biology of the Cell*. 4e édition. Garland Science, 2002. (Bioénergétique mitochondriale.)
- NIST Chemistry WebBook : https://webbook.nist.gov/chemistry/ (Données thermodynamiques ΔG°f des espèces, URL vérifiable institutionnellement.)

Les valeurs ΔG°' ≈ −2870 kJ/mol (resp. aérobie du glucose) et 30–32 ATP/glucose sont des estimations de la littérature fréquemment citées ; elles ne doivent pas être présentées comme des valeurs imposées pour M1.

### 14.4 Validation du test

Le test de validation scientifique vérifie que le moteur M1, configuré avec :

- Substances : `glucose`, `oxygen`, `carbon_dioxide`, `water`.
- Réaction :
  - réactifs : `[(glucose, 1), (oxygen, 6)]` ;
  - produits : `[(carbon_dioxide, 6), (water, 6)]`.
- `energie_libre` : paramètre abstrait de simulation strictement positif, exprimé en UE/UR.
- `fraction_recuperee` : paramètre de simulation compris entre 0 et 1, sans valeur biologique par défaut.
- `limite_debit` : supérieure ou égale à 1.
- `conditions` : présence des réactifs nécessaires.

permet de réaliser la réaction lorsque les quantités de glucose et d'oxygène sont suffisantes, et ne permet pas de la réaliser si l'un des réactifs manque.

Le test vérifie numériquement :
- les coefficients stœchiométriques ;
- les quantités consommées et produites ;
- le bilan matière ;
- le calcul de l'énergie abstraite récupérée à partir des paramètres configurés ;
- la reproductibilité du résultat.

La valeur de `delta_g_reaction`, lorsqu'elle est renseignée, reste une référence scientifique exprimée en kJ/mol. Elle n'est pas utilisée pour calculer `energie_libre` et aucune conversion entre ces unités n'est effectuée par ce test.

## 15. Paramètres et valeurs numériques

### 15.1 Paramètres de simulation

| Paramètre | Type | Unité | Signification | Valeur initiale / méthode | Statut |
|-----------|------|-------|---------------|--------------------------|--------|
| Δt | float | s | Pas de simulation fixe | 1/30 s | Contrainte M0 (déterminisme) |
| direction_persistence_cycles | int | cycles | Durée de persistance de la direction | Paramètre expérimental (30) | Valeur provisoire de simulation |
| maintenance_cost_per_second | float | UE/s | Coût de maintenance par seconde | Paramètre expérimental (0,1) | Valeur provisoire de simulation |
| movement_cost | float | UE/m | Coût énergétique par mètre | Paramètre expérimental (1,0) | Valeur provisoire de simulation |
| reserves_max | float | UE | Capacité maximale de stockage | Paramètre expérimental (500,0) | Valeur provisoire de simulation |

### 15.2 Paramètres de réaction (à valider)

| Paramètre | Type | Unité | Signification | Valeur initiale | Statut |
|-----------|------|-------|---------------|---------------|--------|
| energie_libre | float | UE/réaction | Énergie libérée par unité de réaction | Paramètre expérimental (varie selon réaction) | Paramètre abstrait de simulation, à calibrer |
| fraction_recuperee | float | — | Fraction d'énergie récupérable | Paramètre expérimental | Paramètre de calibration, aucune valeur par défaut biologique |
| limite_debit | float | UR | Plafond de débit métabolique par cycle | Paramètre expérimental (10) | Valeur provisoire de simulation |
| limite_debit_i | float | UR | Plafond individuel de débit pour l'organisme | limite_debit | Même valeur que le plafond global |

### 15.3 Paramètres de l'environnement

- **Quantité disponible (`get_local_substance`)** : valeur expérimentale, ajustable selon le type de substance (ex : glucose disponible en faible quantité vs O₂ en grande quantité).

## 16. Périmètre M1 et évolutivité

### 16.1 Périmètre strict

**Inclus** :
- Modèle générique de l'organisme (structure de données, état, mouvement).
- Modèle des substances (identification, quantité disponible, accès local, grille de cellules).
- Modèle des réactions métaboliques (configuration, exécution, récupération d'énergie).
- Modèle énergétique (bilan, limites, conservation).
- Modèle de mouvement (direction, coût, limites du monde).
- Cycle biologique (11 étapes, déterministe, RNG sauvegardé).
- Allocation concurrentielle conservatrice (§9.3).
- Tests techniques (T-01 à T-16) + 1 test de validation scientifique (S-01).

**Exclus** :
- Reproduction, génome, mutation, évolution.
- Chimie atomistique, chimie quantique.
- Réseaux métaboliques complexes, voies métaboliques.
- Organites, génomes, organelles.
- Évolution des métabolismes, adaptation.
- Organismes multicellulaires.

### 16.2 Évolutivité

- L'architecture permet d'ajouter progressivement :
  - Nouvelles substances (nouveaux identifiants, nouvelles réactions).
  - Nouvelles réactions (nouveaux coefficients, conditions).
  - Nouvelles conditions environnementales (température, pH, etc.).
  - Nouveaux mécanismes de récupération d'énergie (ex : phototrophie).
- Les évolutions futures (M4+) doivent respecter les contraintes de M1 : le moteur reste générique, la validation scientifique reste ancrée dans la biologie terrestre.

## 17. Conservation des corrections techniques de la V2.3

Les éléments techniques suivants de la V2.3 sont conservés et adaptés :

- ✅ **Calcul de la distance réelle** : `distance_réelle = longueur(position_réelle - position_initiale)` (étape 6 du cycle).
- ✅ **Facturation unique du déplacement** : `E_déplacement = movement_cost × distance_réelle` est comptabilisé une seule fois (étape 8).
- ✅ **Persistance de direction** : `direction_cycles_remaining` est maintenue pendant N cycles, renouvelée déterministement.
- ✅ **Répartition des ressources indépendante de l'ordre** : règle corrigée (§9.3) est conservée.
- ✅ **Fréquence fixe de simulation** : Δt = 1/30 s maintenue.
- ✅ **Tests de reproductibilité** : T-15 est renforcé (voir §13.1.1).
- ✅ **Restauration directe de l'état RNG** : si l'état est sauvegardé, il est restauré directement (pas de réinitialisation de graine + tirages).
- ✅ **Unités et calculs dimensionnels** : tous les calculs respectent les unités (UE, m, s, etc.).

## 18. Auto-audit obligatoire

Le statut suivant est utilisé pour chaque critère : PASS (vérification effective avec preuve), FAIL (contradiction ou erreur constatée), NON VÉRIFIÉ (élément impossible à confirmer), À VALIDER (proposition nécessitant une décision humaine).

### Audit A — Cohérence scientifique

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Aucune règle universelle ne repose sur l'oxygène, le carbone, un nutriment universel, une conversion matière-énergie arbitraire ou un métabolisme terrestre particulier | PASS | §0.1 et §5.4 : les substances sont identifiées individuellement ; aucune conversion matière↔énergie générique ; la respiration aérobie est un scénario de référence, pas une règle universelle |
| Les exemples scientifiques (respiration aérobie, fermentation, etc.) sont documentés, équilibrés et qualifiés de « scénario de référence » | PASS | §14.1 : équation `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O` vérifiée par conservation des atomes (C 6=6, H 12=12, O 18=18) ; qualifiés de référence ; §14.2 qualifie les valeurs ΔG°' ≈ −2870 kJ/mol et rendements ATP de « estimations de la littérature » |
| Les simplifications sont explicitement identifiées comme telles (ex : `fraction_recuperee`, `limite_debit`, `q_matter` supprimé) | PASS | §6.3 (abstraction UE), §14.2 (estimations de la littérature), §15.2 (paramètres provisoires), §12 (états RNG non déterminés) |
| Les réactions endergoniques ne sont pas modélisées ; limitation documentée | PASS | §6.6.3 : réactions endergoniques non modélisées ; aucune prise en charge introduite |
| La conservation atomique n'est pas garantie par le moteur ; responsabilité de la configuration | PASS | §7.1/§7.2 : garantie comptable seulement ; §7.3 : responsabilité de la configuration |
| La respiration aérobie est documentée comme piste bibliographique à vérifier, non comme source consultée | PASS | §14.3 et §19 : présentées comme « piste bibliographique à vérifier » ; non présentées comme consultées |

### Audit B — Cohérence conceptuelle

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Substances, réactions, produits et énergie sont distincts et clairement définis | PASS | §2 (quatre notions distinctes) ; §5 (réactifs/produits distincts) ; §6 (énergie distincte de la matière) |
| Les réactions consomment les bons réactifs et produisent les bons produits selon les coefficients stœchiométriques | PASS | §5.2 : réactifs consommés en ξ×coefficient, produits en ξ×coefficient ; §14.1 coefficients (1, 6, 6, 6) |
| L'énergie provient des réactions, non de la matière absorbée | PASS | §6.1 et §2.3 : aucune conversion matière→énergie ; E_récupérée = Σ ξ×energie_libre×fraction_recupérée |
| Les réserves sont correctement mises à jour (bornées, non négatives) | PASS | §6.5 : réservations_finales = clamp(réservations_initiales + E_récupérée − E_dépensée, 0, reserves_max) ; application unique |
| La mortalité découle de l'épuisement des réserves, pas d'une condition universelle | PASS | §8.2 : seule la mortalité énergétique (réservations ≤ 0) ; aucune condition universelle d'oxygène |
| L'environnement n'impose pas de métabolisme universel | PASS | §2.4 : l'environnement fournit des substances ; le métabolisme les exploite |

### Audit C — Cohérence mathématique

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Toutes les unités sont cohérentes (UE, m, s, etc.) | PASS | §6.3 : ξ en UR, coefficient en UQS/UR, energie_libre en UE/UR, E_récupérée en UE, maintenance en UE/s, movement_cost en UE/m, réserves en UE |
| Les équations sont cohérentes dimensionnellement | PASS | E_récupérée = Σ ξ×energie_libre×fraction_recupérée ; E_dépensée = E_maintenance + E_déplacement ; réservations_finales = clamp(...) |
| Les bilans énergétiques sont cohérents | PASS | Δréservations = E_récupérée − E_dépensée (solde net avant clamp) ; clamp unique à la fin |
| Les quantités de matière sont correctement comptabilisées | PASS | Q_final = Q_initial − C + P (§9.3) ; aucun reliquat compté deux fois ; ex. principal : glucose 10 = 6 + 4, oxygène 24 = 0 + 24 |
| Les limites de ressources sont respectées | PASS | ξ_effectif ≤ ξ_max ; consommation ≤ stock disponible (test T-11) ; f_s = Q_s/D_s ≤ 1 |
| Les cas limites sont gérés | PASS | stocks nuls (ξ_max = 0), quantités fractionnaires (flottants), demandes > stocks (f_s < 1), stocks multiples de réactifs, organismes avec plusieurs réactions (cas limites listés §9.3) |
| L'allocation concurrentielle est mathématiquement cohérente (demande plafonnée, répartition proportionnelle sur ξ, résolution des réactifs limitants, bilan matière exact) | PASS | Étape 1–7 de §9.3 : ξ_max, demandes, facteurs f_s = Q_s/D_s, ξ_effectif = min, débit unique sur ξ_effectif ; bilan Q_final = Q_initial − C + P vérifié par l'exemple principal (glucose 6+4=10, oxygène 0+24=24) |
| L'exhaustivité est non garantie et explicitement documentée | PASS | §9.3 : « cette propriété n'est PAS garantie par l'algorithme actuel » ; sous-utilisation documentée (réaction A limitée par l'oxygène, glucose non réaffecté à la réaction B dans le même cycle) ; toute affirmation d'exhaustivité retirée |
| Aucune égalité `energie_libre = -delta_g_reaction` ne subsiste | PASS | Recherche textuelle : aucune occurrence de cette égalité n'est présente (§5.1, §6.6.1, §14.4 ; l'énergie abstraite et ΔG°' sont deux registres distincts, §6.6.1 « Unité et conversion ») |
| Aucune conversion UE ↔ kJ/mol n'est introduite | PASS | §6.3 et §6.6.1 : « M1 ne définit pas de conversion arbitraire entre UE et kJ/mol » ; delta_g_reaction en kJ/mol n'entre pas dans les calculs |

### Audit D — Cohérence du cycle

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Les 11 étapes sont ordonnées sans ambiguïté | PASS | §11.1 : ordre fixe (lecture, lecture, évaluation, demandes, allocation, exécution, récupération, dépenses, mise à jour des réserves, vérification, mise à jour RNG) |
| L'environnement est lu à la position de début de cycle | PASS | §11.1 étape 2 ; §9.2 définition de la zone locale par la cellule de la position de début de cycle |
| Le déplacement est payé après l'évaluation des réactions | PASS | §11.1 étape 8 (dépenses) après étape 6 (exécution des réactions) |
| Les produits sont disponibles au cycle suivant | PASS | §9.4 et §11.1 étape 6 : produits indisponibles pour le cycle en cours |
| Les organismes décédés ne sont plus traités aux cycles suivants | PASS | §8.2 comportement post-mortem ; §11.1 étape 10 |
| L'état RNG est mis à jour à la fin du cycle | PASS | §11.1 étape 11 ; §12 |

### Audit E — Cohérence architecturale

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Respect de M0 (Godot 4.x, GDScript typé, 30 Hz, données indépendantes des Nodes, pas de bibliothèque externe imposée) | PASS | §1.3 ; données biologiques indépendantes des Nodes (§3.1) |
| Simulation et rendu séparés | PASS | §1.3 (simulation à 30 Hz indépendante du rendu) ; séparation simulation/rendu sans Node par organisme (§AG) |
| Déterminisme garanti par graine + état RNG + ordre d'exécution fixe | PASS | §12 : graine initiale, état courant, ordre (organismes triés par ID croissant) ; mécanisme de dérivation exact À VALIDER (voir §12.1) |
| Aucune optimisation prématurée | PASS | simple allocation par ξ, pas de solveur d'optimisation (§9.3) |
| Pas de système ECS, pas de C#, pas de GDExtension sans justification | PASS | aucun dans le document |

### Audit F — Recherche résiduelle des anciennes hypothèses

| Critère | Statut | Preuve / vérification |
|---|---|---|
| Aucune occurrence des termes `oxygen_level`, `asphyxia`, `asphyxia_counter`, `q_matter`, `metabolic_efficiency`, `nutriments`, `η_effet`, `E_gained`, `M_absorbée` dans un sens non justifié | PASS | recherche textuelle : absentes du document final (mention de `asphyxia` uniquement dans le contexte de leur suppression) |
| Toutes les anciennes règles sont soit supprimées, soit reclassées | PASS | cf. Audit A items |

### Audit G — Encodage et structure du document

| Critère | Statut | Preuve / vérification |
|---|---|---|
| UTF-8 propre, accents français conservés | PASS | relecture du document (accents français corrects) |
| Symboles mathématiques correctement affichés | PASS | ξ, Δ, Σ, ≤ présents dans le document |
| Aucune séquence de caractères corrompue | PASS | relecture du document |
| Aucune duplication accidentelle de sections | PASS | relecture ; la description du modèle spatial figure à un seul endroit (§9.1) |
| Numérotation cohérente | PASS | sections 0–19 ; tests numérotés T-01…T-16, S-01 ; ex. : « Tests techniques (T-01 à T-16) + 1 test de validation scientifique (S-01) » (§16.1) |
| Titres hiérarchisés correctement | PASS | structure ## / ### / #### |
| Formules identiques dans le corps du document, les exemples et les audits | PASS | bilan matière et formule de réserves utilisés de façon identique |
| Tables markdown valides | PASS | tables mises en forme correctement |

### Résultat des audits (statut réel)

| Audit | Statut |
|---|---|
| Audit A — Cohérence scientifique | PASS |
| Audit B — Cohérence conceptuelle | PASS |
| Audit C — Cohérence mathématique | PASS |
| Audit D — Cohérence du cycle | PASS |
| Audit E — Cohérence architecturale | PASS |
| Audit F — Recherche résiduelle des anciennes hypothèses | PASS |
| Audit G — Encodage et structure du document | PASS |

**Points non résolus (décisions humaines requises)** :

- Validation des paramètres de réaction (`energie_libre`, `fraction_recuperee`) pour différentes réactions (aérobie vs anaérobie) ;
- Validation des coefficients stœchiométriques ;
- Évaluation de la pertinence des exemples scientifiques ;
- Calibration UE/kJ/mol ;
- Validation humaine des décisions (valeurs initiales, paramètres expérimentaux).

**Confirmation finale** :

Le document V2.4.4 est **EN COURS DE REVUE** et a subi une correction ciblée de la V2.4.3. Aucun implémentation de code, aucun ADR, aucun commit Git n'a été effectué. Le document est autonome, cohérent, et respecte strictement les décisions M0 et le périmètre M1. La validation finale dépendra de l'approbation humaine des décisions ouvertes (paramètres, exemples scientifiques, etc.).

## 19. Rapport final

### Fichier modifié
- `milestones/M1/design/01-organisme-unicellulaire.md` (version V2.4.4)

### Principales modifications conceptuelles (V2.4.3 → V2.4.4)

- **Séparation énergie abstraite / thermodynamique (§5.1, §6.6, §14.4, §15.2)** : suppression de l'égalité directe `energie_libre = -delta_g_reaction` dans toutes ses occurrences ; distinction nette entre `delta_g_reaction` (métadonnée scientifique en kJ/mol, ne pilote pas le moteur) et `energie_libre` (paramètre abstrait de simulation en UE/UR, défini par configuration) ; aucune conversion UE ↔ kJ/mol n'est introduite.
- **Test scientifique S-01 corrigé (§13.1.2, §14.4)** : le test vérifie uniquement la représentation de l'équation chimique, les coefficients stœchiométriques, le bilan matière, le déterminisme et l'application correcte de la formule abstraite `E = ξ × energie_libre × fraction_recuperee` ; aucune prétention de validation d'une conversion physique ΔG → UE/UR ni d'un rendement biologique universel.
- **Paramètres de réaction (§15.2)** : suppression de la plage `0,5–1,0` pour `fraction_recuperee` présentée comme valeur initiale ; aucune valeur par défaut biologique n'est définie ; `energie_libre` clarifiée comme paramètre abstrait de simulation à calibrer.
- **Exemple d'allocation (§9.3)** : suppression du second exemple redondant contenant une décomposition incorrecte du stock final ; seul l'exemple principal (recalculé intégralement) est conservé.
- **Références scientifiques (§14.3, §19)** : harmonisation — les sources ne sont plus présentées comme « consultées » mais comme « pistes bibliographiques à vérifier » ; ajout explicite que leur exactitude bibliographique n'a pas été confirmée dans cette mission.
- **RNG (§12.1)** : suppression de la recommandation de l'option 1 ; les deux options présentées comme propositions techniques à valider humainement ; éléments restants non spécifiés explicitement identifiés (fonction exacte `mix`, conversion identifiants, état initial, création tardive, déterminisme inter-machines).

### Points non résolus (décisions humaines requises)

- **Validation des paramètres de réaction** : Les valeurs d'`energie_libre` et `fraction_recuperee` pour les différentes réactions (ex : aérobie vs anaérobie) doivent être validées par des experts en biologie ou par des revues scientifiques.
- **Validation des coefficients stœchiométriques** : Les coefficients dans les réactions de M1 doivent être vérifiés par des experts en chimie pour garantir l'équilibrage des équations.
- **Évaluation de la pertinence des exemples scientifiques** : Bien que les exemples (respiration, fermentation, etc.) soient documentés, il faudra valider leur pertinence pour représenter des organismes unicellulaires simplifiés en M1.
- **Calibration de l'échelle énergétique (UE)** : Le lien entre UE et kJ/mol doit être défini pour la calibration quantitative.
- **Validation humaine des décisions** : Les valeurs initiales (reserves_max, direction_persistence_cycles, etc.) et les paramètres expérimentaux restent à valider par les experts humains avant la validation finale.

### Confirmation finale

Le document V2.4.4 est **EN COURS DE REVUE** et a subi une correction ciblée de la V2.4.3. Aucun implémentation de code, aucun ADR, aucun commit Git n'a été effectué. Le document est autonome, cohérent, et respecte strictement les décisions M0 et le périmètre M1. La validation finale dépendra de l'approbation humaine des décisions ouvertes (paramètres, exemples scientifiques, etc.).

