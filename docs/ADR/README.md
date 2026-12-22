# ADR — Architecture Decision Records

## Convention documentaire pour les décisions d'architecture du projet AIMERGENT.

Chaque décision d'architecture est enregistrée sous la forme d'un fichier Markdown dans le dossier `docs/adr/`, suivant un numéro d'identifiant séquentiel.

### Structure de chaque ADR

Chaque fichier doit contenir les sections suivantes, dans l'ordre :

1. **Identifiant unique** — Format `NNNN-titre-minuscules.md` (ex: `0001-architecture-m0.md`).
2. **Titre** — Titre court et explicite.
3. **Statut** — Un des suivants : `PROPOSED`, `ACCEPTED`, `REJECTED`, `SUPERSEDED`.
4. **Date** — Date de la décision, format ISO (YYYY-MM-DD).
5. **Milestone concerné** — M0, M1, etc.
6. **Contexte et problème** — Description brève du contexte qui a mené à la décision.
7. **Décision retenue** — La décision prise, ce qui a été accepté ou rejeté.
8. **Alternatives considérées** — Les autres options qui ont été écartées avec leurs avantages/inconvénients.
9. **Conséquences positives et négatives** — Implications de la décision, bénéfices et risques.
10. **Références vers les ADR associés** — Lien vers les ADR dépendants ou remplacés.

### Règles de gestion

1. Un ADR `ACCEPTED` est une référence historique. Il ne doit pas être modifié silencieusement.
2. Une modification substantielle d'un ADR accepté doit créer un **nouvel** ADR qui référence celui qu'il remplace (via la section "Références").
3. Les ADR `PROPOSED` ne sont pas des décisions validées. Ils représentent des options en cours de discussion.
4. Seul l'utilisateur (ou un processus de validation humain) peut valider une décision d'architecture passer de `PROPOSED` à `ACCEPTED`.
5. Ne jamais inventer une validation ou une décision absente des échanges ou documents existants.
6. Les ADR sont conservés de façon permanente dans l'historique Git, même s'ils sont remplacés ou rejetés.
7. Les décisions techniques mineures (paramètres, réglages) peuvent être documentées dans les milestones plutôt que dans des ADR distincts, mais les décisions d'architecture de niveau supérieur doivent toujours faire l'objet d'un ADR.

### Localisation

- `docs/adr/` — Contient tous les ADR du projet.
- `docs/adr/README.md` — Ce fichier, expliquant la convention.
- `docs/adr/decisions/` — Dossier optionnel contenant les ADR individuels (chaque ADR est un fichier à part).
- `docs/adr/0001-architecture-m0.md`, `0002-...`, etc. — Numérotation séquentielle.

### Archivage des anciens ADR

- Les ADR déjà créés dans l'ancien dossier `docs/ADR/` sont conservés en l'état et restent accessibles. Ils ne sont pas supprimés.
- L'ADR-0001 (`docs/ADR/0001-architecture-m0.md`) est le seul ADR archivé à ce jour ; son statut est `ACCEPTED`.
- Tous les futurs ADR seront créés directement dans `docs/adr/`, avec numérotation continue à partir du dernier identifiant utilisé.
- Les chemins de référence actuels : `docs/adr/0001-architecture-m0.md` pour l'ADR-0001.

### Importation dans Git

Tous les ADR doivent être versionnés dans le dépôt Git du projet. Aucun ADR ne doit être ajouté sans commit explicite. Les modifications de statut (ex: `PROPOSED` → `ACCEPTED`) doivent faire l'objet d'un nouveau commit.

---

*Document généré dans le cadre du projet AIMERGENT — Mission Documentation Setup*