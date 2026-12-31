

# AIMERGENT — Guide de vulgarisation des décisions

**Date** : 31 décembre 2026  
**Objectif** : Expliquer de façon claire et accessible toutes les grandes décisions prises jusqu’à présent, sans entrer dans les détails techniques des documents de conception.

Ce document ne remplace pas les ADR ni les conceptions. Il sert de **point d’entrée** pour comprendre la logique globale du projet.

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
- On ne triche jamais avec les nombres (pas de « clamp » silencieux pour cacher un problème).
- On n’invente pas de valeurs scientifiques « magiques ».
- Toute simplification est **explicitement documentée** comme telle.
- La simulation doit être **reproductible** : même graine → même résultat (sur la même machine).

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

Le système est découpé en 8 moteurs bien séparés :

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

| Moteur | Rôle | Statut actuel |
|--------|------|---------------|
| **Environmental** | Température, oxygène, nutriments, grille spatiale | Partiellement implémenté |
| **Biological** | Métabolisme, énergie, survie | Conception validée |
| **Genetics** | Hérédité + mutations | Reporté à M3 |
| **Ecology** | Interactions entre organismes | Reporté à M5 |
| **Physics** | Mouvement simple | Conception validée |
| **Rendering** | Affichage (dissocié) | Non commencé |
| **AI** | Commentaires / narration (optionnel) | Futur |
| **Persistence** | Sauvegarde / chargement | Conception validée |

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

---

## 5. Les grandes décisions de M1

### 5.1 Ce qu’est un organisme en M1

Un organisme M1 est volontairement très simple :

- Il a une **position** dans l’espace.
- Il a des **réserves d’énergie**.
- Il possède une liste de **réactions métaboliques** qu’il peut faire.
- Il n’a **pas** de génome.
- Il n’a **pas** de stock de matière interne (pas de biomasse).
- Il meurt uniquement quand ses réserves d’énergie tombent à zéro.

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

1. L’organisme regarde les substances présentes dans **sa cellule** de la grille.
2. Pour chaque réaction qu’il connaît, il calcule jusqu’où il peut aller (`ξ_max`).
3. S’il y a plusieurs organismes dans la même cellule, les ressources sont partagées **proportionnellement** (allocation concurrentielle stœchiométrique).
4. On applique les réactions, on retire les réactifs, on ajoute les produits, on crédite l’énergie.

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

### 5.5 Décision τ = 0 (seuil de neutralisation)

C’est la décision la plus récente (ADR-0002).

**Problème** : en informatique, les nombres flottants produisent parfois de toutes petites quantités positives parasites (ex. `0.0000000000001`).

**Deux options possibles** :
- Les ignorer en dessous d’un seuil `τ` (neutralisation).
- Les accepter toutes.

**Décision prise** : `τ = 0`.

→ Toute quantité strictement positive est considérée comme exploitable.  
→ On ne cache rien.  
→ C’est plus simple et plus honnête pour M1.

---

## 6. Politique numérique (version simple)

Quelques règles d’or :

| Règle | Explication |
|-------|-------------|
| **Non défini ≠ zéro** | Un paramètre oublié est une erreur, pas une valeur par défaut à 0. |
| **Pas de correction silencieuse** | Une valeur négative ou invalide fait échouer le cycle. On ne la « répare » pas en douce. |
| **Float64 en interne** | Les calculs importants se font en double précision. |
| **Persistance exacte** | Les valeurs critiques sont sauvegardées en hexadécimal IEEE 754 (bits exacts). |
| **15 chiffres max** | On limite les saisies décimales pour éviter les surprises d’arrondi. |

---

## 7. Cycle de simulation (vue simplifiée)

Le temps avance par **pas fixes de 1/30 de seconde** (30 Hz).

À chaque cycle, on fait dans l’ordre :

```mermaid
flowchart TD
    A[1. Lire l'état] --> B[2. Environnement<br/>renouvellement]
    B --> C[3. Biologie<br/>métabolisme + mouvement]
    C --> D[4. Interactions]
    D --> E[5. Validation + Application]
    
    E -->|Erreur| F[Abandon du cycle<br/>état précédent conservé]
    E -->|OK| G[Nouvel état publié]
```

**Règle importante** : si une seule erreur survient pendant le cycle, **tout le cycle est annulé**. On ne publie jamais un état partiel.

---

## 8. Ce qui est déjà fait vs ce qui reste

### Déjà réalisé (code)

- `OpResult` (gestion propre des succès/erreurs)
- `Substance` + `SubstanceRegistry`
- `MetabolicReaction` + `ReactionValidator`
- `Cell`, `AquaticEnvironment`, `EnvironmentGrid` (géométrie + invariants)

### Conception validée (mais pas encore codée)

- Modèle complet de l’organisme
- Allocation concurrentielle des ressources
- Bilan énergétique et mortalité
- Mouvement
- Format de sauvegarde autonome

### Encore ouvert

- Tolérances d’arrondi pour les bilans matière
- `ε_dir` (tolérance sur la normalité des directions)
- Asphyxie (volontairement reportée)
- Visualisation
- Benchmark

---

## 9. Résumé en une phrase

> AIMERGENT construit un moteur de simulation de vie **honnête**, **déterministe** et **extensible**, en commençant par le plus petit organisme possible et en refusant tous les raccourcis numériques ou biologiques trop faciles.

---

## 10. Où aller ensuite ?

| Si tu veux… | Lis… |
|-------------|------|
| Les règles du projet | `AGENTS.md` |
| L’architecture détaillée | `docs/adr/0001-architecture-m0.md` |
| Le suivi actuel de M1 | `docs/milestones/M1/M1_In_Progress.md` |
| La politique des nombres | `docs/milestones/M1/design/06-politique-numerique.md` |
| Le vocabulaire | `docs/glossaire.md` |

---

*Document de vulgarisation — AIMERGENT — 31 décembre 2026*