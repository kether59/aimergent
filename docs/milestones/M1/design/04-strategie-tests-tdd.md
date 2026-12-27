# AIMERGENT — Mission M1 : Stratégie de tests TDD

**Date** : 2026-12-24  
**Auteur** : OpenCode

---

## 1. Framework retenu et justification

**Solution retenue : scripts de test GDScript exécutés via un `SceneTree` headless.**

- Compatible Godot 4.x nativement, sans dépendance externe.
- Exécution headless possible (`--headless`).
- GDScript typé, pas de `Variant` inutile dans les tests.
- Simple : chaque script de test étend `SceneTree` ou `Node` et expose une méthode `test_x()` ; le runner collecte et exécute les tests.
- Pas de framework externe (GUT non retenu : ajoute une dépendance pour un besoin simple).

**Tests initiaux de données** : créations d’objets (`Substance`, `MetabolicReaction`, `Organism`), unicité des ID, valeurs initiales, distinction configuration/état dynamique.

**Tests de validation des réactions** : règles de la conception M1 §5.1 (absence de réactif, absence de produit, coefficients ≤ 0, ID inconnus, doublons intra‑liste, valeurs non finies, `energie_attribuee_par_UR < 0`, `fraction_recuperee` hors [0,1], débit négatif, incohérence ΔG, `conditions` non vide).

**Tests de l’environnement** : substance déclarée présente / absente d’une cellule, substance inconnue, quantité négative ou non finie, dimensions invalides, cellule d’une position, position sur la borne supérieure, débordements géométriques.

**Tests des réactions** (prévus) : réaction non réalisable, partielle, au débit maximal, consommation/production proportionnelles, gain énergétique, absence de gain si non réalisée. **Non implémentés** car le moteur métabolique n’existe pas encore.

**Tests de concurrence** (prévus) : concurrence entre organismes, entre réactions du même organisme, plusieurs réactifs limitants, indépendance de l’ordre initial, absence de priorité biologique, conservation comptable des stocks.

**Tests énergétiques** (prévus) : bilan net unique, maintenance sans mouvement, coût du déplacement réel, plafonnement des réserves, mortalité si réserves nulles, absence de double clamp. **Non implémentés**.

**Tests du cycle biologique** (prévus) : lecture cellule de début de cycle, allocation globale avant modification des stocks, produits indisponibles au cycle courant, déplacement après les réactions, mises à jour des compteurs, organismes morts exclus. **Non implémentés**.

**Tests RNG et reproductibilité** : préparés pour la stratégie RNG Option 2 (génération déterministe par événement, identifiants d'événements). Non implémentés ; ne déclarent pas de reproductibilité validée.

---

## 2. Organisation des tests

Arborescence adoptée :

```text
tests/
├── stubs/            # classes minimales de données pour les tests
│   ├── substance.gd
│   ├── substance_registry.gd
│   ├── metabolic_reaction.gd
│   └── reaction_validator.gd
├── unit/
│   ├── data/         # test_substances.gd (création, unicité, valeurs initiales)
│   ├── validation/   # test_reaction_validator.gd (règles de la conception M1)
│   └── (fichiers à venir : metabolism/, environment/, movement/, energy/)
├── integration/
│   ├── simulation/  # à venir
│   └── persistence/ # à venir
├── scientific/reactions/
├── fixtures/
│   └── default_grid.gd
└── test_runner.gd
```

Convention : chaque test s’étend de `SceneTree` ou `Node` et expose des méthodes `test_*()`. Le runner collecte les scripts dont le nom commence par `test_`, appelle leurs méthodes, et compte les échecs. Le code de sortie est non nul si un test échoue.

---

## 3. Commandes d’exécution

### Windows (PowerShell)

```powershell
.\tests\run_tests.ps1
```

Le script détecte l’exécutable Godot console dans un chemin donné (par défaut `D:\godot\Godot_v4.8-stable_win64_console.exe`) et lance Godot headless sur `res://tests/test_runner.gd`.

### Direct (PowerShell)

```powershell
& "D:\godot\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/test_runner.gd
```

### CI (GitHub Actions, documenté mais non créé ici)

```yaml
- uses: chickensoft/GodotTestAction@v1   # suggéré, non testé
```

---

## 4. TDD (convention obligatoire)

1. Écrire un test décrivant un comportement attendu (ex. « une réaction sans réactif est rejetée »).
2. Vérifier qu’il échoue pour la raison attendue.
3. Implémenter le minimum nécessaire.
4. Vérifier que le test passe.
5. Refactoriser sans changer le comportement.
6. Relancer toute la suite.
7. Conserver les tests de non-régression.

Les tests vérifient les exigences de conception, pas l’implémentation actuelle.

---

## 5. Qualité des tests

- Chaque test vérifie un comportement précis.
- Valeurs attendues explicites.
- Cas limites couverts.
- Tests indépendants de l’ordre d’exécution.
- Données déterministes (fixtures comme `DefaultGrid`).
- Pas de temporisations arbitraires.
- Erreurs identifiables (assertion avec message).

---

## 6. Tests réellement implémentés (aujourd’hui)

- `tests/unit/data/test_substances.gd` : création de substance, unicité, valeurs initiales, accès registre, validation de référence.
- `tests/unit/validation/test_reaction_validator.gd` : stub (absence de réactif détectée), tests de coefficients en cours d’ajout.
- `tests/stubs/` : stubs minimaux pour compiler les tests.
- `tests/fixtures/default_grid.gd` : fixture grille de base.

Tests prévus mais non implémentés : les tests de validation complète des réactions (T‑17), tests environnement (T‑18, T‑20), tests réactions, concurrence, énergie, cycle biologique, RNG/reproductibilité.

---

## 7. Résultats de l’exécution

⚠️ **Non vérifié** : l’exécution des tests n’a pas pu être confirmée sur cette machine (Godot non disponible dans le PATH). La commande exacte est documentée ci-dessus et doit être validée sur un poste avec Godot 4.x console.

---

## 8. Limites

- Les tests de validation complète des réactions nécessitent le composant `ReactionValidator` réel (actuellement stub).
- La reproductibilité (T‑15) est conditionnelle à la stratégie RNG.
- Pas de CI configurée (à ajouter si justifié par un workflow GitHub Actions).

---

## 9. État Git

Aucun commit effectué (missions de conception).