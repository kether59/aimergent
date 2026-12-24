# AIMERGENT — ARCHITECTURE M0 VALIDÉE

**Status** : VALIDÉE
**Date** : 2026-12-20
**Auteur** : Architecte logiciel simulation biologique

## 1. Vision du projet

Simulateur de vie et d'évolution sous Godot 4.x, avec deux axes fondamentaux :
- **A — Origine de la vie** : organismes unicellulaires, métabolisme, reproduction, mutations, hérédité et évolution.
- **B — Écosystèmes** : populations, ressources, compétition, prédation, symbiose et sélection naturelle.

## 2. Architectures validées

### 2.1. Moteurs du système

| Moteur | Responsabilité | Statut |
|--------|----------------|--------|
| Environmental Engine | Champs continus (température, oxygène), sources ponctuelles nutriments | Validé |
| Biological Engine | Métabolisme bilan ΔE = gained - consumed, réserves énergétiques | Validé |
| Genetics Engine | Progression M1→M2→M3 stricte, pas de génome M1/M2 | Validé |
| Ecology Engine | Reporté M5, interactions émergentes | Validé (futur) |
| Physics Engine | Mouvement biologique direct, pas Jolt Physics M1 | Validé |
| Rendering Engine | Dissociation Node organisme → données pures | Validé |
| AI Engine | Ollama optionnelle, jamais indispensable | Validé |
| Persistence Engine | Sauvegarde état complet, graine, grid reconstruction | Validé |

### 2.2. Conventions établies

| Convention | Détails |
|------------|---------|
| Langage | GDScript 4.x typé, principal |
| Fréquence simulation | 30 Hz fixe, déterministe |
| Rendu | Indépendant, pull from état simulation |
| Organisation | Pas de Node Godot par organisme |
| IA locale | Ollama optionnelle, jamais calculs fondamentaux |
| Dépendances | Natif Godot privilégié, aucun framework lourd |

### 2.3. Progression M1 à M5

| Milestone | Objectif | Périmètre |
|-----------|----------|-----------|
| **M1** | Organisme unicellulaire élémentaire | Métabolisme, absorption, déplacement, survie/mortalité, reproductibilité graine. |
| **M2** | Reproduction asexuée copie stricte | Division, coût énergétique, transmission paramètres identiques parent→descendant, pas mutation. |
| **M3** | Génétique et mutations | Introduction génome 4 traits, hérédité, mutations Gaussian, variabilité générationnelle. |
| **M4** | Sélection naturelle et évolution | Survie différentielle, adaptation contingente, dérive génétique populations petites. |
| **M5** | Interactions écologiques | Compétition, prédation basique, symbiose, dynamique populations. |

**Aucun débordement de périmètre** : chaque milestone a des exclusions définies.

### 2.4. Bilans scientifique

| Bilan | Formule | Unités |
|-------|---------|--------|
| Énergie | ΔRéserves = E_gained - E_consumed | Unités énergie abstraites |
| Matière | ΔM_stockée = M_assimilée - M_rejetée - M_perdue | Unités matière (simplifié M1) |

**Distinction claire** : énergie et matière traitées séparément, jamais additionnées directement.

### 2.5. Corrections M0 V3 → M0 V3.1 → Validation

| Point | Correction | Statut |
|-------|------------|--------|
| Convention signes énergétique | ΔE = gained - consumed, tous coefficients > 0 | Validé |
| Progression génétique | M1 paramètres fixes → M2 copie stricte → M3 génome | Validé |
| Modèle environnemental | Champs continus + grid query, pas cellules 20m fixes | Validé |
| Déterminisme | 4 types reproductibilité clarifiés, pas promesse inter-machine | Validé |
| Jolt Physics | Non M1, mouvement biologique direct | Validé |
| Sauvegarde | JSON avec rng_states complets, reconstruction grid | Validé |
| Performances | Indicateurs mesurés config cible, pas objectifs arbitraires | Validé |

## 3. Limites assumées

1. Simplification énergie/matière : cohérent interne, pas biologique réaliste.
2. Environnement uniforme M1 : base de départ, enrichissement progressif.
3. Déterminisme limité inter-matériel : variation arrondi flottant possible.
4. Bilan matière simplifié : suffisant comportements émergents M1.
5. Pas d'IA/LLM fondamentale : simulations règles pures.

## 4. Clôture M0

**M0 est considéré comme clôturé** avec l'ensemble des décisions validées.

**Prochain step** : Conception détaillée M1 avec les 11 sujets identifiés (structure données organisme, sources nutritives, modèle énergétique, modèle matière simplifié, cycle 30 Hz, règles mouvement, mortalité/asphyxie, déterminisme/sauvegarde, tests unitaires/simulation, visualisation Godot, benchmark).

---

*Document généré dans le cadre du projet AIMERGENT — Mission M0 Architecture*