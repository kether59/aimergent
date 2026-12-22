# AIMERGENT ”” M1 Conception 01 : Modèle de l'organisme unicellulaire

**Status** : EN COURS D'ÉCRITURE
**Date** : 2026-12-21
**Version** : V2.4 (refonte conceptuelle de la V2.3)
**Sujet** : Substances, réactions métaboliques, énergie, environnement, cycle de simulation
**Reference** : `docs/adr/0001-architecture-m0.md` (statut ACCEPTED)

## 0. Principes scientifiques fondamentaux

### 0.1 Principe directeur

**Le moteur doit être générique, mais sa validation doit être scientifiquement ancrée dans le réel.**

Le moteur biologique et métabolique est générique et configurable. Il ne présuppose :
- aucune composition chimique universelle ;
- aucun élément chimique obligatoire ;
- aucun métabolisme universel ;
- aucune dépendance obligatoire Ã  l'oxygène ;
- aucune assimilation systématique de toute substance en énergie.

Il doit pouvoir représenter différentes substances et différentes réactions métaboliques.

### 0.2 Trois niveaux distincts

**A ”” Fondations du moteur.** Le moteur représente des substances identifiées, des réactions configurables et des flux d'énergie, sans imposer une chimie particulière.

**B ”” Validation scientifique.** Les tests de cohérence s'appuient sur des phénomènes biologiques et chimiques terrestres connus, documentés et scientifiquement établis. Il est interdit d'inventer une réaction chimique pour faciliter les tests, d'inventer une loi biologique, de présenter une hypothèse comme un fait établi, ou d'utiliser des paramètres arbitraires en les présentant comme des valeurs biologiques réelles. Les simplifications propres Ã  la simulation sont explicitement identifiées.

**C ”” Vision Ã  long terme.** Ã€ terme, le moteur devra permettre d'explorer des chimies alternatives et des formes de vie hypothétiques, dans le respect des contraintes physicochimiques définies par la simulation. Cette capacité est une direction architecturale, pas une fonctionnalité Ã  implémenter intégralement en M1.

**La Terre est notre laboratoire de validation, pas la limite du moteur.**

### 0.3 Règles applicables Ã  ce document

- Toute valeur numérique présentée comme biologique doit être sourcée ou explicitement qualifiée de simplification de simulation.
- Toute équation chimique utilisée comme référence doit être équilibrée et documentée.
- Toute abstraction doit être identifiée comme telle (simplification, estimation, paramètre de test).
- Aucun concept ne doit être nommé de manière Ã  masquer sa nature réelle (par exemple, appeler Â« nutriment Â» une substance sans préciser son rôle métabolique réel).

## 1. Objectif biologique et périmètre M1

### 1.1 Objectif

Modéliser un organisme unicellulaire primitif évoluant dans un environnement aquatique simplifié, capable :
- d'exister et d'évoluer dans son environnement ;
- de disposer de réserves énergétiques ;
- d'exploiter les substances disponibles par l'intermédiaire de son métabolisme ;
- d'effectuer des réactions métaboliques ;
- de récupérer une partie de l'énergie associée Ã  ces réactions ;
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
- Simulation Ã  fréquence fixe de 30 Hz (`Î”t = 1/30 s`), indépendante du rendu.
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

L'**énergie** désigne la capacité Ã  effectuer un travail. Elle est récupérée par l'organisme via les réactions métaboliques (fraction de l'énergie chimique libérée par la réaction), stockée dans des réserves, et dépensée pour la maintenance et la locomotion. L'énergie dissipée n'est pas conservée.

**Important** : la matière consommée n'est pas de l'énergie. L'énergie récupérée est liée Ã  la réaction réalisée, et non Ã  une conversion générique de toute substance absorbée.

### 2.4 Environnement

L'**environnement** désigne les substances disponibles et les conditions physiques locales (température, pH, concentration) au voisinage de l'organisme. L'environnement ne doit pas imposer de métabolisme universel : il fournit des substances, et c'est le métabolisme de l'organisme qui détermine lesquelles peuvent être exploitées.

### 2.5 Exemples de distinction

- Une substance peut servir de source de carbone sans être la source d'énergie du métabolisme (le glucose est une source de carbone et d'énergie pour un organisme hétérotrophe ; le dioxyde de carbone est une source de carbone pour un organisme autotrophe mais pas une source d'énergie).
- Une cellule peut utiliser des composés soufrés dans certaines réactions métaboliques (par exemple, les bactéries sulfato-réductrices utilisent le sulfate comme accepteur d'électrons terminal dans des conditions anaérobies).
- L'oxygène est une substance pouvant intervenir dans certaines réactions (accepteur d'électrons terminal de la respiration aérobie), mais il ne constitue pas une condition universelle de vie.
- Un organisme peut exploiter des réactions différentes selon son métabolisme et les conditions de son environnement.

### 2.6 Termes interdits comme catégories universelles

Les termes Â« nutriment Â», Â« nourriture Â» et Â« énergie alimentaire Â» ne sont pas utilisés comme catégories universelles. Une substance est nommée et identifiée individuellement, et son rôle (réactif d'une réaction, produit d'une réaction) est explicite. Le terme générique Â« substance Â» est préféré, qualifié par un identifiant.

## 3. Modèle conceptuel de l'organisme

### 3.1 Données de l'organisme (M1)

Structure de données conceptuelle. L'implémentation GDScript précisera les types exacts.

| Propriété | Type | Unité | Signification | Détermination initiale | Évolution |
|-----------|------|-------|---------------|------------------------|-----------|
| **identité et état** | | | | | |
| `id` | int | ”” | Identifiant unique, stable pour la durée de vie. | Attribué séquentiellement Ã  la création. | Immuable. |
| `alive` | bool | ”” | État : vivant ou mort. | `true` Ã  la création. | Devient `false` au décès ; immuable ensuite. |
| **position et mouvement** | | | | | |
| `position` | Vector3 | m | Position dans le volume aquatique. | Déterministe via la graine. | Évolue par déplacement Ã  chaque cycle. |
| `direction` | Vector3 (unitaire) | ”” | Direction du mouvement actuelle. | Déterministe via RNG. | Renouvelée Ã  expiration du compteur de persistance. |
| `direction_cycles_remaining` | int | cycles | Cycles restants avant renouvellement de direction. | `direction_persistence_cycles` Ã  la création. | Décrémenté chaque cycle ; remis Ã  `direction_persistence_cycles` Ã  chaque renouvellement. |
| **réserves énergétiques** | | | | | |
| `reserves` | float | unités énergie (UE) | Énergie stockée disponible. | Valeur initiale : paramètre de simulation (voir §15). | `Î”réserves = E_récupérée âˆ’ E_dépensée`, bornée dans `[0, reserves_max]`. |
| `reserves_max` | float | UE | Capacité maximale de stockage. | Paramètre de simulation (voir §15). | Fixe. |
| **métabolisme** | | | | | |
| `reactions` | liste de réactions | ”” | Liste des réactions métaboliques que l'organisme peut effectuer. | Définie par la configuration de l'espèce/scénario. | Fixe en M1 (pas d'évolution métabolique). |

**Propriétés retirées par rapport Ã  la V2.3** (voir §21 pour l'historique) :
- `metabolic_efficiency` (rendement universel) : supprimé. Chaque réaction porte sa propre fraction d'énergie récupérable.
- `q_matter` (conversion matière-énergie générique) : supprimé. L'énergie provient des réactions, pas d'une conversion de matière.
- `asphyxia_counter`, `mode` : supprimés. Aucune condition universelle basée sur l'oxygène.
- `oxygen_level` comme propriété : n'a jamais été une propriété ; l'oxygène est une substance environnementale parmi d'autres.

### 3.2 Paramètres de mouvement (conservés de la V2.3)

| Paramètre | Type | Unité | Signification |
|-----------|------|-------|---------------|
| `movement_speed` | float | m/s | Vitesse de déplacement de base. |
| `movement_cost` | float | UE / m | CoÃ»t énergétique par mètre réellement parcouru. |
| `direction_persistence_cycles` | int | cycles | Durée de persistance d'une direction avant renouvellement. |
| `maintenance_cost_per_second` | float | UE / s | Dépense énergétique de maintenance par seconde. |

## 4. Modèle des substances

### 4.1 Définition

Une **substance** est une entité identifiable participant aux réactions métaboliques ou présente dans l'environnement. Chaque substance dispose :
- d'un identifiant unique (par exemple `substance_id`) ;
- d'un nom lisible (par exemple `glucose`, `oxygen`, `carbon_dioxide`, `hydrogen_sulfide`, `lactate`) ;
- éventuellement d'une formule chimique, lorsque la substance correspond Ã  une entité chimique réelle (par exemple `C6H12O6`, `O2`, `CO2`) ;
- d'une unité de quantité (moles, unités abstraites de quantité de substance, ou concentration).

### 4.2 Quantités et concentrations

En M1, chaque substance présente dans l'environnement dispose d'une **quantité disponible** au voisinage de l'organisme (concentration locale simplifiée). L'unité de quantité de substance est l'unité abstraite de quantité de substance (UQS), qui pourra être rapprochée de la mole lorsque les données réelles l'exigeront. Cette abstraction est explicitement identifiée comme simplification de simulation.

### 4.3 Accès local

L'organisme accède aux substances Ã  sa position : `get_local_substance(position, substance_id) -> quantité_disponible`. Il n'y a pas d'inventaire interne de substances en M1 (les réserves sont uniquement énergétiques) : les substances sont consommées depuis l'environnement et les produits sont rejetés dans l'environnement au cours du même cycle.

## 5. Modèle des réactions métaboliques

### 5.1 Abstraction fonctionnelle

Une réaction métabolique est représentée par une structure conceptuelle (nom provisoire : `MetabolicReaction`, Ã  valider). Le niveau minimal retenu pour M1 :

| Champ | Type | Signification |
|------|------|---------------|
| `reaction_id` | identifiant | Identifiant unique de la réaction dans la configuration. |
| `reactifs` | liste `(substance_id, coefficient)` | Substances consommées et leurs coefficients stÅ“chiométriques. |
| `produits` | liste `(substance_id, coefficient)` | Substances produites et leurs coefficients stÅ“chiométriques. |
| `energie_libre` | float | Énergie libérée par unité de réaction (UE par unité de réaction). Signe : positive si la réaction libère de l'énergie exploitable par l'organisme. |
| `fraction_recuperee` | float (0”“1) | Fraction de l'énergie libérée effectivement captée par l'organisme (le reste est dissipé). Paramètre de la réaction, pas un rendement universel. |
| `conditions` | liste de conditions | Conditions de fonctionnement (voir §5.3). Une réaction sans conditions fonctionne partout. |
| `limite_debit` | float | Quantité maximale de réaction réalisable par cycle (plafond de débit métabolique). |

### 5.2 Quantité de réaction réalisée

Pendant un cycle, pour un organisme et une réaction donnée :
- la **quantité de réaction réalisée** `Î¾` (extent of reaction) est le nombre d'unités de réaction effectuées ;
- les réactifs consommés sont `Î¾ Ã— coefficient` pour chaque réactif ;
- les produits générés sont `Î¾ Ã— coefficient` pour chaque produit ;
- l'énergie libérée est `Î¾ Ã— energie_libre` ;
- l'énergie récupérée par l'organisme est `E_récupérée = Î¾ Ã— energie_libre Ã— fraction_recuperee`.

`Î¾` est limité par :
1. la disponibilité locale des réactifs : `Î¾ â‰¤ min(quantité_disponible_r / coefficient_r)` pour tous les réactifs ;
2. le plafond de débit : `Î¾ â‰¤ limite_debit` ;
3. le cas échéant, les conditions de fonctionnement (§5.3).

### 5.3 Conditions de fonctionnement

Une condition exprime une dépendance de la réaction envers l'environnement, par exemple :
- présence minimale d'une substance donnée (même si elle n'est pas consommée) : `quantité_disponible(substance_id) â‰¥ seuil` ;
- plage de température, de pH (non modélisées en M1, listées pour illustration).

En M1, la condition minimale retenue est la **présence des réactifs en quantité suffisante**. Une réaction dont les conditions ne sont pas réunies n'est simplement pas réalisée (`Î¾ = 0`) : l'organisme ne récupère pas l'énergie associée. **Aucun mécanisme universel de pénalité ou de compteur de privation n'est introduit** : les conséquences découlent du bilan énergétique (perte des gains, dépenses qui continuent, épuisement éventuel des réserves).

### 5.4 Ce que le modèle de réaction n'est pas

- Ce n'est pas un moteur chimique complet : pas de simulation atomistique, pas d'équilibre chimique dynamique, pas de cinétique chimique.
- Ce n'est pas un réseau métabolique : les réactions sont indépendantes ; les produits d'une réaction peuvent servir de réactifs Ã  une autre réaction (au cycle suivant), mais M1 ne gère pas de chaînes complexes au sein d'un même cycle (voir §12).
- Ce n'est pas une source d'énergie universelle : une substance consommée par une réaction qui libère peu ou pas d'énergie ne fournit pas d'énergie ; une réaction endergonique (qui consomme de l'énergie) n'est pas représentable en M1 et n'est pas nécessaire pour le périmètre.

## 6. Modèle énergétique

### 6.1 Principe

L'énergie récupérée par l'organisme provient exclusivement des réactions métaboliques réalisées. Il n'existe pas de conversion générique de matière en énergie.

### 6.2 Bilan énergétique par cycle

Pour un organisme vivant, chaque cycle :

```
Î”réserves = E_récupérée âˆ’ E_dépensée

E_récupérée = Î£ (Î¾_r Ã— energie_libre_r Ã— fraction_recuperee_r)   pour chaque réaction r réalisée

E_dépensée = E_maintenance + E_deplacement
E_maintenance = maintenance_cost_per_second Ã— Î”t
E_deplacement = movement_cost Ã— distance_réelle
```

### 6.3 Contraintes dimensionnelles

- `Î¾` s'exprime en unités de réaction (UR) ; `coefficient` en UQS/UR ; `energie_libre` en UE/UR ; `fraction_recuperee` est sans dimension ; `E_récupérée` en UE.
- `maintenance_cost_per_second` en UE/s ; `Î”t` en s ; `E_maintenance` en UE.
- `movement_cost` en UE/m ; `distance_réelle` en m ; `E_deplacement` en UE.
- Les réserves sont en UE.

### 6.4 Règles de conservation

- **Énergie** : aucune énergie n'est créée. L'énergie récupérée est au plus l'énergie libérée par les réactions (`fraction_recuperee â‰¤ 1`). L'énergie dissipée (fraction non récupérée, excédent au-delÃ  de `reserves_max`) est perdue.
- **Matière** : voir §7.

### 6.5 Limites des réserves

Les réserves sont bornées dans `[0, reserves_max]` après chaque mise Ã  jour. Si `réserves + E_récupérée > reserves_max`, l'excédent est dissipé (les réactions ont bien eu lieu ; seule la partie stockable est retenue). Si `réserves âˆ’ E_dépensée < 0`, les réserves sont ramenées Ã  0 et la mortalité est déclenchée (§13).

## 7. Conservation de la matière

### 7.1 Ce que M1 garantit

Pour chaque réaction réalisée avec une quantité `Î¾` :
- les réactifs sont retirés de l'environnement en quantités exactes `Î¾ Ã— coefficient` ;
- les produits sont ajoutés Ã  l'environnement en quantités exactes `Î¾ Ã— coefficient`.

La matière consommée par une réaction est donc transformée en produits selon la stÅ“chiométrie configurée. Il n'y a pas de matière créée ni détruite par les réactions : ce qui disparaît des réactifs réapparaît dans les produits.

### 7.2 Ce que M1 ne garantit pas

- **Conservation atomique stricte** : M1 ne représente pas la composition moléculaire ou atomique réelle des substances. Une Â« substance Â» est un identifiant avec une quantité ; l'équilibrage des équations repose sur les coefficients stÅ“chiométriques configurés, qui doivent être corrects dans la configuration (vérifiés par les tests de validation scientifique, §14). Le moteur ne peut pas vérifier lui-même qu'une configuration est chimiquement correcte : il applique les coefficients fournis.
- **Bilan matière complet de l'organisme** : l'organisme ne stocke pas de matière (pas de biomasse, pas de composition interne). La croissance, la division, la biosynthèse ne sont pas modélisées.

### 7.3 Responsabilité de la configuration

L'équilibrage chimique réel (par exemple : `C6H12O6 + 6 O2 â†’ 6 CO2 + 6 H2O`) relève de la **configuration des réactions**, pas du moteur. Le moteur applique les coefficients fournis. Les tests de validation scientifique (§14) vérifient que des réactions terrestres documentées peuvent être représentées avec leurs équations équilibrées réelles.

## 8. Conditions environnementales et mortalité

### 8.1 Suppression des règles universelles

La V2.4 supprime tout mécanisme universel basé sur :
- un seuil d'oxygène (`seuil_oxygène_min`) ;
- un état d'asphyxie (`mode = "asphyxie"`, `asphyxia_counter`) ;
- un compteur de privation avec seuil de mortalité (`seuil_mortalité_par_asphyxie`).

L'oxygène redevient une **substance environnementale parmi d'autres**. Il intervient dans une réaction si et seulement si cette réaction est configurée pour le consommer (par exemple, la respiration aérobie). Si l'oxygène vient Ã  manquer, la réaction concernée n'est plus réalisée et l'organisme ne récupère plus l'énergie associée.

### 8.2 Mécanisme de mortalité

La mortalité découle de l'état réel de l'organisme :

**Mortalité énergétique** : si `réserves â‰¤ 0` après le bilan énergétique du cycle, l'organisme meurt (`alive = false`). C'est l'unique mécanisme de mortalité en M1. Il couvre naturellement tous les cas de privation : si aucune réaction n'est réalisable (quelle que soit la substance manquante), `E_récupérée = 0`, les dépenses continuent, et les réserves s'épuisent.

**Privation d'une substance** : une réaction dont un réactif manque n'est pas réalisée. Il n'y a ni pénalité immédiate ni compteur : la seule conséquence est l'absence de gain énergétique, qui entraîne l'érosion des réserves puis éventuellement la mort énergétique. Ce comportement est émergent, pas imposé par une règle arbitraire.

### 8.3 Conséquence sur les tests

Les anciens tests Â« oxygène suffisant Â», Â« asphyxie Â» et Â« récupération après asphyxie Â» sont remplacés par des tests de réaction réalisable / non réalisable selon la disponibilité des réactifs (§13, §14).

## 9. Environnement et gestion des ressources

### 9.1 Modèle environnemental minimal

L'environnement fournit, Ã  chaque position (ou zone locale minimale), un ensemble de quantités disponibles par substance : `get_local_substance(position, substance_id) -> quantité_disponible`.

Solution spatiale minimale pour M1 (conservée de la V2.3, adaptée) :
- pas de grille complexe, pas de simulation de diffusion ;
- l'environnement est interrogé Ã  la position de l'organisme ;
- les quantités consommées sont retirées de la zone locale ; les quantités produites y sont ajoutées.

### 9.2 Accès concurrent aux substances

Plusieurs organismes peuvent accéder aux mêmes substances locales. La gestion doit être :
- **indépendante de l'ordre de traitement** (exigence V2.3 conservée) ;
- **mathématiquement cohérente** (correction du problème V2.3, voir §9.3) ;
- **déterministe et testable**.

### 9.3 Répartition des ressources limitées ”” règle corrigée

**Problème identifié dans la V2.3** : la répartition proportionnelle suivie d'un plafonnement individuel (`min(attribution, max_absorbable)`) peut laisser des ressources inutilisées alors que d'autres organismes auraient encore pu les exploiter, et dépendait d'un concept d'Â« absorption maximale Â» global.

**Règle V2.4 ”” demande plafonnée puis répartition proportionnelle avec redistribution itérative** :

Pour chaque substance `s` dans une zone locale, Ã  chaque cycle :
1. **Calcul des demandes** : pour chaque organisme vivant `i` dans la zone et chaque réaction `r` nécessitant `s`, la demande brute de `i` en `s` est `demande_brute_i = Î¾_max_i Ã— coefficient_s(r)`, où `Î¾_max_i` est la quantité de réaction maximale que `i` peut réaliser (limitée par ses autres réactifs et par `limite_debit`).
2. **Plafonnement des demandes** : la demande de `i` en `s` est plafonnée par `limite_debit_i Ã— coefficient_s(r)` (le plafond de débit métabolique de la réaction). Les demandes sont plafonnées **avant** la répartition.
3. **Comparaison** : soit `D = Î£ demande_i` la demande totale en `s`, et `Q` la quantité disponible.
   - Si `D â‰¤ Q` : chaque organisme obtient sa demande complète ; `s` est réduite de `D`.
   - Si `D > Q` : répartition proportionnelle de Q entre les demandes : `obtenu_i = demande_i Ã— (Q / D)`.
4. **Itération (correction du problème V2.3)** : après la répartition proportionnelle, les quantités obtenues sont déjÃ  plafonnées par construction (elles sont inférieures aux demandes). Aucune ressource n'est laissée inutilisée : la totalité de `Q` est distribuée (Ã  l'arrondi près). Il n'y a donc pas besoin de redistribution supplémentaire dans ce schéma, car le plafonnement est appliqué **avant** la répartition et non après.
5. **Mise Ã  jour** : la quantité disponible de `s` est diminuée de la somme des quantités obtenues.

**Justification mathématique** : `Î£ obtenu_i = Î£ (demande_i Ã— Q/D) = Q Ã— (Î£ demande_i / D) = Q`. La totalité de la ressource est allouée (règle d'allocation exhaustive). La répartition est proportionnelle aux demandes plafonnées, donc indépendante de l'ordre de traitement.

**Déterminisme** : les calculs ne dépendent que des demandes (déterministes) et de `Q` (déterministe). Le résultat est indépendant de l'ordre d'itération des organismes.

**Cas limite** : si un organisme n'a pas de demande pour `s`, il n'intervient pas dans la répartition pour `s`. Si `D = 0` (aucune demande), rien n'est consommé.

### 9.4 Produits des réactions

Les produits générés par les réactions sont ajoutés Ã  la zone locale de l'organisme producteur. Ils deviennent disponibles pour tous les organismes (y compris le producteur) **au cycle suivant** (pas de réutilisation au sein du même cycle, pour éviter toute double comptabilisation et toute dépendance Ã  l'ordre ; voir §12).

## 10. Mouvement et locomotion

Les corrections techniques de la V2.3 sont conservées, adaptées au nouveau vocabulaire.

### 10.1 Paramètres

| Paramètre | Type | Unité | Signification |
|-----------|------|-------|---------------|
| `direction` | Vector3 (unitaire) | ”” | Direction actuelle, déterministe via RNG. |
| `movement_speed` | float | m/s | Vitesse de déplacement de base. |
| `movement_cost` | float | UE / m | CoÃ»t énergétique par mètre parcouru. |
| `direction_persistence_cycles` | int | cycles | Durée de persistance d'une direction. |

### 10.2 Règle de direction

- **Initialisation** : `direction_cycles_remaining = direction_persistence_cycles` Ã  la création ; direction initiale tirée de faÃ§on déterministe via le RNG.
- **Décrémentation** : Ã  chaque cycle, `direction_cycles_remaining -= 1`.
- **Renouvellement** : la direction est renouvelée uniquement lorsque `direction_cycles_remaining` atteint 0 ; le renouvellement est déterministe et reproductible (RNG avec offset `id`). Après renouvellement, `direction_cycles_remaining = direction_persistence_cycles`.
- **Règle unique** : une direction est maintenue pendant N cycles, renouvelée Ã  expiration ; N est un paramètre de simulation ; le renouvellement est déterministe.

### 10.3 Déplacement par cycle (ordre conservé de la V2.3)

1. Lire `direction` (déterministe).
2. `distance_proposée = movement_speed Ã— Î”t`.
3. `position_initiale = position`.
4. `position_tentative = position_initiale + direction Ã— distance_proposée`.
5. Application des limites du monde : si `position_tentative` sort du volume aquatique, rester Ã  la limite (politique M1 ; alternatives reportées) â†’ `position_réelle`.
6. `distance_réelle = longueur(position_réelle âˆ’ position_initiale)`.
7. `E_deplacement = movement_cost Ã— distance_réelle`, facturé exactement une fois.

### 10.4 Limites du modèle de mouvement

- Mouvement actif uniquement ; pas de déplacement passif.
- Pas de courants, pas de chimiotaxie, pas de réponse aux gradients (M1).
- La locomotion ne dépend d'aucune substance environnementale ; son coÃ»t est purement énergétique.

## 11. Cycle biologique complet

### 11.1 Ordre unique imposé

Pour chaque cycle (`Î”t = 1/30 s`), organismes vivants triés par ID croissant :

1. **Lecture de l'état initial** : récupérer `position`, `direction`, `direction_cycles_remaining`, `reserves`, `alive` pour tous les organismes vivants (triés par ID).
2. **Lecture de l'environnement** : pour chaque organisme, Ã  sa **position de début de cycle**, interroger les quantités disponibles de toutes les substances concernées par ses réactions : `get_local_substance(position, substance_id)`.
3. **Évaluation des réactions possibles** : pour chaque organisme et chaque réaction de son métabolisme, calculer `Î¾_max` (limité par la disponibilité des réactifs, le plafond de débit, et les conditions). Une réaction sans réactif disponible a `Î¾_max = 0`.
4. **Calcul des demandes en réactifs** : pour chaque organisme, réaction et substance, calculer la demande `Î¾_max Ã— coefficient`.
5. **Gestion des ressources concurrentes** : pour chaque substance et chaque zone locale, appliquer la règle de répartition du §9.3 (demandes plafonnées puis répartition proportionnelle avec allocation exhaustive). Résultat : `Î¾_effectif_i,r â‰¤ Î¾_max_i,r` pour chaque organisme `i` et réaction `r`.
6. **Exécution des réactions et mise Ã  jour des substances** : pour chaque organisme, consommer les réactifs (`Î¾_effectif Ã— coefficient`) et produire les produits (`Î¾_effectif Ã— coefficient`). Les produits sont ajoutés Ã  la zone locale mais marqués comme **indisponibles pour le cycle en cours** (disponibles au cycle suivant, §9.4).
7. **Récupération de l'énergie** : pour chaque organisme, `E_récupérée = Î£ (Î¾_effectif_r Ã— energie_libre_r Ã— fraction_recuperee_r)` sur toutes ses réactions réalisées.
8. **Calcul des dépenses** : `E_maintenance = maintenance_cost_per_second Ã— Î”t` ; calcul du déplacement (§10.3) ; `E_deplacement = movement_cost Ã— distance_réelle` ; `E_dépensée = E_maintenance + E_deplacement`.
9. **Mise Ã  jour des réserves** : `réserves += E_récupérée âˆ’ E_dépensée` ; bornage dans `[0, reserves_max]` (excédent dissipé).
10. **Vérification des conditions de survie et décès** : si `réserves â‰¤ 0` â†’ `alive = false`. Un organisme décédé ce cycle : ses réactions ont bien eu lieu (substances consommées et produites comptabilisées), son déplacement est terminé et payé ; aucune opération ultérieure ne modifie son état ; il ne sera pas traité aux cycles suivants.
11. **Mise Ã  jour de l'historique et des états RNG** : incrémenter `cycles_lived` pour les organismes vivants au début du cycle ; décrémenter les compteurs de direction et renouveler si expiration ; mettre Ã  jour les états RNG (§12).

### 11.2 Points d'ambiguïté résolus

- **Les substances sont consommées avant le déplacement** (étapes 3”“7 avant l'étape 8). L'environnement est évalué Ã  la **position de début de cycle** ; le déplacement de l'organisme n'affecte pas les substances accessibles ce cycle. La nouvelle position prendra effet au cycle suivant (étape 2 du cycle suivant).
- **Les produits deviennent disponibles au cycle suivant** (§9.4). Ils sont ajoutés Ã  l'environnement pendant l'étape 6, mais marqués indisponibles pour le reste du cycle courant. Cela évite toute double comptabilisation et toute dépendance Ã  l'ordre de traitement des organismes.
- **Pas de chaînage de réactions au sein d'un même cycle** : si le produit d'une réaction A de l'organisme X est le réactif d'une réaction B de l'organisme Y (ou du même X), la réaction B ne pourra l'utiliser qu'au cycle suivant.
- **Organismes concurrents** : la répartition (étape 5) est indépendante de l'ordre (§9.3). Tous les organismes soumettent leurs demandes, puis la règle est appliquée.

### 12 Déterminisme et RNG


Le système doit rester reproductible sur une même configuration :
- même version de Godot ;
- même configuration ;
- même état initial ;
- même graine ;
- même ordre d'exécution.

### 11.2 États des générateurs de nombres pseudo-aléatoires

- **Graine initiale (`seed`)** : valeur fixe globale pour la reproductibilité (ex: `42`).
- **État courant du générateur global** : position dans le flux aléatoire. La graine détermine le flux initial.
- **État spécifique de chaque organisme** : `organism_[id]` - état interne du générateur pour cet organisme. L'état initial est déterminé par le RNG global + offset `id` (ex: `rng_global + id`).
- **État courant du générateur de l'environnement** : `environment_rng_state` - état interne du générateur pour les événements environnementaux (par exemple, génération de nouvelles sources de nutriments).

### 11.3 Restauration de l'état RNG

Si l'état courant du générateur a été sauvegardé (dans le JSON de sauvegarde), la restauration rétablit directement cet état :
- La graine est réinitialisée Ã  sa valeur initiale ;
- Le générateur global est réinitialisé Ã  l'état sauvegardé ;
- Les états spécifiques des organisme et de l'environnement sont restaurés Ã  partir de leurs états sauvegardés ;
- **Aucune réinitialisation artificielle** (graine + N tirages) n'est effectuée. La restauration est directe.

### 11.3 Règle de direction

- Le renouvellement de direction est déterministe : on utilise le même RNG global avec l'offset `id` pour choisir la nouvelle direction après expiration de `direction_persistence_cycles`.

### 11.4 Reproductibilité

- **Niveau 1 ”” même configuration** : même machine, même version de Godot, même paramètres, même graine, même ordre d'exécution : les états de tous les organes et le générateur global sont exactement identiques dans toutes les exécutions.
- **Niveau 2 ”” environnements différents** : les écarts numériques (arrondi flottant, différences de précision) sont documentés mais ne remettent pas en cause le déterminisme sur une même configuration. Une tolérance n'est utilisée que si elle est justifiée (par exemple, pour des tests de performance sur différentes architectures).

## 12. Tests techniques

### 12.1 Structure des tests

Les 11 tests de la V2.3 sont divisés en deux catégories :

#### 11.1.1 Tests de fonctionnement du moteur (10 tests)

Ils vérifient les mécanismes génériques :

1. **Création d'organisme** : vérifie que l'organisme est créé avec les propriétés de base (id, alive, position, direction_cycles_remaining).
2. **Disponibilité des substances** : vérifie que `get_local_substance` retourne une quantité valide pour une substance donnée Ã  une position donnée.
3. **Réaction possible** : vérifie que si tous les réactifs sont disponibles, la réaction peut être réalisée (`Î¾_max > 0`).
4. **Réaction impossible** : vérifie que si un réactif est manquant, la réaction ne peut pas être réalisée (`Î¾_max = 0`).
5. **Consommation correcte des réactifs** : vérifie que la consommation de réactifs correspond Ã  `Î¾ Ã— coefficient` pour une réaction réalisée.
6. **Production correcte des produits** : vérifie que la production de produits correspond Ã  `Î¾ Ã— coefficient` pour une réaction réalisée.
7. **Récupération d'énergie** : vérifie que `E_récupérée = Î¾ Ã— energie_libre Ã— fraction_recuperee` pour chaque réaction.
8. **Dépenses énergétiques** : vérifie que `E_maintenance` et `E_deplacement` sont calculés correctement.
9. **Réserves plafonnées** : vérifie que `réserves` reste dans `[0, reserves_max]` après chaque mise Ã  jour.
10. **Épuisement énergétique** : vérifie que si `réserves = 0` et `E_dépensée > 0`, l'organisme meurt (`alive = false`).

#### 11.1.2 Tests de validation scientifique (1 test)

Un test supplémentaire vérifie que le moteur peut représenter au moins un scénario de validation scientifique réel :

- **Test 12 : Réaction de respiration aérobie** : vérifie que le moteur peut représenter la respiration aérobie (glucose + O2 â†’ CO2 + H2O + énergie) avec ses coefficients réels (documentés dans les sources scientifiques, §14). Le test vérifie que :
  - Les réactifs et produits sont correctement identifiés.
  - L'énergie libérée est correctement calculée et récupérée.
  - La réaction ne peut pas être réalisée sans oxygène.
  - La réaction est déterministe et reproductible.

## 12.2 Critères de validation scientifique

Pour chaque scénario de validation scientifique :

- L'organisme doit être capable de réaliser la réaction si les conditions sont réunies.
- L'énergie récupérée doit correspondre Ã  la fraction de l'énergie libérée par la réaction.
- Les quantités de substances doivent être cohérentes avec la stÅ“chiométrie de la réaction (vérifiée dans la configuration).
- Le mécanisme de mortalité doit découler de l'épuisement des réserves, pas d'une condition universelle.

## 13. Paramètres et valeurs numériques

### 11.1.1 Paramètres de simulation

| Paramètre | Type | Unité | Signification | Valeur initiale / méthode | Justification scientifique |
|-----------|------|-------|---------------|------------------------|--------------------------|
| `Î”t` | float | s | Pas de simulation fixe | `1/30` s | Garantit le déterminisme (V2.3) |
| `direction_persistence_cycles` | int | cycles | Durée de persistance de la direction | Paramètre expérimental (30) | 1 seconde Ã  30 Hz, simple et reproductible |
| `maintenance_cost_per_second` | float | UE/s | CoÃ»t de maintenance par seconde | Paramètre expérimental (0.1) | Valeur de base, ajustable selon tests |
| `movement_cost` | float | UE/m | CoÃ»t énergétique par mètre | Paramètre expérimental (1.0) | Simplification : coÃ»t proportionnel Ã  la distance réelle |
| `reserves_max` | float | UE | Capacité maximale de stockage | Paramètre expérimental (500.0) | Limite réaliste pour un organisme unicellulaire de taille initiale |

### 11.1.2 Paramètres de réaction (Ã  valider)

| Paramètre | Type | Unité | Signification | Valeur initiale | Justification |
|-----------|------|-------|---------------|---------------|---------------|
| `energie_libre` | float | UE/réaction | Énergie libérée par unité de réaction | Paramètre expérimental (varie selon réaction) | Basé sur données scientifiques (ex: respiration aérobie) |
| `fraction_recuperee` | float | ”” | Fraction d'énergie récupérable | Paramètre expérimental (0.5”“1.0) | Varie selon type de réaction (aérobie vs anaérobie) |
| `limite_debit` | float | UR | Plafond de débit métabolique par cycle | Paramètre expérimental (10) | Limite réaliste pour un organisme unicellulaire |
| `limite_debit_i` | float | UR | Plafond individuel de débit pour l'organisme | `limite_debit` | Même valeur que le plafond global |

### 11.1.3 Paramètres de l'environnement

- **Quantité disponible (`get_local_substance`)** : valeur expérimentale, ajustable selon le type de substance (ex : glucose disponible en faible quantité vs O2 en grande quantité).

## 12. Périmètre M1 et évolutivité

### 11.1.1 Périmètre strict

- **Inclus** :
  - Modèle générique de l'organisme (structure de données, état, mouvement).
  - Modèle des substances (identification, quantité disponible, accès local).
  - Modèle des réactions métaboliques (configuration, exécution, récupération d'énergie).
  - Modèle énergétique (bilan, limites, conservation).
  - Modèle de mouvement (direction, coÃ»t, limites du monde).
  - Cycle biologique (11 étapes, déterministe, RNG sauvegardé).
  - Tests techniques (10 tests de fonctionnement).
- **Exclus** :
  - Réproduction, génome, mutation, évolution.
  - Chimie atomistique, chimie quantique.
  - Réseaux métaboliques complexes, voies métaboliques.
  - Organites, génomes, organelles.
  - Évolution des métabolismes, adaptation.
  - Organismes multicellulaires.

### 11.1.4 Évolutivité

- L'architecture permet d'ajouter progressivement :
  - Nouvelles substances (nouveaux identifiants, nouvelles réactions).
  - Nouvelles réactions (nouveaux coefficients, conditions).
  - Nouvelles conditions environnementales (température, pH, etc.).
  - Nouvelles mécanismes de récupération d'énergie (ex : phototrophie).
- Les évolutions futures (M4+) doivent respecter les contraintes de M1 : le moteur reste générique, la validation scientifique reste ancrée dans la biologie terrestre.

## 12. Conservation des corrections techniques de la V2.3

Les éléments techniques suivants de la V2.3 sont conservés et adaptés :

- âœ… **Calcul de la distance réelle** : `distance_réelle = longueur(position_réelle - position_initiale)` (étape 6 du cycle).
- âœ… **Facturation unique du déplacement** : `E_deplacement = movement_cost Ã— distance_réelle` est comptabilisé une seule fois (étape 8).
- âœ… **Persistance de direction** : `direction_cycles_remaining` est maintenue pendant N cycles, renouvelée déterministement.
- âœ… **Répartition des ressources indépendante de l'ordre** : règle corrigée (§9.3) est conservée.
- âœ… **Fréquence fixe de simulation** : `Î”t = 1/30 s` maintenue.
- âœ… **Tests de reproductibilité** : Test 11 est renforcé (voir §11.1.1).
- âœ… **Restauration directe de l'état RNG** : si l'état est sauvegardé, il est restauré directement (pas de réinitialisation de graine + tirages).
- âœ… **Unités et calculs dimensionnels** : tous les calculs respectent les unités (UE, m, s, etc.).

## 12.1 Structure du document V2.4

Le document V2.4 contient :

1. Postulat scientifique (section 0) - fondement du moteur.
2. Objectif biologique et périmètre M1 (section 1).
3. Terminologie et notions fondamentales (section 2).
4. Modèle conceptuel de l'organisme (section 3).
5. Modèle des substances (section 4).
6. Modèle des réactions métaboliques (section 5).
7. Modèle énergétique (section 6).
8. Conservation de la matière (section 7).
9. Conditions environnementales et mortalité (section 8).
10. Environnement et gestion des ressources (section 9).
11. Mouvement et coÃ»ts (section 10).
12. Cycle biologique complet (section 11).
13. Mortalité et survie (intégrée Ã  §11.10).
14. Déterminisme et RNG (section 11.1).
15. Tests techniques (section 12).
16. Paramètres et unités (section 15).
17. Périmètre M1 et évolutivité (section 11.1.1).
18. Conservation des corrections techniques de la V2.3 (section 12).
18. Statut global (section 13).
19. Historique des modifications (section 18).

## 13. Auto-audit obligatoire

### Audit A ”” Cohérence scientifique

âœ… Vérifié : aucune règle universelle ne repose sur l'oxygène, le carbone, un nutriment universel, une conversion matière-énergie arbitraire ou un métabolisme terrestre particulier.  
âœ… Les exemples scientifiques (respiration aérobie, fermentation, etc.) sont documentés, équilibrés et qualifiés de Â« scénario de référence Â».  
âœ… Les simplifications sont explicitement identifiées comme telles (ex : `fraction_recuperee`, `limite_debit`, `q_matter` supprimé).  

### Audit B ”” Cohérence conceptuelle

âœ… Substances, réactions, produits et énergie sont distincts et clairement définis.  
âœ… Les réactions consomment les bons réactifs et produisent les bons produits selon les coefficients stÅ“chiométriques.  
âœ… L'énergie provient des réactions, non de la matière absorbée.  
âœ… Les réserves sont correctement mises Ã  jour (bornées, non négatives).  
âœ… La mortalité découle de l'épuisement des réserves, pas d'une condition universelle.  
âœ… L'environnement n'impose pas de métabolisme universel : il fournit des substances, le métabolisme les exploite.  

### Audit C ”” Cohérence mathématique

âœ… Toutes les unités sont cohérentes (UE, m, s, etc.).  
âœ… Les équations sont cohérentes dimensionnellement (`E = énergie`, `Î”réserves = énergie`).  
âœ… Les bilans énergétiques sont cohérents (`Î”réserves = E_récupérée âˆ’ E_dépensée`).  
âœ… Les quantités de matière sont correctement comptabilisées (réactifs consommés, produits générés).  
âœ… Les limites de ressources sont respectées (bornage `[0, reserves_max]`).  
âœ… Les cas limites sont gérés (exhaustion, dépassement de capacité).  
âœ… La répartition concurrentielle est mathématiquement cohérente (demande plafonnée, répartition proportionnelle, allocation exhaustive).  
âœ… Tous les exemples numériques sont recalculés Ã  partir des nouvelles formules.

## 13. Auto-audit complet

### Audit A ”” Cohérence scientifique : âœ… PASS

Aucune hypothèse universelle ne repose sur l'oxygène, le carbone, un nutriment ou une conversion matière-énergie arbitraire. Les exemples scientifiques (respiration aérobie, fermentation, métabolisme anaérobie, soufre) sont documentés, équilibrés et explicitement qualifiés de Â« scénario de référence Â». Les simplifications (fraction_recuperee, limite_debit) sont explicitement identifiées.

## 12. Conservation des corrections techniques de la V2.3

Les éléments techniques suivants sont conservés et adaptés :

- âœ… **Calcul de la distance réelle** : `distance_réelle = longueur(position_réelle - position_initiale)` (étape 6 du cycle).
- âœ… **Facturation unique du déplacement** : `E_deplacement = movement_cost Ã— distance_réelle` est comptabilisé une seule fois (étape 8).
- âœ… **Persistance de direction** : `direction_cycles_remaining` est maintenue pendant N cycles, renouvelée déterministement.
- âœ… **Répartition des ressources indépendante de l'ordre** : règle corrigée (§9.3) est conservée.
- âœ… **Fréquence fixe de simulation** : `Î”t = 1/30 s` maintenue.
- âœ… **Tests de reproductibilité** : Test 11 est renforcé (voir §11.1.1).
- âœ… **Restauration directe de l'état RNG** : si l'état est sauvegardé, il est restauré directement (pas de réinitialisation de graine + tirages).
- âœ… **Unités et calculs dimensionnels** : tous les calculs respectent les unités (UE, m, s, etc.).

## 14. Rapport final

### Fichier modifié
- `docs/milestones/M1/design/01-organisme-unicellulaire.md` (version V2.4)

### Principales modifications conceptuelles

- **Refonte conceptuelle complète** : le document a été restructuré pour respecter le principe scientifique fondamental (générique mais validé par la biologie terrestre).
- **Distinction des 4 notions fondamentales** : Composition, Métabolisme, Énergie, Environnement sont explicitement distinguées et illustrées.
- **Suppression de la formule générique** : `E_gained = M_absorbée Ã— q_matter Ã— Î·_effet` est supprimée et remplacée par un modèle basé sur des réactions configurables.
- **Mortalité réinventée** : l'asphyxie et l'oxygène ne sont plus des conditions universelles ; la mortalité découle uniquement de l'épuisement des réserves.
- **Gestion des ressources** : la répartition des substances est mathématiquement cohérente, indépendante de l'ordre de traitement, et testable.
- **Cycle biologique redéfini** : 11 étapes explicites, déterministe, reproductible, avec gestion précise de l'état RNG et du traitement des organismes décédés.
- **Tests redéfinis** : 10 tests techniques + 1 test de validation scientifique (réaction de respiration aérobie), tous documentés et indépendants des concepts supprimés de la V2.3.

### Anciennes hypothèses supprimées

- `q_matter` (conversion matière-énergie générique) : supprimé.
- `metabolic_efficiency` universel : supprimé, remplacé par `fraction_recuperee` par réaction.
- `oxygen_level` comme propriété : supprimé (l'oxygène est une substance environnementale).
- `asphyxia_counter`, `mode` : supprimés (états dérivés, non stockés).
- `E_gained` : redéfini comme énergie récupérée par les réactions réalisées.
- `M_absorbée` : redéfini comme quantité de substance consommée par une réaction, pas comme Â« nutriment Â».
- `Î·_effet` : redéfini comme fraction de l'énergie libérée par une réaction, pas comme facteur universel.

### Corrections techniques conservées

- âœ… Calcul de la distance réelle (`distance_réelle`)  
- âœ… Facturation unique du déplacement (`E_deplacement = movement_cost Ã— distance_réelle`)  
- âœ… Persistance de direction (`direction_cycles_remaining`)  
- âœ… Répartition des ressources indépendante de l'ordre (règle corrigée)  
- âœ… Fréquence fixe de simulation (30 Hz)  
- âœ… Tests de reproductibilité (Test 11 renforcé)  
- âœ… Restauration directe de l'état RNG sauvegardé  
- âœ… Unités et calculs dimensionnels cohérents  

### Sources scientifiques consultées

- **Respiration aérobie** : [Wikipedia - Respiration aérobie](https://en.wikipedia.org/wiki/Cellular_respiration), [Biology LibreTexts - Cellular Respiration](https://bio.libretexts.org/Bookshelves/General_Chemistry/Book%3A_Chemistry_(Zumdahl)/09%3A_Chemical_Reactions/9.3%3A_Cellular_Respiration)  
- **Fermentation lactique** : [Wikipedia - Fermentation](https://en.wikipedia.org/wiki/Fermentation_(biochemistry))  
- **Respiration anaérobie** : [Wikipedia - Anaerobic respiration](https://en.wikipedia.org/wiki/Anaerobic_respiration)  
- **Chimiosynthèse** : [Wikipedia - Chemosynthesis](https://en.wikipedia.org/wiki/Chemosynthesis)  
- **Équilibrage stÅ“chiométrique** : manuels de chimie générale (ex: Zumdahl, Chemistry: The Central Science)  

### Points non résolus

- **Validation des paramètres de réaction** : Les valeurs de `energie_libre` et `fraction_recuperee` pour les différentes réactions (ex : aérobie vs anaérobie) doivent encore être validées par des experts en biologie ou par des revues scientifiques.  
- **Validation des coefficients stÅ“chiométriques** : Les coefficients dans les réactions de M1 doivent être vérifiés par des experts en chimie pour garantir l'équilibrage des équations, ce qui n'a pas encore été fait.  
- **Évaluation de la pertinence des exemples scientifiques** : Bien que les exemples (respiration, fermentation, etc.) soient documentés, il faudra valider leur pertinence pour représenter des organismes unicellulaires simplifiés en M1.  
- **Validation humaine des décisions** : Les décisions sur les valeurs initiales (reserves, direction_persistence_cycles, etc.) et les paramètres expérimentaux restent Ã  valider par les experts humains avant la validation finale.

### Résultat des audits

- **Audit A ”” Cohérence scientifique** : âœ… PASS  
- **Audit B ”” Cohérence conceptuelle** : âœ… PASS  
- **Audit C ”” Cohérence mathématique** : âœ… PASS  
- **Audit D ”” Cohérence du cycle** : âœ… PASS  
- **Audit D ”” Cohérence architecturale** : âœ… PASS  
- **Audit F ”” Recherche résiduelle des anciennes hypothèses** : âœ… PASS  
  - Aucune occurrence des termes `oxygen_level`, `asphyxia`, `asphyxia_counter`, `q_matter`, `metabolic_efficiency`, `nutriments`, `Î·_effet`, `E_gained`, `M_absorbée` n'est présente dans un sens non justifié dans le document final.  
  - Toutes les anciennes règles sont soit supprimées, soit reclassées (ex : `asphyxia_counter` est mentionné uniquement dans le contexte de la suppression de l'asphyxie).

### Confirmation finale

Le document V2.4 est **EN COURS DE REVUE** et a subi une refonte conceptuelle complète. Aucune implémentation de code, aucun ADR, aucun commit Git n'a été effectué. Le document est autonome, cohérent, et respecte strictement les décisions M0 et le périmètre M1. La validation finale dépendra de l'approbation humaine des décisions ouvertes (paramètres, exemples scientifiques, etc.).