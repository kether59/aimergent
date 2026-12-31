# AIMERGENT — Index de la documentation

Cet index indique dans quel ordre lire la documentation et quel document fait autorité sur chaque sujet. Il ne reprend pas le contenu des documents : en cas de doute, le document cité prévaut.

## 1. Ordre de lecture recommandé

Pour un nouvel arrivant, un contributeur ou un agent :

| # | Document | Rôle |
|---|----------|------|
| 1 | [`../AGENTS.md`](../AGENTS.md) | Règles du projet : vision, philosophie, règles scientifiques, déterminisme, Git, méthode de travail. À lire en premier. |
| 2 | [`architecture/overview.md`](architecture/overview.md) | Vue d'ensemble de l'architecture et renvois vers les décisions. |
| 3 | [`ADR/0001-architecture-m0.md`](ADR/0001-architecture-m0.md) | Décisions d'architecture de M0 (statut ACCEPTED). |
| 4 | [`milestones/M0/M0_Validated.md`](milestones/M0/M0_Validated.md) | Périmètre validé de M0. |
| 5 | [`glossaire.md`](glossaire.md) | Termes physiques, numériques, biologiques et de code. Utile avant de lire les conceptions. |
| 6 | [`milestones/M1/M1_In_Progress.md`](milestones/M1/M1_In_Progress.md) | Journal de M1 : décisions validées, arbitrages, points ouverts, état des documents et du code. |
| 7 | [`milestones/M1/design/01-organisme-unicellulaire.md`](milestones/M1/design/01-organisme-unicellulaire.md) | Modèle de l'organisme unicellulaire (V2.5.2, validée historiquement ; synchronisation float64 nécessitant une revalidation humaine). |
| 8 | [`milestones/M1/design/05-sources-substances-environnement.md`](milestones/M1/design/05-sources-substances-environnement.md) | Substances, stocks, renouvellement et allocation (V2.6.0, validée). |
| 9 | [`milestones/M1/design/06-politique-numerique.md`](milestones/M1/design/06-politique-numerique.md) | Politique numérique (synthèse) : décisions validées, points encore ouverts et éléments non implémentés. Validation humaine non accordée. |
| 10 | [`milestones/M1/design/02-modele-donnees-et-persistance.md`](milestones/M1/design/02-modele-donnees-et-persistance.md) | Modèle de données, validation, persistance. Harmonisé, validation humaine en attente. |
| 11 | [`milestones/M1/design/03-interfaces-composants.md`](milestones/M1/design/03-interfaces-composants.md) | Interfaces et contrats entre composants. Harmonisé, validation humaine en attente. |
| 12 | [`milestones/M1/design/04-strategie-tests-tdd.md`](milestones/M1/design/04-strategie-tests-tdd.md) | Stratégie de tests TDD, matrice de couverture, migration. Synchronisée float64 ; validation humaine non accordée, tests float64 non écrits. |

Les documents de la section 6 à 12 sont ceux de M1. Le document `M1_Corrective_Report.md` est un rapport historique de corrections ; il n'est pas une référence.

## 2. Qui fait autorité sur quel sujet

| Sujet | Document qui fait autorité |
|-------|----------------------------|
| Règles du projet, méthode, Git, déterminisme | `AGENTS.md` |
| Architecture générale M0 | `ADR/0001-architecture-m0.md` |
| Organisme, réactions, énergie, mouvement, RNG | `milestones/M1/design/01-organisme-unicellulaire.md` |
| Substances, stocks, renouvellement, allocation concurrente | `milestones/M1/design/05-sources-substances-environnement.md` |
| Modèle de données, validation, persistance | `milestones/M1/design/02-modele-donnees-et-persistance.md` |
| Interfaces, contrats `OpResult`, signatures | `milestones/M1/design/03-interfaces-composants.md` |
| Tests, matrice de couverture, migration | `milestones/M1/design/04-strategie-tests-tdd.md` |
| Seuil de neutralisation τ = 0 (décision τ-01) | `ADR/0002-seuil-neutralisation-tau-zero-m1.md` |
| Contrats énergétiques M1 (D1 à D10 : bilan pur, `reserves_max` unique, catégories d'erreur) | `ADR/0003-contrats-energetiques-m1.md` |
| Tolérances, seuils, contrat numérique float64, 15 chiffres | `milestones/M1/design/06-politique-numerique.md` (synthèse) ; sources : 01 §9.0 à §9.3, 02 §5.6, §6.1, §8.3 |
| Décisions utilisateur, arbitrages ouverts, état d'avancement | `milestones/M1/M1_In_Progress.md` |
| Termes et conventions de vocabulaire | `glossaire.md` |

## 3. Règles de lecture

- Un statut « validé » ou « harmonisé » ne signifie pas que le code existe. Le code réel est décrit dans `M1_In_Progress.md`, section 3.
- Une décision validée n'est pas la même chose qu'une décision implémentée (D1 à D5 et la règle des 15 chiffres sont validées, non implémentées).
- Une valeur non fixée n'est pas une valeur nulle. τ = 0 en M1 (décision τ-01, ADR-0002) ; ε_dir et les tolérances d'arrondi restent ouverts ; voir `06-politique-numerique.md`.
- Attention à la casse : le dossier des décisions d'architecture s'écrit `docs/ADR/` (majuscules), et les dossiers `milestones/M0/` et `milestones/M1/` gardent leur majuscule. Les liens doivent reprendre les chemins tels qu'ils figurent dans l'arbre Git, car la casse est distinguée sur certains systèmes de fichiers.
