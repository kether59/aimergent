


# AIMERGENT — Guide de vulgarisation des décisions

**Date** : 31 décembre 2026  
**Objectif** : Expliquer de façon claire et accessible les grandes décisions prises jusqu’à présent, sans entrer dans les détails techniques des documents de conception.

Ce document ne remplace pas les [ADR](docs/ADR/README.md) ni les conceptions. Il sert de **point d’entrée** pour comprendre la logique globale du projet. En cas d’écart, les documents de référence (ADR, conceptions, suivi M1) font autorité.

---

## 1. Vision du projet

AIMERGENT est un **simulateur de vie et d’évolution**.

L’idée centrale est simple :

> Les organismes et les écosystèmes ne sont **pas prédéfinis**.  
> Ils **émergent** des règles de simulation.

On commence par le plus primitif possible (un organisme unicellulaire) et on fait progresser la complexité étape par étape.

### Les trois axes prioritaires (dans l’ordre)

1. **Origine de la vie**  
   Métabolisme, ressources, énergie, survie, mort.

2. **Évolution biologique**  
   Mutations, hérédité, sélection naturelle.

3. **Écosystèmes**  
   Compétition, prédation, symbiose, dynamiques de populations.

Tout le reste (morphologie complexe, multicellularité, planète entière, IA générative…) est volontairement reporté.

---

## 2. Philosophie de développement

Quelques principes non négociables :

- La **simulation biologique** est prioritaire sur les effets visuels.
- On ne met **pas un Node Godot par organisme**. Le rendu est complètement dissocié de la simulation.
- On ne **corrige pas silencieusement** une valeur invalide. Les bornages prévus par les conceptions sont explicites et documentés.
- On n’invente pas de valeurs scientifiques « magiques ».
- Toute simplification est **explicitement documentée** comme telle.
- La simulation **vise une reproductibilité vérifiable** : même graine et même configuration doivent donner le même résultat. C’est un objectif, pas un acquis : il dépend du contrat numérique float64, de l’ordre d’exécution et des tests, qui sont en cours de mise en œuvre. La reproductibilité entre plateformes n’est pas encore démontrée.

```mermaid
flowchart TD
    A[Règles de simulation] --> B[Organismes]
    B --> C[Interactions]
    C --> D[Émergence]
    D --> E[Écosystèmes]
    
    style A fill:#e1f5fe
    style E fill:#c8e6c9
```

---

## 3. Architecture globale (les 8 moteurs)

Le système est découpé en 8 moteurs bien séparés. Le schéma et le tableau décrivent l’**architecture cible** acceptée ([ADR-0001](docs/ADR/0001-architecture-m0.md)) : ce ne sont pas huit moteurs entièrement implémentés.

```mermaid
flowchart LR
    subgraph Simulation
        ENV[Environmental Engine]
        BIO[Biological Engine]
        GEN[Genetics Engine]
        ECO[Ecology Engine]
        PHY[Physics Engine]
    end
    
    subgraph Support
        REND[Rendering Engine]
        AI[AI Engine]
        PERS[Persistence Engine]
    end
    
    ENV --> BIO
    BIO --> GEN
    GEN --> ECO
    PHY --> BIO
    BIO --> REND
    BIO --> AI
    BIO --> PERS
```

Statuts utilisés dans le tableau :

- **Architecture acceptée** : décision de l’ADR-0001 (cible).
- **Conception existante** : document de conception rédigé.
- **Validée par l’utilisateur** : décision explicitement validée par l’utilisateur (par exemple les décisions A à D, τ-01 ou D1 à D5).
- **En attente de validation** : document ou décision qui n’a pas encore reçu de validation humaine.
- **Implémentée** : code présent dans le dépôt.
- **Future** : hors M1, ou pas encore commencée.

| Moteur | Rôle | Statut actuel |
|--------|------|---------------|
| **Environmental** | Substances, stocks, grille spatiale, renouvellement | Conception [05](docs/milestones/M1/design/05-sources-substances-environnement.md) validée (V2.6.0). Implémentation partielle : géométrie, grille, invariants et renouvellement (`AquaticEnvironment`, `Cell`, `EnvironmentGrid`), réalisés mais non validés formellement. La lecture et l’allocation des stocks ne sont pas implémentées. La température n’est pas modélisée en M1. L’oxygène n’est qu’une substance parmi d’autres, consommée seulement par les réactions qui l’utilisent. |
| **Biological** | Métabolisme, énergie, survie | Conception [01](docs/milestones/M1/design/01-organisme-unicellulaire.md) (V2.5.2) validée historiquement, à revalider après la synchronisation float64. Implémentation : seules les données de réactions et leur validation existent. Métabolisme, bilan énergétique et mortalité ne sont pas implémentés. |
| **Genetics** | Hérédité + mutations | Future (M3). Aucun génome en M1 ni en M2. |
| **Ecology** | Interactions entre organismes | Future (M5) pour la prédation, la symbiose et la dynamique des populations. En M1, seule la compétition pour les ressources d’une même cellule est conçue (conception 05, §6), et elle n’est pas implémentée. |
| **Physics** | Mouvement simple | Règles de mouvement (conception 01, §10) à revalider ; `MovementSystem` en attente de validation. Non implémenté. Il n’existe pas de moteur physique complet : Jolt Physics n’est pas intégré en M1. |
| **Rendering** | Affichage (dissocié) | Non commencé ; la visualisation n’est pas conçue en M1. |
| **AI** | Commentaires / narration (optionnel) | Future. Jamais indispensable au fonctionnement de la simulation. |
| **Persistence** | Sauvegarde / chargement | Décisions de principe validées : sauvegarde JSON autonome, refus des sauvegardes non conformes. Le format v1 et ses contrats sont en attente de validation humaine. Non implémentée. |

---

## 4. Progression par milestones

On avance par étapes très cadrées. Chaque milestone a un périmètre strict.

```mermaid
timeline
    title Progression AIMERGENT
    section Fondations
        M0 : Architecture validée
    section Vie primitive
        M1 : Organisme unicellulaire<br/>(métabolisme + survie)
        M2 : Reproduction asexuée<br/>(copie exacte)
    section Évolution
        M3 : Génétique + mutations
        M4 : Sélection naturelle
    section Écosystèmes
        M5 : Interactions écologiques
```

### Résumé des milestones

| Milestone | Objectif principal | État |
|-----------|-------------------|------|
| **M0** | Architecture et principes | **Validé** |
| **M1** | Un organisme unicellulaire qui mange, se déplace et meurt | **En cours** |
| **M2** | Division (reproduction asexuée sans mutation) | Planifié |
| **M3** | Introduction d’un génome + mutations | Planifié |
| **M4** | Sélection naturelle émergente | Planifié |
| **M5** | Compétition, prédation, symbiose | Planifié |

Le détail de l’avancement de M1 est dans le [suivi M1](docs/milestones/M1/M1_In_Progress.md).

---

## 5. Les grandes décisions de M1

### 5.1 Ce qu’est un organisme en M1

Un organisme M1 est volontairement très simple :

- Il a une **position** dans l’espace.
- Il a des **réserves d’énergie**.
- Il possède une liste de **réactions métaboliques** qu’il peut faire.
- Il n’a **pas** de génome.
- Il n’a **pas** de stock de matière interne (pas de biomasse).
- Il meurt lorsque ses réserves d’énergie atteignent zéro ou moins. C’est le seul mécanisme de mortalité simulé en M1 ([conception 01, §8.2](docs/milestones/M1/design/01-organisme-unicellulaire.md)), et une simplification documentée. Le manque d’une substance ne tue pas directement : la réaction concernée ne se réalise pas, l’énergie n’est plus récupérée, et les réserves s’épuisent. Il n’existe pas de seuil d’asphyxie ni de mortalité environnementale directe en M1 (conception 01, §8.1). Le périmètre d’une éventuelle asphyxie reste une décision ouverte.

```mermaid
flowchart TD
    O[Organisme] --> P[Position]
    O --> E[Réserves d'énergie]
    O --> R[Liste de réactions]
    O --> A{Vivant ?}
    
    R --> M[Métabolisme]
    M --> Gain[Gain d'énergie]
    M --> Conso[Consommation de substances]
    
    Gain --> E
    E -->|≤ 0| Mort[Mort]
```

### 5.2 Matière et énergie sont séparées

C’est une décision fondamentale :

- La **matière** (substances) est comptée en **UQS** (Unités de Quantité de Substance – abstraites).
- L’**énergie** est comptée en **UE** (Unités d’Énergie – abstraites).
- On ne convertit **jamais** automatiquement de la matière en énergie.
- L’énergie récupérée dépend de la **réaction** réalisée, pas de la substance absorbée.

### 5.3 Comment un organisme « mange »

1. L’organisme regarde les substances présentes dans **sa cellule** de la grille (la cellule de début de cycle).
2. Pour chaque réaction qu’il connaît, il calcule jusqu’où elle peut aller (`ξ_max`).
3. S’il y a plusieurs organismes dans la même cellule, chaque réaction demande les quantités qu’elle consommerait selon ses **coefficients stœchiométriques**. Si la somme des demandes dépasse le stock disponible, toutes les demandes portant sur ce réactif sont réduites **dans la même proportion**. Une réaction ne progresse que si tous ses réactifs sont disponibles dans les bonnes proportions : le réactif limitant fixe son avancement, et les autres réactifs ne sont pas consommés au-delà. Toutes les demandes sont calculées et résolues avant qu’un stock ne change ([conception 05, §6](docs/milestones/M1/design/05-sources-substances-environnement.md)).
4. On applique les réactions : les réactifs sont retirés, les produits ajoutés et l’énergie créditée. Les produits ne sont disponibles qu’au cycle suivant.

```mermaid
sequenceDiagram
    participant Org as Organisme
    participant Cell as Cellule
    participant Allo as Allocateur
    
    Org->>Cell: Quelles substances sont disponibles ?
    Cell-->>Org: Quantités
    Org->>Allo: Voici mes demandes
    Allo->>Allo: Calcul proportionnel
    Allo-->>Org: Quantité allouée
    Org->>Cell: Consommation + Production
    Org->>Org: Gain d'énergie
```

### 5.4 La grille spatiale

L’espace est découpé en une **grille 3D régulière** de cellules.

- Deux organismes dans la **même cellule** partagent exactement les mêmes stocks.
- Deux organismes dans des cellules différentes ne se voient pas (pas de diffusion en M1).
- La position de l’organisme est continue, mais l’accès aux ressources est discret.

### 5.5 Seuil de neutralisation : τ = 0

C’est une décision récente, consignée dans l’[ADR-0002](docs/ADR/0002-seuil-neutralisation-tau-zero-m1.md) (décision τ-01, validée par l’utilisateur).

**Le problème** : les calculs en virgule flottante peuvent produire de toutes petites quantités positives dont l’origine est numérique, par exemple `0.0000000000001`. Une approche consiste à neutraliser (ignorer) les valeurs sous un seuil `τ`.

**La décision** : en M1, `τ = 0`.

- Toute quantité strictement positive, finie et valide est **exploitable**. Une petite quantité positive n’est pas ignorée au seul motif qu’elle est petite.
- Un stock **nul** signifie qu’aucune ressource n’est exploitable.
- Un stock **négatif** est une violation d’invariant. Il n’est pas ramené à zéro par un clamp : la valeur est rejetée.
- La neutralisation par seuil est **désactivée** en M1.

**Ce que cette décision ne fait pas** :

- Elle ne résout pas les erreurs d’arrondi des bilans de matière ou d’énergie. Ces bilans auront leur propre tolérance.
- Elle ne fixe pas la tolérance des allocations (`C_total ≤ Q`, `stock_final ≥ 0`), ni `ε_dir` (tolérance sur la normalité des directions). Ce sont des sujets distincts, toujours ouverts.
- Elle n’affirme pas qu’une petite valeur positive est une quantité physique réelle : τ ne sert pas à distinguer les erreurs numériques des phénomènes physiques.

---

## 6. Politique numérique (version simple)

Quelques règles d’or. Elles sont décidées ou validées ; leur réalisation technique est distincte (voir la section 8).

| Règle | Explication | État |
|-------|-------------|------|
| **Non défini ≠ zéro** | Un paramètre oublié est une erreur, pas une valeur par défaut à 0. | Appliquée dans les composants déjà écrits. |
| **Pas de correction silencieuse** | Une valeur négative ou invalide fait échouer le cycle. On ne la « répare » pas en douce. | Appliquée dans les composants déjà écrits. La logique de cycle n’existe pas encore. |
| **Float64 en interne** | Les positions et les calculs géométriques passeront en double précision (décision D1). | Décidé, non implémenté : le code utilise encore des `Vector3` en float32. |
| **Persistance exacte** | Les valeurs critiques seront sauvegardées en hexadécimal IEEE 754 (bits exacts), décision D3. | Décidé, non implémenté. Une mesure préliminaire est rapportée dans le suivi ; elle ne remplace pas les tests du format. |
| **15 chiffres max** | Les saisies décimales sont limitées à 15 chiffres significatifs ; au-delà, rejet ou saisie hexadécimale. | Validé, non implémenté. |

---

## 7. Cycle de simulation (vue simplifiée)

Le temps avance par **pas fixes de 1/30 de seconde** (30 Hz).

Pour chaque cycle, les demandes de tous les organismes sont calculées à partir du **même état initial**. L’allocation est résolue avant toute modification des stocks. Le schéma reprend les étapes 1 à 15 de la [conception 01, §11.1](docs/milestones/M1/design/01-organisme-unicellulaire.md), dans leur ordre et sans renumérotation. Entre l’application des réactions (étape 6) et la récupération de l’énergie (étape 7), la [conception 05, §8.3](docs/milestones/M1/design/05-sources-substances-environnement.md) prévoit une **phase complémentaire de gestion des stocks** : le renouvellement environnemental, puis la validation de tous les stocks. Cette validation vérifie que chaque stock est fini et positif ou nul. Si elle échoue, le cycle échoue.

```mermaid
flowchart TD
    subgraph CYCLE["Cycle (pas fixe de 1/30 s), étapes de la conception 01 §11.1"]
        A["1. Lecture de l'état initial des organismes vivants"] --> B["2. Lecture de l'environnement<br/>à la cellule de début de cycle"]
        B --> C["3. Évaluation des réactions possibles (ξ_max)"]
        C --> D["4. Calcul global des demandes en réactifs"]
        D --> E["5. Résolution concurrentielle par cellule<br/>(avant toute modification des stocks)"]
        E --> F["6. Application des consommations et productions"]
        F --> G["Phase complémentaire des stocks<br/>Renouvellement environnemental (05 §8.3)"]
        G --> V{"Stocks finis et ≥ 0 ?"}
        V -->|oui| H["7. Récupération de l'énergie"]
        H --> I["8. Calcul de la maintenance"]
        I --> J["9. Déplacement et distance réelle"]
        J --> K["10. Coût énergétique du déplacement"]
        K --> L["11. Bilan des réserves et bornage"]
        L --> M["12. Vérification de la survie"]
        M --> N["13 à 15. Historique, compteurs et directions"]
    end
    N --> O["Nouvel état publié"]
    CYCLE -. "erreur pendant une phase" .-> ABORT["Cycle abandonné<br/>état précédent conservé"]
    V -->|non| ABORT
```

Ce schéma est une vulgarisation. Les conceptions [01 (§11.1)](docs/milestones/M1/design/01-organisme-unicellulaire.md) et [05 (§8.3)](docs/milestones/M1/design/05-sources-substances-environnement.md) restent **normatives**. Le cycle complet n’est pas implémenté à ce stade.

**Règle importante** : si une seule erreur survient pendant le cycle, **tout le cycle est annulé**. On ne publie jamais un état partiel.

---

## 8. Ce qui est déjà fait vs ce qui reste

### Réalisé (code)

- `OpResult` (Implémentation 01).
- `Substance` + `SubstanceRegistry` (Implémentation 01).
- `MetabolicReaction` + `ReactionValidator` (Implémentation 02).
- `Cell`, `AquaticEnvironment`, `EnvironmentGrid` : géométrie, indexation, renouvellement et invariants (Implémentation 03). **Réalisé, non validé formellement.**
- Dernière exécution documentée des tests : 348 assertions, 0 échec (voir le suivi M1).

Non implémenté à ce stade : lecture des stocks (`read_stock`), calcul métabolique, allocation, cycle complet, persistance, scène principale.

### Conception existante (non codée)

- Modèle de l’organisme (conception 01, V2.5.2). Validée historiquement ; à revalider après la synchronisation float64.
- Allocation concurrentielle des ressources (conception 05, V2.6.0). Validée.
- Bilan énergétique et mortalité (conception 01). À revalider.
- Mouvement (conception 01, §10). À revalider.
- Format de sauvegarde autonome. La décision de principe est validée ; le format v1 est en attente de validation humaine.

### Décidé, mais pas encore implémenté

- Contrat numérique float64 (D1) : sa migration du code et des tests n’est pas achevée.
- Persistance exacte en hexadécimal IEEE 754 (D3).
- Règle des 15 chiffres significatifs pour les saisies décimales.

### Encore ouvert

- Tolérances d’arrondi pour les bilans matière et énergie, et pour les allocations (`C_total ≤ Q`, `stock_final ≥ 0`).
- `ε_dir` (tolérance sur la normalité des directions).
- Asphyxie (décision non arbitrée, périmètre et seuil à définir).
- Reproductibilité entre plateformes (non démontrée).
- Visualisation.
- Benchmark.

---

## 9. Résumé en une phrase

> AIMERGENT construit un moteur de simulation de vie **honnête**, qui vise un **déterminisme contrôlé** et reste **extensible**, en commençant par le plus petit organisme possible et en refusant les raccourcis numériques ou biologiques trop faciles.

---

## 10. Où aller ensuite ?

| Si tu veux… | Lis… |
|-------------|------|
| Les règles du projet | [`AGENTS.md`](AGENTS.md) |
| L’architecture détaillée | [`docs/ADR/0001-architecture-m0.md`](docs/ADR/0001-architecture-m0.md) |
| Le seuil τ = 0 | [`docs/ADR/0002-seuil-neutralisation-tau-zero-m1.md`](docs/ADR/0002-seuil-neutralisation-tau-zero-m1.md) |
| Le suivi actuel de M1 | [`docs/milestones/M1/M1_In_Progress.md`](docs/milestones/M1/M1_In_Progress.md) |
| La politique des nombres | [`docs/milestones/M1/design/06-politique-numerique.md`](docs/milestones/M1/design/06-politique-numerique.md) |
| Le vocabulaire | [`docs/glossaire.md`](docs/glossaire.md) |

---

*Document de vulgarisation — AIMERGENT — 31 décembre 2026*
