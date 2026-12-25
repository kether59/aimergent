# AGENTS.md — Life Evolution Simulator

## 1. Vision et objectifs du projet

Le projet consiste à développer un simulateur de vie et d'évolution, dans lequel les organismes et les écosystèmes émergent des règles de simulation plutôt que d'être prédéfinis.

La priorité est de simuler progressivement :

1. L'origine de la vie : organismes primitifs, métabolisme, consommation de ressources et reproduction.
2. L'évolution biologique : mutations, hérédité, sélection naturelle et adaptation.
3. Les écosystèmes : producteurs, consommateurs, prédation, compétition, symbiose et extinctions.

Les fonctionnalités suivantes sont des extensions futures, et ne doivent pas compliquer prématurément le socle initial :
- Évolution morphologique avancée.
- Organismes multicellulaires complexes.
- Simulation planétaire complète.
- Intelligence artificielle générative intégrée au monde.

Le résultat recherché est un monde vivant, visuellement immersif, scientifiquement cohérent à l'échelle de simulation choisie et intéressant à observer.

## 2. Philosophie de développement

- Privilégier une architecture simple, modulaire et évolutive.
- Développer une fonctionnalité à la fois.
- Ne pas anticiper les besoins de versions futures sans justification concrète.
- Éviter les abstractions inutiles et les systèmes génériques prématurés.
- Favoriser le code lisible, documenté et testable.
- Ne jamais ajouter une dépendance sans expliquer son utilité.
- Ne pas réécrire un système fonctionnel sans raison démontrée.
- Préserver les fonctionnalités déjà validées.

La simulation biologique est prioritaire sur les effets visuels.

Un organisme doit être biologiquement fonctionnel avant de devenir visuellement complexe.

## 3. Technologies et environnement

Technologies principales :
- Moteur : Godot 4.x.
- Langage principal : GDScript 4.x typé.
- Physique : Jolt Physics lorsque nécessaire.
- Versionnement : Git / GitHub.
- IDE et assistance au développement : OpenCode.
- IA locale éventuelle : Ollama.

Règles :
- Utiliser le typage statique de GDScript autant que possible.
- Éviter les Dictionary non typés pour les données métier.
- Privilégier les classes et ressources Godot typées.
- Ne pas introduire C#, C++ ou GDExtension sans justification issue de mesures de performance.
- Ne pas utiliser un système ECS externe sans besoin démontré.
- Conserver une compatibilité avec la version de Godot utilisée par le projet.

## 4. Dépôt et gestion du projet

Dépôt GitHub principal :
- URL : https://github.com/kether59/aimergent
- Propriétaire : kether59
- Nom du projet : aimergent

Règles :
- Ce dépôt est la source de référence du projet.
- Tout le code source, la documentation technique et les décisions d'architecture doivent être versionnés dans ce dépôt.
- Utiliser Git pour suivre chaque évolution importante.
- Ne jamais supposer que le dépôt contient déjà du code ou une architecture validée.
- Avant toute modification, examiner l'état réel du dépôt et son historique.
- Ne jamais écraser des modifications existantes.
- Les décisions validées doivent être documentées.
- Les milestones doivent être identifiables dans l'historique Git.

## 5. Architecture de simulation

Séparer clairement les responsabilités :

- Environnement : température, lumière, nutriments, oxygène et autres paramètres physiques ou chimiques.
- Biologie : métabolisme, énergie, besoins et mortalité.
- Génétique : patrimoine génétique, mutations et hérédité.
- Évolution : sélection naturelle et adaptation des populations.
- Écologie : interactions entre organismes et populations.
- Physique : déplacements et interactions physiques lorsque nécessaires.
- Présentation : rendu 2D/3D, interface et outils d'observation.

Ces systèmes doivent communiquer par des données et interfaces clairement définies.

Ne pas coupler directement la logique biologique aux Nodes visuels.

Les organismes simulés ne doivent pas obligatoirement correspondre à un Node Godot individuel. La représentation visuelle doit pouvoir être dissociée de leur existence dans la simulation.

## 6. Règles scientifiques et biologiques

La simulation doit respecter autant que possible des principes biologiques cohérents.

- Toute dépense énergétique doit avoir une cause identifiable.
- Toute acquisition d'énergie ou de matière doit provenir d'une ressource disponible.
- La matière et l'énergie doivent être distinguées.
- Un organisme ne peut pas se déplacer, se reproduire ou survivre sans ressources suffisantes.
- La mortalité doit découler des conditions de simulation.
- Les mutations doivent être aléatoires, contrôlées et transmissibles.
- La sélection naturelle doit émerger des différences de survie et de reproduction.
- Ne pas favoriser artificiellement les organismes ayant les meilleurs scores.
- Les paramètres biologiques doivent être configurables et documentés.

Les unités peuvent être abstraites au début, mais elles doivent rester cohérentes entre les différents systèmes.

Ne pas présenter une simplification de simulation comme une vérité biologique universelle.

## 7. Déterminisme et reproductibilité

La reproductibilité est une exigence fondamentale.

- Utiliser une seed explicite pour les générateurs aléatoires.
- Éviter les dépendances aux FPS pour les calculs biologiques.
- Séparer la fréquence de simulation de la fréquence de rendu.
- Prévoir un pas de simulation fixe, initialement de 30 Hz.
- Contrôler l'ordre des opérations qui influencent les résultats.
- Permettre de reproduire un scénario à partir de sa configuration et de sa seed.

Toute évolution de ces règles doit être justifiée et testée.

## 8. Performances

Le projet doit pouvoir évoluer vers des populations importantes.

- Éviter un Node Godot par organisme simulé.
- Limiter les allocations mémoire inutiles.
- Éviter les calculs redondants.
- Utiliser des structures de données adaptées aux populations.
- Séparer simulation, rendu et interface.
- Ne pas ajouter de multithreading prématurément.
- Mesurer les performances avant toute optimisation complexe.

Toute optimisation doit préserver les résultats fonctionnels et la reproductibilité autant que possible.

## 9. Intelligence artificielle

L'intégration d'Ollama et de modèles locaux est une fonctionnalité future.

L'IA ne doit pas être responsable des calculs biologiques ou physiques fondamentaux.

Elle pourra éventuellement intervenir pour :
- Générer des observations et commentaires scientifiques.
- Expliquer les événements importants.
- Résumer l'évolution des espèces.
- Proposer des interprétations des phénomènes observés.

Les appels aux modèles doivent être ponctuels, asynchrones et indépendants de la boucle principale de simulation.

Ne jamais dépendre d'un LLM pour garantir la cohérence du monde simulé.

## 10. Qualité du code et tests

Chaque fonctionnalité importante doit disposer de tests adaptés.

Vérifier notamment :
- La cohérence des calculs énergétiques.
- Les conditions de survie et de mortalité.
- La reproductibilité avec une seed identique.
- Le comportement des organismes dans différents environnements.
- Les cas limites et les valeurs invalides.

Avant de considérer une tâche comme terminée :
1. Exécuter les tests concernés.
2. Vérifier les erreurs et avertissements importants.
3. Vérifier que le projet démarre dans Godot.
4. Contrôler les modifications Git.
5. Présenter un résumé des modifications et des résultats des vérifications.

Ne jamais prétendre qu'un test a réussi s'il n'a pas été exécuté.

## 11. Méthode de travail avec OpenCode

Respecter strictement le périmètre de chaque mission.

Avant toute modification importante :
- Analyser l'existant.
- Identifier les fichiers et systèmes concernés.
- Présenter les choix techniques.
- Signaler les risques et les incohérences.
- Attendre une validation lorsque le prompt le demande.

Ne pas modifier silencieusement l'architecture validée.

Ne pas ajouter de fonctionnalités non demandées.

Ne pas supprimer ou remplacer du code existant sans expliquer pourquoi.

Pour chaque milestone :
- Définir un périmètre limité.
- Définir des critères d'acceptation vérifiables.
- Implémenter uniquement ce périmètre.
- Exécuter les tests.
- Fournir un bilan technique.
- Attendre la validation avant de passer au milestone suivant.

## 12. Gestion Git

- Utiliser des commits réguliers et explicites.
- Ne jamais écraser ou supprimer des modifications utilisateur non validées.
- Ne jamais effectuer de reset destructif ou de force push sans autorisation explicite.
- Ne pas inclure de fichiers temporaires, caches ou données de simulation générées dans les commits.
- Conserver un historique clair des milestones validés.

## 13. Règle fondamentale

La priorité absolue est de construire un moteur de simulation vivant, cohérent, reproductible et extensible.

Ne pas sacrifier la qualité de la simulation pour obtenir rapidement un résultat visuellement impressionnant.

Chaque fonctionnalité doit contribuer directement à cet objectif.

## annexe : Godot Development

- Godot version: 4.8.x
- Language: GDScript 4.x
- Editor executable: configurable
- Console executable: configurable

Before declaring a task complete:

1. Run Godot headless validation.
2. Run the relevant automated tests.
3. Check the process exit code.
4. Report errors and warnings.
5. Never claim that the game was visually tested
   unless it was actually launched and inspected.

Do not launch multiple instances of the same
project without checking for an existing process.
