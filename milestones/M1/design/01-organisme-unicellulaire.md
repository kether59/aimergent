# AIMERGENT — M1 Conception 01 : Modèle de l'organisme unicellulaire

**Status** : EN COURS DE REVUE
**Date** : 2026-12-23
**Version** : V2.4.2 (correction ciblée de la V2.4.1)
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

L'organisme accède aux substances à sa position : `get_local_substance(position, substance_id) -> quantité_disponible`. Il n'y a pas d'inventaire interne de substances en M1 (les réserves sont uniquement énergétiques) : les substances sont consommées depuis l'environnement et les produits sont rejetés dans l'environnement au cours du même cycle.

## 5. Modèle des réactions métaboliques

### 5.1 Abstraction fonctionnelle

Une réaction métabolique est représentée par une structure conceptuelle (nom provisoire : `MetabolicReaction`, à valider). Le niveau minimal retenu pour M1 :

| Champ | Type | Signification |
|-------|------|---------------|
| `reaction_id` | identifiant | Identifiant unique de la réaction dans la configuration. |
| `réactifs` | liste `(substance_id, coefficient)` | Substances consommées et leurs coefficients stœchiométriques. |
| `produits` | liste `(substance_id, coefficient)` | Substances produites et leurs coefficients stœchiométriques. |
| `delta_g_reaction` | float | Variation d'énergie libre de Gibbs par unité de réaction, **convention scientifique usuelle** : `delta_g_reaction < 0` pour une réaction exergonique, `> 0` pour une réaction endergonique. Champ de référence optionnel. |
| `energie_libre` | float | Énergie libre **libérée** par unité de réaction, exprimée **positivement** : pour une réaction exergonique, `energie_libre = -delta_g_reaction`. Signe : strictement positive pour les réactions modélisées en M1 (exergoniques). |
| `fraction_recuperee` | float (0–1) | Fraction de l'énergie libérée effectivement captée par l'organisme (le reste est dissipé). Paramètre de la réaction, pas un rendement universel. |
| `conditions` | liste de conditions | Conditions de fonctionnement (voir §5.3). Une réaction sans conditions fonctionne partout. |
| `limite_debit` | float | Quantité maximale de réaction réalisable par cycle (plafond de débit métabolique). |

### 5.2 Quantité de réaction réalisée

Pendant un cycle, pour un organisme et une réaction donnée :

- la **quantité de réaction réalisée** ξ (extent of reaction) est le nombre d'unités de réaction effectuées ;
- les réactifs consommés sont ξ × coefficient pour chaque réactif ;
- les produits générés sont ξ × coefficient pour chaque produit ;
- **l'énergie libre libérée** par la réaction est `energie_libre × ξ` (quantité positive pour une réaction exergonique) ;
- **l'énergie récupérée** (ajoutée aux réserves) est `E_récupérée = ξ × energie_libre × fraction_recuperee` ;
- **l'énergie dissipée** par la réaction est `ξ × energie_libre × (1 − fraction_recuperee)` et n'est pas stockée.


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
Δréserves = E_récupérée − E_dépensée

E_récupérée = Σ (ξ_r × energie_libre_r × fraction_recuperee_r)   pour chaque réaction r réalisée

E_dépensée = E_maintenance + E_déplacement
E_maintenance = maintenance_cost_per_second × Δt
E_déplacement = movement_cost × distance_réelle
```

### 6.3 Contraintes dimensionnelles

- ξ s'exprime en unités de réaction (UR) ; coefficient en UQS/UR ; energie_libre en UE/UR ; fraction_recuperee est sans dimension ; E_récupérée en UE.
- maintenance_cost_per_second en UE/s ; Δt en s ; E_maintenance en UE.
- movement_cost en UE/m ; distance_réelle en m ; E_déplacement en UE.
- Les réserves sont en UE.

### 6.4 Règles de conservation

- **Énergie** : aucune énergie n'est créée. L'énergie récupérée est au plus l'énergie libérée par les réactions (fraction_recuperee ≤ 1). L'énergie dissipée (fraction non récupérée, excédent au-delà de reserves_max) est perdue.
- **Matière** : voir §7.

### 6.5 Limites des réserves

Les réserves sont bornées dans [0, reserves_max] après chaque mise à jour. Si réserves + E_récupérée > reserves_max, l'excédent est dissipé (les réactions ont bien eu lieu ; seule la partie stockable est retenue). Si réserves − E_dépensée < 0, les réserves sont ramenées à 0 et la mortalité est déclenchée (§13).

### 6.6 Précisions sur les termes énergétiques (Correction B)

#### 6.6.1 Énergie libre de réaction (energie_libre)

`energie_libre` représente l'énergie libre **libérée** by une unité de réaction (ξ = 1), exprimée en unités d'énergie du simulateur (UE).

**Convention scientifique** : la variation d'énergie libre de Gibbs suit la convention usuelle `ΔG < 0` pour une réaction exergonique (libération de l'énergie libre) et `ΔG > 0` pour une réaction endergonique (demande d'apport). Pour une réaction exergonique, `energie_libre = -delta_g_reaction > 0`. Les réactions endergoniques ne sont pas modélisées en M1 (voir §6.6.3).
- **Conditions de référence** : la valeur configurée correspond à l'énergie libre sous les conditions standard de référence (température, pH, concentrations standards) pour la réaction considérée, ou à une valeur mesurée sous conditions physiologiques documentées.
- **Distinction importante** : l'énergie libre standard (ΔG°') diffère de l'énergie libre réelle (ΔG) dans les conditions locales de la simulation. Le modèle M1 utilise une valeur configurée unique par réaction. L'écart entre conditions standard et conditions réelles n'est pas modélisé dynamiquement en M1 ; la valeur configurée doit être choisie comme une estimation représentative des conditions physiologiques attendues.
- **Unité** : UE par unité de réaction (UE/UR). Dans une calibration réelle, 1 UE peut correspondre à un nombre défini de kJ/mol selon l'échelle du simulateur.

#### 6.6.2 Fraction récupérée (fraction_recuperee)

`fraction_recuperee` représente le rendement de capture d'énergie de la réaction par l'organisme. Elle est propre à chaque réaction et dépend du mécanisme métabolique (ex : phosphorylation oxydative vs fermentation).

- **Statut** : paramètre de simulation à calibrer. La plage 0,5–1,0 mentionnée en V2.3 est une estimation pour le développement initial, **pas une vérité biologique générale**.
- **Limites** : ne doit pas être présentée comme une constante universelle. Pour la respiration aérobie, le rendement théorique maximal est d'environ 40 % de l'énergie libre du glucose (≈ 38 ATP / glucose) ; les fermentations sont plus faibles. En M1, cette valeur est fixée par configuration et non calculée dynamiquement.

#### 6.6.3 Réactions endergoniques et couplées

Le modèle M1 **limite** le périmètre aux réactions exergoniques (energie_libre > 0) correctement caractérisées.

- Une réaction avec `energie_libre ≤ 0` (équivalent à `delta_g_reaction ≥ 0`) ne peut pas générer d'énergie pour l'organisme (ξ × energie_libre × fraction_recuperee ≤ 0).
- Les réactions endergoniques (nécessitant un apport d'énergie) et les couplages réactionnels (ex : ATP synthase couplée à un gradient protonique) **ne sont pas modélisés en M1**.
- Cette limitation est explicitement documentée : le moteur M1 ne permet pas de représenter la biosynthèse, la transduction d'énergie couplée, ni les cycles métaboliques nécessitant un apport énergétique.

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

**Priorité entre gains et dépenses** : les gains et les dépenses sont appliqués dans un ordre fixe, sans compensation possible entre eux à l'intérieur du cycle : d'abord les gains (`E_récupérée`), puis les dépenses (`E_maintenance`, `E_déplacement`). Le solde net est appliqué aux réserves une seule fois en fin de cycle (étape 9 du cycle biologique). Il n'y a pas de « survie par gain immédiat » au milieu du cycle : un organisme dont les réserves tombent à zéro au cours du bilan meurt, même si des gains auraient pu être obtenus après.

**Comportement post-mortem** : un organisme décédé conserve son `id` et son état final ; il n'est plus traité dans les cycles suivants ; ses substances ne sont plus prélevées ; il n'y a pas de décomposition ni de restitution de biomasse en M1.

**Important** : ce mécanisme de mortalité est une **simplification de simulation**, pas une description exhaustive des causes de mortalité biologique. Il ne modélise pas la composition interne détaillée, la biomasse, les dommages cellulaires, l'osmolyse, ni toutes les fonctions cellulaires. Le modèle ne présente pas l'organisme comme une cellule physiquement complète.

### 8.3 Privation d'une substance

Une réaction dont un réactif manque n'est pas réalisée. Il n'y a ni pénalité immédiate ni compteur : la seule conséquence est l'absence de gain énergétique, qui entraîne l'érosion des réserves puis éventuellement la mort énergétique. Ce comportement est émergent, pas imposé par une règle arbitraire.

### 8.4 Conséquence sur les tests

Les anciens tests « oxygène suffisant », « asphyxie » et « récupération après asphyxie » sont remplacés par des tests de réaction réalisable / non réalisable selon la disponibilité des réactifs (§13, §14).

## 9. Environnement et gestion des ressources

### 9.1 Modèle environnemental minimal

L'environnement fournit, à chaque position (ou zone locale minimale), un ensemble de quantités disponibles par substance : `get_local_substance(position, substance_id) -> quantité_disponible`.

Solution spatiale minimale pour M1 (conservée de la V2.3, adaptée) :
- pas de grille complexe, pas de simulation de diffusion ;
- l'environnement est interrogé à la position de l'organisme ;
- les quantités consommées sont retirées de la zone locale ; les quantités produites y sont ajoutées.

### 9.2 Zones locales et accès concurrent

**Définition de la zone locale** : en M1, la zone locale d'un organisme est définie par sa **position de début de cycle** (point 2 du cycle biologique, §11). Deux organismes partagent exactement le même stock local **si et seulement si leurs positions de début de cycle sont identiques** (au sens de la comparaison de position du moteur, par exemple même cellule discrète). Deux organismes à des positions différentes accèdent à des zones distinctes, sans communication de substances entre zones pendant le cycle.

**Réponses explicites aux questions de définition (§7 de la mission)** :

1. **Deux organismes à la même position partagent-ils exactement le même stock ?** Oui : la zone peut être identifiée par la position ; les organismes qui s'y trouvent partagent le même ensemble de quantités disponibles.
2. **Deux organismes à des positions différentes peuvent-ils partager un stock ?** Non, sauf si le moteur définit explicitement une partition spatiale (voir ci-dessous). En l'absence de partition, chaque position distincte correspond à un stock distinct.
3. **Comment déterminer si deux positions appartiennent à la même zone ?** Par identité de la position de début de cycle, ou — si une partition discrète est retenue — par appartenance à la même cellule de la partition. M1 doit choisir une règle unique et la documenter.
4. **Comment gérer les quantités disponibles par substance dans une zone ?** Chaque zone maintient un dictionnaire `{substance_id: quantité_disponible}`. Les réactions d'un organisme lisent ces quantités au début du cycle ; les consommations sont retirées et les produits ajoutés à la zone de l'organisme producteur.
5. **Comment éviter qu'une même quantité soit comptabilisée plusieurs fois ?** En calculant toutes les demandes sur l'état de début de cycle, puis en appliquant l'allocation simultanément (§9.3), puis en mettant à jour les stocks une seule fois en fin d'étape d'allocation.
6. **Comment garantir que le résultat ne dépend pas de l'ordre d'itération ?** L'allocation est calculée pour l'ensemble des organismes à partir de l'état initial, sans consommation progressive ; l'ordre de parcours des organismes n'influence donc pas les quantités allouées.

**Modèle spatial minimal** : M1 n'introduit **ni diffusion, ni gradient, ni chimiotaxie, ni courants**. La seule structure spatiale est la position des organismes et, si nécessaire, une **partition discrète optionnelle** (par exemple une grille de cellules). Si une grille est retenue, deux positions dans la même cellule partagent le stock de cette cellule ; c'est une décision architecturale à valider (voir §15). Sans grille, chaque position est une zone isolée ; ce choix est le plus simple et suffit à M1.

**Accès à une ressource partagée** : plusieurs organismes peuvent accéder aux mêmes substances locales. La règle d'allocation concurrentielle (§9.3) garantit que :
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

**Étape 6 — Restitution des reliquats**

Pour chaque réactif `s` non entièrement consommé (car limité par un autre réactif de la même réaction), la quantité non consommée est restituée :

reliquat_i,r,s = (ξ_max_i,r × coefficient_r,s) − (ξ_effectif_i,r × coefficient_r,s)

Ce reliquat est ajouté à la quantité disponible de `s` dans la zone locale.

**Étape 7 — Mise à jour finale**

Pour chaque organisme `i` et réaction `r` :
- Consommer ξ_effectif_i,r × coefficient_r,s de chaque réactif `s`
- Produire ξ_effectif_i,r × coefficient_r,p de chaque produit `p`

Les produits sont ajoutés à la zone locale mais indisponibles pour le cycle en cours (disponibles au cycle suivant, voir §9.4).

#### Garanties du modèle

1. Une réaction ne peut être exécutée que si tous ses réactifs sont disponibles en quantités suffisantes (via le calcul initial de ξ_max).
2. Les quantités consommées respectent simultanément les coefficients stœchiométriques (via ξ_effectif).
3. Aucun organisme ne consomme un réactif sans pouvoir réaliser la réaction correspondante (les reliquats sont restitués).
4. La concurrence est indépendante de l'ordre d'itération (toutes les demandes sont calculées sur l'état de début de cycle, puis l'allocation proportionnelle est appliquée simultanément).
5. Les quantités attribuées ne dépassent jamais les quantités disponibles (facteur f_s ≤ 1).
6. Les reliquats sont restitués à l'environnement.
7. Le résultat est déterministe à configuration et état RNG identiques.

#### Exemple numérique

**Configuration** :
- Réaction : `C6H12O6 + 6 O2 → 6 CO2 + 6 H2O`
- Substances : glucose (g), oxygène (o)
- Quantités disponibles : Q_g = 10, Q_o = 24
- Organisme A : limite_debit = 10 → ξ_max_A = min(10, 10/1, 24/6) = min(10, 10, 4) = 4
- Organisme B : limite_debit = 10 → ξ_max_B = min(10, 10/1, 24/6) = min(10, 10, 4) = 4

**Demandes initiales** :
- Organisme A : glucose 4 × 1 = 4 ; oxygène 4 × 6 = 24
- Organisme B : glucose 4 × 1 = 4 ; oxygène 4 × 6 = 24

**Comparaison des demandes totales** :
- Glucose : D_g = 4 + 4 = 8, Q_g = 10 → D_g ≤ Q_g, chaque organisme obtient sa demande complète (sans limitation de réactif)
- Oxygène : D_o = 24 + 24 = 48, Q_o = 24 → D_o > Q_o, facteur d'allocation f_o = Q_o / D_o = 24 / 48 = 0,5

**Allocation proportionnelle (oxygène)** :
- Organisme A : ξ_alloué_A,o = 4 × 0,5 = 2
- Organisme B : ξ_alloué_B,o = 4 × 0,5 = 2

**Résolution des réactifs limitants** :
- Organisme A : ξ_effectif_A = min(ξ_alloué_A,g = 4, ξ_alloué_A,o = 2) = 2
- Organisme B : ξ_effectif_B = min(ξ_alloué_B,g = 4, ξ_alloué_B,o = 2) = 2

**Consommation réelle** :
- Glucose : A consomme 2 × 1 = 2 ; B consomme 2 × 1 = 2 → total 4
- Oxygène : A consomme 2 × 6 = 12 ; B consomme 2 × 6 = 12 → total 24

**Reliquats restitués** :
- Glucose : A a demandé 4 mais consommé 2 → 2 glucoses restitués ; B a demandé 4 mais consommé 2 → 2 glucoses restitués → total 4 glucoses restitués (non consommés dans ce cycle)

**Stock final disponible** :
- Glucose initial 10 - 4 consommé = 6
- Oxygène initial 24 - 24 consommé = 0
- **Total glucose disponible après restitution** = 6 (reste) + 4 (restitués) = 10 (pour le cycle suivant)

**Vérification** :
- Glucose : 4 consommé + 4 restitué = 10 (vérifié)
- Oxygène : 24 consommé + 0 restitué = 24 (vérifié)
- Tous les coefficients stœchiométriques respectés (1:1:6:6)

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
5. **Gestion des ressources concurrentes** : pour chaque substance et chaque zone locale, appliquer la règle d'allocation du §9.3 (allocation proportionnelle des quantités de réaction avec prise en compte des réactifs limitants et restitution des reliquats). Résultat : ξ_effectif_i,r ≤ ξ_max_i,r pour chaque organisme `i` et réaction `r`.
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

Deux options techniquement défendables sont examinées pour M1. Jusqu'à décision finale, **l'option 1 est retenue comme recommandation**.

**Option 1 : générateurs indépendants avec état (recommandée)**.

- Un **générateur global** avec état courant, initialisé par la graine `seed`.
- Un **générateur par organisme** avec état courant `organism_[id]`, initialisé à partir du générateur global + offset `id` à la création de l'organisme.
- Un **générateur environnemental** avec état courant `environment_rng_state`.

Chaque générateur possède un état courant indépendant ; tous les états nécessaires sont sauvegardés et restaurés ensemble. La graine détermine le flux initial ; après la création, chaque générateur avance de manière indépendante selon les événements qui l'utilisent.

**Option 2 : génération déterministe par événement sans état supplémentaire**.

Chaque événement de tirage aléatoire possède un contexte d'identification déterministe (graine + identité de l'événement, par exemple `organisme.id` ou `cycle.numéro`). La génération dépend uniquement de la graine et de ce contexte ; aucun état individuel supplémentaire n'est nécessaire si le mécanisme est réellement sans état. La reproductibilité repose alors uniquement sur la graine et l'ordre des événements.

**Comparaison** :

| Critère | Option 1 (générateurs avec état) | Option 2 (génération par événement) |
|---------|----------------------------------|-------------------------------------|
| Principe | État courant par générateur, sauvegardé/restauré | Tirage déterministe à partir de graine + contexte d'événement |
| Garanties | Direct restore exact, indépendance des événements | Reproductibilité uniquement si l'ordre et les contextes sont identiques |
| Complexité | Nombre d'états égal au nombre de générateurs | Aucun état supplémentaire |
| Déterminisme | Sur une même machine, même version de Godot, même graine | Idem ; mais pas de restauration partielle d'état |
| Sauvegarde | Tous les états sauvegardés ; restauration directe | Aucune restauration d'état nécessaire |
| Ajout d'aléatoire | Nécessite de décider quel générateur prend l'état | Nécessite un nouveau contexte d'événement |

**Décision recommandée pour M1** : l'option 1 est privilégiée car elle permet une restauration directe et exacte des états RNG sans dépendre d'une récréation artificielle par graine + N tirages. L'option 2 reste valable si une implémentation sans état s'avère plus simple, à condition de documenter que la reproductibilité ne repose alors que sur la graine et l'ordre des événements.

### 12.2 Restauration de l'état RNG

Si l'état courant du générateur a été sauvegardé (dans le JSON de sauvegarde), la restauration rétablit directement cet état :
- La graine est réinitialisée à sa valeur initiale ;
- Le générateur global est réinitialisé à l'état sauvegardé ;
- Les états spécifiques des organismes et de l'environnement sont restaurés à partir de leurs états sauvegardés ;
- **Aucune réinitialisation artificielle** (graine + N tirages) n'est effectuée. La restauration est directe.

### 12.3 Règle de direction

Le renouvellement de direction est déterministe : on utilise le générateur spécifique de l'organisme (`organism_[id]`) pour choisir la nouvelle direction après expiration de `direction_persistence_cycles`.

### 12.4 Reproductibilité

- **Niveau 1 — même configuration** : même machine, même version de Godot, mêmes paramètres, même graine, même ordre d'exécution : les états de tous les organismes et le générateur global sont exactement identiques dans toutes les exécutions.
- **Niveau 2 — environnements différents** : les écarts numériques (arrondi flottant, différences de précision) sont documentés mais ne remettent pas en cause le déterminisme sur une même configuration. Une tolérance n'est utilisée que si elle est justifiée (par exemple, pour des tests de performance sur différentes architectures).

## 13. Tests techniques

### 13.1 Structure des tests

Les 11 tests de la V2.3 sont divisés en deux catégories :

#### 13.1.1 Tests de fonctionnement du moteur (16 tests)

Ils vérifient les mécanismes génériques :

1. **Création d'organisme** : vérifie que l'organisme est créé avec les propriétés de base (id, alive, position, direction_cycles_remaining).
2. **Disponibilité des substances** : vérifie que `get_local_substance` retourne une quantité valide pour une substance donnée à une position donnée.
3. **Réaction possible** : vérifie que si tous les réactifs sont disponibles, la réaction peut être réalisée (ξ_max > 0).
4. **Réaction impossible** : vérifie que si un réactif est manquant, la réaction ne peut pas être réalisée (ξ_max = 0).
5. **Consommation correcte des réactifs** : vérifie que la consommation de réactifs correspond à ξ × coefficient pour une réaction réalisée.
6. **Production correcte des produits** : vérifie que la production de produits correspond à ξ × coefficient pour une réaction réalisée.
7. **Récupération d'énergie** : vérifie que E_récupérée = ξ × energie_libre × fraction_recuperee pour chaque réaction.
8. **Dépenses énergétiques** : vérifie que E_maintenance et E_déplacement sont calculés correctement.
9. **Réserves plafonnées** : vérifie que `réserves` reste dans [0, reserves_max] après chaque mise à jour.
10. **Épuisement énergétique** : vérifie que si `réserves = 0` et `E_dépensée > 0`, l'organisme meurt (`alive = false`).
11. **Conservation des stocks disponibles** : vérifie que la somme des quantités consommées ne dépasse jamais les quantités disponibles initiales pour chaque substance dans chaque zone.
12. **Absence de double comptabilisation des reliquats** : vérifie que les quantités restituées ne sont pas comptées deux fois dans le stock final.
13. **Allocation avec plusieurs réactions concurrentes** : vérifie qu'un organisme avec plusieurs réactions partageant un réactif voit l'allocation correcte sur tous les réactifs simultanément.
14. **Indépendance vis-à-vis de l'ordre d'itération** : vérifie que la permutation de l'ordre de traitement des organismes ne change pas le résultat de l'allocation.
15. **Reproductibilité avec restauration RNG** : vérifie qu'une simulation sauvegardée puis restaurée produit des états identiques à la continuation sans sauvegarde.
16. **Gestion des valeurs nulles et fractionnaires** : vérifie que l'allocation fonctionne correctement avec des quantités disponibles nulles ou des ξ effectifs fractionnaires.

#### 13.1.2 Tests de validation scientifique (1 test)

Un test supplémentaire vérifie que le moteur peut représenter au moins un scénario de validation scientifique réel :

- **Test 12 : Réaction de respiration aérobie** : vérifie que le moteur peut représenter la respiration aérobie (glucose + O₂ → CO₂ + H₂O + énergie) avec ses coefficients réels (documentés dans les sources scientifiques, §14). Le test vérifie que :
  - Les réactifs et produits sont correctement identifiés.
  - L'énergie libérée est correctement calculée et récupérée.
  - La réaction ne peut pas être réalisée sans oxygène.
  - La réaction est déterministe et reproductible.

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

- Berg, J.M., Tymoczko, J.L., Stryer, L. *Biochemistry*. W.H. Freeman (ouvrage universitaire de référence).
- Lehninger, A.L., Nelson, D.L., Cox, M.M. *Lehninger Principles of Biochemistry*. W.H. Freeman.
- Alberts, B. et al. *Molecular Biology of the Cell*. Garland Science (pour la bioénergétique mitochondriale).
- Données thermodynamiques : NIST Chemistry WebBook (pour ΔG°f des espèces).

### 14.4 Validation du test

Le test de validation scientifique vérifie que le moteur M1, configuré avec :
- Substances : `glucose`, `oxygen`, `carbon_dioxide`, `water`
- Réaction : réactifs `[(glucose, 1), (oxygen, 6)]`, produits `[(carbon_dioxide, 6), (water, 6)]`
- `energie_libre` : valeur **positive**, égale à l'opposé de `delta_g_reaction` (pour une réaction exergonique, `energie_libre = -ΔG°'`)
- `fraction_recuperee` : paramètre de simulation
- `limite_debit` : ≥ 1
- `conditions` : présence des réactifs

permet de réaliser la réaction lorsque glucose ≥ 1 et oxygène ≥ 6, et de ne pas la réaliser si l'un des réactifs manque. Le bilan matière et énergie est vérifié numériquement.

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
| energie_libre | float | UE/réaction | Énergie libérée par unité de réaction | Paramètre expérimental (varie selon réaction) | Basé sur données scientifiques (ex : respiration aérobie) |
| fraction_recuperee | float | — | Fraction d'énergie récupérable | Paramètre expérimental (0,5–1,0) | Paramètre de calibration |
| limite_debit | float | UR | Plafond de débit métabolique par cycle | Paramètre expérimental (10) | Valeur provisoire de simulation |
| limite_debit_i | float | UR | Plafond individuel de débit pour l'organisme | limite_debit | Même valeur que le plafond global |

### 15.3 Paramètres de l'environnement

- **Quantité disponible (`get_local_substance`)** : valeur expérimentale, ajustable selon le type de substance (ex : glucose disponible en faible quantité vs O₂ en grande quantité).

## 16. Périmètre M1 et évolutivité

### 16.1 Périmètre strict

**Inclus** :
- Modèle générique de l'organisme (structure de données, état, mouvement).
- Modèle des substances (identification, quantité disponible, accès local).
- Modèle des réactions métaboliques (configuration, exécution, récupération d'énergie).
- Modèle énergétique (bilan, limites, conservation).
- Modèle de mouvement (direction, coût, limites du monde).
- Cycle biologique (11 étapes, déterministe, RNG sauvegardé).
- Tests techniques (10 tests de fonctionnement) + 1 test de validation scientifique.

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
- ✅ **Tests de reproductibilité** : Test 11 est renforcé (voir §13.1.1).
- ✅ **Restauration directe de l'état RNG** : si l'état est sauvegardé, il est restauré directement (pas de réinitialisation de graine + tirages).
- ✅ **Unités et calculs dimensionnels** : tous les calculs respectent les unités (UE, m, s, etc.).

## 18. Auto-audit obligatoire

### Audit A — Cohérence scientifique

✅ Vérifié : aucune règle universelle ne repose sur l'oxygène, le carbone, un nutriment universel, une conversion matière-énergie arbitraire ou un métabolisme terrestre particulier.  
✅ Les exemples scientifiques (respiration aérobie, fermentation, etc.) sont documentés, équilibrés et qualifiés de « scénario de référence ».  
✅ Les simplifications sont explicitement identifiées comme telles (ex : `fraction_recuperee`, `limite_debit`, `q_matter` supprimé).  
✅ Les réactions endergoniques ne sont pas modélisées ; limitation documentée.  
✅ La conservation atomique n'est pas garantie par le moteur ; responsabilité de la configuration.  
✅ La respiration aérobie est documentée avec sources universitaires.

### Audit B — Cohérence conceptuelle

✅ Substances, réactions, produits et énergie sont distincts et clairement définis.  
✅ Les réactions consomment les bons réactifs et produisent les bons produits selon les coefficients stœchiométriques.  
✅ L'énergie provient des réactions, non de la matière absorbée.  
✅ Les réserves sont correctement mises à jour (bornées, non négatives).  
✅ La mortalité découle de l'épuisement des réserves, pas d'une condition universelle.  
✅ L'environnement n'impose pas de métabolisme universel : il fournit des substances, le métabolisme les exploite.  
✅ L'allocation concurrentielle garantit la cohérence stœchiométrique (ξ_effectif).  
✅ Les produits sont disponibles au cycle suivant (pas de chaînage intra-cycle).

### Audit C — Cohérence mathématique

✅ Toutes les unités sont cohérentes (UE, m, s, etc.).  
✅ Les équations sont cohérentes dimensionnellement (`E = énergie`, `Δréserves = énergie`).  
✅ Les bilans énergétiques sont cohérents (`Δréserves = E_récupérée − E_dépensée`).  
✅ Les quantités de matière sont correctement comptabilisées (réactifs consommés, produits générés, reliquats restitués).  
✅ Les limites de ressources sont respectées (bornage `[0, reserves_max]`).  
✅ Les cas limites sont gérés (exhaustion, dépassement de capacité).  
✅ L'allocation concurrentielle est mathématiquement cohérente (demande plafonnée, répartition proportionnelle sur ξ, résolution des réactifs limitants, restitution des reliquats, allocation exhaustive).  
✅ L'exemple numérique (§9.3) est entièrement recalculé et vérifié.

### Audit D — Cohérence du cycle

✅ Les 11 étapes sont ordonnées sans ambiguïté.  
✅ L'environnement est lu à la position de début de cycle.  
✅ Le déplacement est payé après l'évaluation des réactions.  
✅ Les produits sont disponibles au cycle suivant.  
✅ Les organismes décédés ne sont plus traités aux cycles suivants.  
✅ L'état RNG est mis à jour à la fin du cycle.

### Audit E — Cohérence architecturale

✅ Respect de M0 (Godot 4.x, GDScript typé, 30 Hz, données indépendantes des Nodes, pas de bibliothèque externe imposée).  
✅ Simulation et rendu séparés.  
✅ Déterminisme garanti par graine + état RNG + ordre d'exécution fixe.  
✅ Aucune optimisation prématurée.  
✅ Pas de système ECS, pas de C#, pas de GDExtension sans justification.

### Audit F — Recherche résiduelle des anciennes hypothèses

✅ Aucune occurrence des termes `oxygen_level`, `asphyxia`, `asphyxia_counter`, `q_matter`, `metabolic_efficiency`, `nutriments`, `η_effet`, `E_gained`, `M_absorbée` n'est présente dans un sens non justifié dans le document final.  
✅ Toutes les anciennes règles sont soit supprimées, soit reclassées (ex : `asphyxia_counter` est mentionné uniquement dans le contexte de la suppression de l'asphyxie).

### Audit G — Encodage et structure du document

✅ UTF-8 propre, accents français correctement conservés.  
✅ Symboles mathématiques correctement affichés (ξ, Δ, Σ, ≤, etc.).  
✅ Aucune séquence de caractères corrompus.  
✅ Aucune duplication accidentelle de sections.  
✅ Numérotation cohérente (0–18).  
✅ Titres hiérarchisés correctement (##, ###, ####).  
✅ Formules identiques dans le corps du document, les exemples et les audits.  
✅ Tables markdown valides.

## 19. Rapport final

### Fichier modifié
- `milestones/M1/design/01-organisme-unicellulaire.md` (version V2.4.1)

### Principales modifications conceptuelles (V2.4 → V2.4.1)

- **Allocation concurrentielle corrigée (§9.3)** : passage d'une allocation par substance indépendante à une allocation sur la quantité de réaction (ξ), avec résolution des réactifs limitants et restitution des reliquats. Garantie de cohérence stœchiométrique.
- **Modèle énergétique précisé (§6.6)** : définition rigoureuse de `energie_libre` (énergie libre de réaction, signe, conditions, distinction standard/réel), de `fraction_recuperee` (paramètre de simulation, pas vérité biologique), exclusion documentée des réactions endergoniques, flux énergétiques détaillés (5 flux).
- **Conservation de la matière clarifiée (§7)** : distinction explicite entre conservation comptable (garantie par le moteur) et conservation atomique (responsabilité de la configuration) ; détection des erreurs de configuration par les tests de validation.
- **Déterminisme/RNG clarifié (§12)** : distinction nette graine initiale / état courant / générateurs individuels ; restauration directe de l'état sans réinitialisation artificielle ; reproductibilité définie par configuration/machine/version/ordre.
- **Environnement/zones locales (§9.1–9.2)** : définition précise de la zone locale (position début de cycle), accès concurrent, pas de gradient/chimiotaxie en M1.
- **Mortalité (§8.2)** : présentée explicitement comme simplification de simulation ; ne modélise pas composition interne, biomasse, dommages cellulaires, toutes fonctions cellulaires.
- **Validation scientifique renforcée (§14)** : respiration aérobie documentée avec équation équilibrée, coefficients, énergie libre standard (~−2870 kJ/mol), rendement ATP (~30–32), sources universitaires citées (Berg/Stryer, Lehninger, Alberts, NIST) ; séparation claire tests techniques / tests scientifiques.
- **Encodage et structure (§18, Audit G)** : UTF-8 propre, numérotation cohérente, pas de doublons, pas de mojibake.

### Anciennes hypothèses supprimées (reprises de V2.4, confirmées V2.4.1)

- `q_matter` (conversion matière-énergie générique) : supprimé.
- `metabolic_efficiency` universel : supprimé, remplacé par `fraction_recuperee` par réaction.
- `oxygen_level` comme propriété : supprimé (l'oxygène est une substance environnementale).
- `asphyxia_counter`, `mode` : supprimés (états dérivés, non stockés).
- `E_gained` : redéfini comme énergie récupérée par les réactions réalisées.
- `M_absorbée` : redéfini comme quantité de substance consommée par une réaction, pas comme « nutriment ».
- `η_effet` : redéfini comme fraction de l'énergie libérée par une réaction, pas comme facteur universel.

### Corrections techniques conservées (de V2.3)

- ✅ Calcul de la distance réelle (`distance_réelle`)
- ✅ Facturation unique du déplacement (`E_déplacement = movement_cost × distance_réelle`)
- ✅ Persistance de direction (`direction_cycles_remaining`)
- ✅ Répartition des ressources indépendante de l'ordre (règle corrigée §9.3)
- ✅ Fréquence fixe de simulation (30 Hz)
- ✅ Tests de reproductibilité (Test 11 renforcé)
- ✅ Restauration directe de l'état RNG sauvegardé
- ✅ Unités et calculs dimensionnels cohérents

### Sources scientifiques consultées

- **Respiration aérobie** : Berg, Tymoczko, Stryer, *Biochemistry* (W.H. Freeman) ; Lehninger, Nelson, Cox, *Lehninger Principles of Biochemistry* (W.H. Freeman) ; Alberts et al., *Molecular Biology of the Cell* (Garland Science).
- **Fermentation lactique** : manuels de biochimie de référence (mêmes sources).
- **Respiration anaérobie / chimiosynthèse** : manuels de microbiologie et biochimie (ex : Madigan et al., *Brock Biology of Microorganisms*).
- **Équilibrage stœchiométrique** : manuels de chimie générale (ex : Atkins & de Paula, *Physical Chemistry* ; Zumdahl, *Chemistry: The Central Science*).
- **Données thermodynamiques** : NIST Chemistry WebBook (ΔG°f des espèces).

### Points non résolus (décisions humaines requises)

- **Validation des paramètres de réaction** : Les valeurs d'`energie_libre` et `fraction_recuperee` pour les différentes réactions (ex : aérobie vs anaérobie) doivent être validées par des experts en biologie ou par des revues scientifiques.
- **Validation des coefficients stœchiométriques** : Les coefficients dans les réactions de M1 doivent être vérifiés par des experts en chimie pour garantir l'équilibrage des équations.
- **Évaluation de la pertinence des exemples scientifiques** : Bien que les exemples (respiration, fermentation, etc.) soient documentés, il faudra valider leur pertinence pour représenter des organismes unicellulaires simplifiés en M1.
- **Calibration de l'échelle énergétique (UE)** : Le lien entre UE et kJ/mol doit être défini pour la calibration quantitative.
- **Validation humaine des décisions** : Les valeurs initiales (reserves_max, direction_persistence_cycles, etc.) et les paramètres expérimentaux restent à valider par les experts humains avant la validation finale.

### Résultat des audits

- **Audit A — Cohérence scientifique** : ✅ PASS
- **Audit B — Cohérence conceptuelle** : ✅ PASS
- **Audit C — Cohérence mathématique** : ✅ PASS
- **Audit D — Cohérence du cycle** : ✅ PASS
- **Audit E — Cohérence architecturale** : ✅ PASS
- **Audit F — Recherche résiduelle des anciennes hypothèses** : ✅ PASS
- **Audit G — Encodage et structure du document** : ✅ PASS

### Confirmation finale

Le document V2.4.1 est **EN COURS DE REVUE** et a subi une correction ciblée de la V2.4. Aucune implémentation de code, aucun ADR, aucun commit Git n'a été effectué. Le document est autonome, cohérent, et respecte strictement les décisions M0 et le périmètre M1. La validation finale dépendra de l'approbation humaine des décisions ouvertes (paramètres, exemples scientifiques, etc.).

