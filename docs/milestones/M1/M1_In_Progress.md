# AIMERGENT — CONCEPTION ET SUIVI M1

**Date** : 2026-12-30 (dernière mise à jour : Implémentation 01)
**Étape** : Implémentation 01 — fondations de données (`Substance`, `SubstanceRegistry`, `OpResult`). La conception reste harmonisée ; la validation finale appartient à l'utilisateur.
**Implémentation** : **démarrée**. Le code de production de l'Implémentation 01 existe dans `src/` (`src/core/op_result.gd`, `src/data/substance.gd`, `src/data/substance_registry.gd`). Le reste de M1 (métabolisme, environnement, allocation, cycle, persistance, etc.) n'est **pas** implémenté. Les fixtures de `tests/` restent inchangées.

---

## 1. Décisions humaines validées (définitives pour M1)

| Décision | Contenu | Où c'est appliqué |
|----------|---------|-------------------|
| **A — Persistance autonome** | Option 1 : sauvegarde JSON autonome contenant l'état dynamique et la configuration complète (registre `substances`, `reactions`, géométrie, paramètres, `seed`, `initial_stocks`, `renewal_rates`). Aucune dépendance à des ressources externes pour restaurer. Les Resource Godot ne servent qu'à éditer les scénarios. | 02 §7.2, §8 ; 03 §2.J |
| **B — Gestion des erreurs** | Toute erreur d'une phase du cycle invalide le cycle complet. Aucun état partiel publié, état précédent intact, aucune poursuite en mode dégradé, erreur propagée au `SimulationEngine` avec catégorie et contexte. | 02 §6.3 ; 03 §1.1, §4 |
| **C — Restauration forcée supprimée** | Toute sauvegarde invalide, incomplète ou incompatible est refusée. Aucun champ obligatoire n'est complété par une valeur par défaut. Un futur outil de diagnostic sera conçu séparément. | 02 §8.1, §8.2 ; 03 §2.J |
| **D — Indexation des cellules** | `cell_id = x + grid_dims.x * (y + grid_dims.y * z)`, identique partout. Aucune autre convention. | 02 §5.5, §12 ; 03 §1.1 (règle 7) ; 05 §3 |

Décisions de conception antérieures, confirmées :

| Décision | Contenu |
|----------|---------|
| RNG : Option 2 | Génération déterministe par événement (`seed + organism_id + cycle + event_type + context_index`), sans état RNG persistant (01 §12.1). |
| Grille 3D régulière | Confirmée ; `grid_origin = world_min` (01 §9.1). |
| Version de sauvegarde | `save_format_version = 1` au lancement de M1 (02 §3.7, §8). |
| Conception 01 | **V2.5.2, validée**. Lecture seule dans cette mission. |
| Conception 05 | **V2.6.0, validée** : règles d'allocation, de renouvellement et de sources. Les règles scientifiques et mathématiques n'ont pas été modifiées. |

---

## 2. Statut des documents de conception

| Document | Version | Statut |
|----------|---------|--------|
| `design/01-organisme-unicellulaire.md` | V2.5.2 | Validé. Non modifié. |
| `design/02-modele-donnees-et-persistance.md` | Harmonisé (revue finale) | Prêt pour validation humaine finale. |
| `design/03-interfaces-composants.md` | Harmonisé (revue finale) | Prêt pour validation humaine finale ; points de la section 10 ouverts. |
| `design/04-strategie-tests-tdd.md` | Harmonisé (revue finale) | Prêt pour validation humaine finale. Tests « à écrire » non implémentés. |
| `design/05-sources-substances-environnement.md` | V2.6.0 | Validé par l'utilisateur. Références et statuts harmonisés. |

---

## 3. Suivi des sujets M1

Légende des statuts de conception : **validée** (décision ou document validé) ; **prête pour validation** (harmonisée, en attente de validation humaine finale) ; **décision ouverte** (à trancher).

| # | Sujet | Conception | Implémentation | Tests existants | Tests à écrire |
|---|-------|------------|----------------|-----------------|----------------|
| 1 | Structure d'un organisme | **Validée** (01 V2.5.2 ; structure `Organism` en 02 §3.3) | Non commencée | Aucun | T-01, T-12, T-13 (01) |
| 2 | Sources nutritives et substances (stocks, renouvellement, allocation) | **Validée** (05 V2.6.0) ; registre et persistance **prêts pour validation** (02, 03) | **Partielle** : `Substance`, `SubstanceRegistry`, `OpResult` implémentés (Implémentation 01, §3 bis). Stocks, renouvellement, allocation : non implémentés | `TestOpResult`, `TestSubstances`, `TestSubstanceRegistry` : 77 assertions au total pour les trois suites, PASS, sur les classes de production | Stocks (`Cell`, `EnvironmentGrid`), renouvellement, allocation (04 §5.3) |
| 3 | Modèle énergétique (`ΔR = gain − dépense`, maintenance, déplacement, seuil de mortalité) | **Validée** (01 §6, T-02 à T-05) ; `EnergySystem` **prêt pour validation** (03 §2.G) | Non commencée | Aucun | Bilan énergétique, mortalité (04 §5.3) |
| 4 | Modèle simplifié de matière (absorbée, assimilée, perdue) | **Validée** (01 §9.3, 05 §6) | Non commencée | Aucun | Bilan matière, neutralisation (04 §5.3) |
| 5 | Cycle fixe à 30 Hz | Ordre du cycle **validé** (01 §11.1) ; pseudo-code `run_cycle` **prêt pour validation** (03 §4) | Non commencée | Aucun | Abandon atomique, déterminisme (04 §5.3) |
| 6 | Règles de mouvement | **Validée** (01 §10, T-05, T-16) ; `MovementSystem` **prêt pour validation** (03 §2.F) | Non commencée | Aucun | `MovementSystem.move` (04 §5.3) |
| 7 | Mortalité et asphyxie | Mortalité énergétique **validée** (01 §6.5, T-03). **Décision ouverte** pour l'asphyxie : périmètre et seuil non arbitrés (hors moteur générique). | Non commencée | Aucun | Mortalité énergétique (04 §5.3) ; asphyxie après décision |
| 8 | Déterminisme et sauvegarde | Décisions **A, C, D** et RNG Option 2 **validées** ; format JSON v1 et contrats de restauration **prêts pour validation** (02 §7–§8) | Non commencée | Aucun | Déterminisme, sauvegarde autonome, restauration invalide (04 §5.3) |
| 9 | Tests unitaires et tests de simulation | Stratégie **harmonisée** (04) | Infrastructure de test en place (runner, harness) | **4 suites, 85 assertions, PASS** : 3 suites sur les classes de production (Implémentation 01) ; `TestReactionValidator` (8) reste sur des stubs | Voir 04 §5.3 et §6 |
| 10 | Visualisation Godot | **Non conçue** en M1 | Non commencée | Aucun | Hors périmètre de cette revue |
| 11 | Benchmark | **Non conçu** en M1 | Non commencée | Aucun | Hors périmètre de cette revue |

Le sujet 2 n'est plus traité comme « zone d'influence par rayon » : cette formulation est supplantée par la grille 3D régulière (05 §3).

---

## 3 bis. Implémentation 01 — Substance, SubstanceRegistry, OpResult

Mission conduite en TDD : tests écrits avant le code, échec constaté avant implémentation (runner : code de sortie 1), puis succès.

| Composant | Fichier | Implémenté | Testé | Validé techniquement |
|-----------|---------|------------|-------|----------------------|
| `OpResult` | `src/core/op_result.gd` | Oui | `TestOpResult` : 21 assertions, PASS | Oui |
| `Substance` | `src/data/substance.gd` | Oui | `TestSubstances` : 19 assertions, PASS | Oui |
| `SubstanceRegistry` | `src/data/substance_registry.gd` | Oui | `TestSubstanceRegistry` : 37 assertions, PASS | Oui |

- **Implémenté** : les trois composants ci-dessus, et le retrait des stubs `Substance` / `SubstanceRegistry` (remplacés par la production).
- **Testé** : tests sur les vraies classes de production ; contrôle de sensibilité réalisé (désactivation temporaire du contrôle de doublon : 6 échecs détectés, puis restauration).
- **Validé techniquement** : runner officiel `tests/run_tests.ps1` (Godot 4.8.stable) : 85 assertions, 0 échec, code de sortie 0 ; `test_runner.gd` (second runner) : 85 assertions, code de sortie 0 ; aucun avertissement GDScript dans les sorties.
- **Choix d'implémentation** (non tranchés par 02/03, à valider) :
  - identifiant : entier ≥ 1 (02 §4 : « entier positif »), 0 et négatifs refusés en `INVALID_VALUE` ;
  - nom non vide exigé (`MISSING_FIELD`) : règle de validité ajoutée, absente de 02/03 ;
  - unité : seule `"UQS"` admise (`INVALID_VALUE`) ;
  - le registre stocke une copie de la substance validée (données figées après enregistrement) ;
  - `get_substance()` retourne une copie indépendante, jamais l'instance interne (correctif d'encapsulation, voir ci-dessous) ;
  - `OpResult` : construction par fabriques `ok`, `ok_empty`, `error` ; `ok(null)` est requalifié en `ERROR` ; `OpResult.new()` seul est un `ERROR` ; catégorie absente hors `ERROR` représentée par `OpResult.NO_CATEGORY` (-1) ;
  - propagation : vérification explicite `if r.is_error(): return r` (pas de helper `try`).
- **Note de procédure** : après ajout d'un `class_name`, Godot doit reconstruire son cache de classes (`godot --headless --path <projet> --import`) avant que les scripts de test puissent les résoudre.
- **Constat de démarrage** : `godot --headless --path <projet>` charge le projet sans erreur de parsing, mais signale « no main scene defined » : le projet ne contient encore aucune scène, ce qui est attendu à ce stade.
- **En attente** : validation humaine de cette implémentation et des choix ci-dessus.
- **Non implémenté** (hors périmètre de cette mission) : `MetabolicReaction` réel, `ReactionValidator` réel, `Cell`, `Environment`/`EnvironmentGrid`, `Organism`, `SimulationConfig`, `OpResult`-based `StockReading`, métabolisme, allocation, renouvellement, cycle, persistance, RNG, déplacement, rendu.

---

## 4. Tests

- **Tests existants et exécutés** (Godot 4.8.stable, `tests/run_tests.ps1`, code de sortie 0) : `TestOpResult` (21), `TestSubstances` (19), `TestSubstanceRegistry` (37) sur les classes de production ; `TestReactionValidator` (8) sur des stubs (`ReactionValidator`, `MetabolicReaction`, hors périmètre de l'Implémentation 01).
- **Stubs retirés** : `tests/stubs/substance.gd` et `tests/stubs/substance_registry.gd` (leur `class_name` entrait en conflit avec la production ; leur API retournait des `String`/`bool`, non conforme à 03 §1.1).
- **Tests présents mais non exécutés** : `tests/fixtures/default_grid.gd` ne compile pas (`Vector3.new` introuvable en Godot 4.8).
- **Tests à écrire** : voir `design/04-strategie-tests-tdd.md` §5.3 (dix blocs, dont allocation concurrente, neutralisation, renouvellement, bilan énergétique, abandon atomique, déterminisme, sauvegarde autonome et restauration invalide).

Aucun de ces tests à écrire n'est déclaré existant.

---

## 5. Décisions encore ouvertes

1. **Tolérances numériques** (bloquant pour `EnvironmentGrid.read_stock` et ses tests) : valeur du seuil de neutralisation τ, convention pour `stock = τ`, tolérance d'arrondi dans `C_total ≤ Q` et `stock_final ≥ 0`, valeur de `ε_dir`. **Aucune valeur n'est inventée.** À finaliser avant l'implémentation du composant concerné (01 §9.3, 03 §10.1).
2. **Asphyxie** (sujet 7) : périmètre M1 et seuil de mortalité associé non arbitrés.
3. **Catégorie d'erreur d'une référence de réaction inconnue** : `INVALID_CONFIG` retenu (catégorie existante). Aucune catégorie `UNKNOWN_REACTION` n'a été ajoutée ; à confirmer (03 §10.11).
4. **Dérivation des identifiants RNG** : fonction de dérivation non fixée, à documenter à l'implémentation (01 §12, 03 §2.I).
5. **Type de `SimulationConfig.grid`** : `Environment`, dont `cells` reste vide en configuration. Un type de géométrie distinct serait préférable ; non bloquant (03 §10.8).
6. **Nomenclature des réserves** : `reserves_initiales` désigne la réserve de début de cycle dans 01 §6.2 et §6.5, et le paramètre de création dans 01 §15.1. Pré-existant dans 01 (lecture seule) ; 03 utilise `reserves_debut`.
7. **Mécanisme `OpResult` / `try(r)` en GDScript** : **partiellement tranché** par l'Implémentation 01. `OpResult` est implémenté (`src/core/op_result.gd`) avec fabriques `ok`, `ok_empty`, `error`. La propagation se fait par `if r.is_error(): return r` ; aucun helper `try` n'a été ajouté (03 §10.10). À confirmer par validation humaine.
8. **Écarts numériques d'opération** : 01 §9.3 demande de les tracer séparément des neutralisations. Lieu et format de cette trace à décider (03 §10.7).

---

## 6. Points bloquants

- **Validation documentaire** : aucun point bloquant. Les décisions nécessaires sont tranchées (A, B, C, D).
- **Implémentation** : le point 1 de la section 5 (tolérances) bloque l'implémentation de `EnvironmentGrid.read_stock` et de ses tests.
- **Code de test** : `tests/fixtures/default_grid.gd` ne compile pas. Hors périmètre de cette mission (aucun code de test modifié) ; à corriger avant son utilisation.

---

## 7. Synthèse des décisions humaines intégrées

- Persistance : sauvegarde JSON autonome (décision A).
- Erreurs : abandon complet du cycle, sans mode dégradé (décision B).
- Restauration : refus de toute sauvegarde non conforme, sans restauration forcée ni valeur par défaut (décision C).
- Indexation : `cell_id = x + grid_dims.x * (y + grid_dims.y * z)` partout (décision D).

Ces décisions sont **validées par l'utilisateur** : elles ne sont pas des propositions.

---

## 8. Prochaines étapes

1. Validation humaine finale des documents 02, 03, 04, 05 et de ce suivi.
2. Décision sur les tolérances numériques (section 5, point 1), puis sur l'asphyxie (point 2).
3. Implémentation incrémentale, milestone par milestone, à partir du socle validé ; tests écrits avant le code (TDD, 04 §4).
4. Mesures de performance (sujet 11) une fois le socle fonctionnel.

---

## 9. Références

- `design/01-organisme-unicellulaire.md` (V2.5.2, validé)
- `design/02-modele-donnees-et-persistance.md`
- `design/03-interfaces-composants.md`
- `design/04-strategie-tests-tdd.md`
- `design/05-sources-substances-environnement.md` (V2.6.0, validé)
- `M1_Corrective_Report.md` (historique des corrections)
- `docs/adr/0001-architecture-m0.md` (architecture M0)
