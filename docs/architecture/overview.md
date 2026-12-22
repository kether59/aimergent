# AIMERGENT — Vue d'ensemble de l'architecture

Document de synthèse courte renvoyant vers les ADR correspondants.

## Objectif

Fournir une vue d'ensemble de l'architecture AIMERGENT sans dupliquer le contenu complet des ADR. Ce document sert de point d'entrée rapide pour comprendre la structure du projet.

## Architecture générale

Le projet se compose de 8 moteurs principaux, dont les décisions sont documentées dans l'ADR-0001 :

1. **Environmental Engine** — Champs continus et sources ponctuelles.
2. **Biological Engine** — Métabolisme et bilan énergétique.
3. **Genetics Engine** — Hérédité et mutations (progression M1→M3).
4. **Ecology Engine** — Interactions populations (M5 au-delà).
5. **Physics Engine** — Mouvement biologique direct.
6. **Rendering Engine** — Dissociation simulation/rendu.
7. **AI Engine** — Ollama optionnelle, événements uniquement.
8. **Persistence Engine** — Sauvegarde et reproductibilité.

## Statuts des milestones

| Milestone | Statut | Objectif |
|-----------|--------|----------|
| **M0** | VALIDÉ | Architecture et fondations validées. |
| **M1** | EN COURS D'ÉCRITURE | Organisme unicellulaire élémentaire. |
| **M2** | PLANIFIÉ | Reproduction asexuée copie stricte. |
| **M3** | PLANIFIÉ | Génétique, hérédité et mutations. |
| **M4** | PLANIFIÉ | Sélection naturelle et évolution. |
| **M5** | PLANIFIÉ | Interactions écologiques. |

## Références rapides

- **Décisions architecturales** : ADR-0001 (`docs/adr/0001-architecture-m0.md`).
- **Validation M0** : `docs/milestones/M0/M0_Validated.md`.
- **Conception M1** : `docs/milestones/M1/M1_In_Progress.md`.
- **Philosophie** : `AGENTS.md`.
- **Progression détaillée** : Voyez les sections respectives dans l'ADR-0001.

## Liens internes

- Tous les ADR sont dans `docs/adr/`.
- Les milestones sont dans `docs/milestones/`.
- Vue d'ensemble du projet : `AGENTS.md`.

*Fin de la vue d'ensemble.*