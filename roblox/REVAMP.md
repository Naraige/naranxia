# Naranxia Roblox : revamp « Héros du bastion »

Statut : validé par le Roi le 5 décembre 2026, lot 1 en cours.

## 1. Le jeu en une phrase

Chaque joueur incarne une unité du royaume (chevalier, archer, mage...), tout le serveur défend le même château contre les vagues, et quand le château tombe tout le monde revient au lobby avec sa progression sauvegardée.

## 2. Ce qui part, ce qui reste

| Part (RTS) | Reste | Devient automatique |
|---|---|---|
| Sélection et ordres aux unités | Carte, château, saisons, nuit, météo | Paysans, récolte, économie |
| Menu Bâtir, barre Former, onglet Command | Vagues, boss, camps rebelles, pièges | Construction et réparation du village |
| Marché, académie, guilde, recherche (côté joueur) | Modèles, animations, sons, style Minecraft | Soldats PNJ qui tiennent les murs |
| Choix du site, vue de dessus | Vue à la troisième personne (celle du Roi) | Le Roi (PNJ, sauf rôle spécial) |
| Modes Solo / Co-op du menu | Rôle Dragon (devient une classe à débloquer) | |

- Le royaume grandit seul entre les vagues (maisons, murs, tours) selon un plan fixe par vague : le décor change, personne ne le gère.
- La simulation serveur actuelle est gardée et pilotée par une IA simple à la place du joueur.

## 3. Boucle d'une partie

1. Le joueur arrive au **lobby** avec son personnage.
2. Il clique **Play** (ou entre dans le portail) : téléportation sur la carte, devant le château.
3. La partie démarre 20 s après le premier entré. Tout le serveur peut rejoindre, même en cours de partie.
4. Vagues de plus en plus dures, ajustées au nombre de joueurs présents.
5. Un joueur mort réapparaît au château après un délai qui grandit avec la vague.
6. **Le château tombe** : écran de résultats 10 s (vagues, tués, XP, pass), puis tout le monde est renvoyé au lobby et la carte est régénérée.

## 4. Le lobby

- Une salle du trône ou une cour fermée, dans le même serveur, au-dessus de la carte.
- Quatre postes : **Armurerie** (choix de l'unité), **Roue de compétences**, **Garde-robe** (custom), **Pass**.
- Un portail central avec le compte à rebours et le nombre de joueurs déjà en partie.
- Un tableau des records du serveur et le mannequin de son unité au niveau actuel.

## 5. Les unités jouables

Dix classes, chacune avec trois spécialisations (voir la roue). Les six premières réutilisent des modèles du jeu.

| Classe | Rôle | Arme de base | Déblocage |
|---|---|---|---|
| Chevalier | Mêlée, tient la ligne | Épée et bouclier | Départ |
| Archer | Distance | Arc | Départ |
| Lancier | Mêlée longue, anti-brutes | Lance | Départ |
| Porte-bannière | Soutien, auras | Bannière et masse | Niveau de compte 5 |
| Ingénieur | Pièges, tourelle, réparation | Marteau | Niveau de compte 10 |
| Capitaine | Chef d'escouade de PNJ | Sabre | Niveau de compte 15 |
| Mage | Dégâts de zone | Bâton | Niveau de compte 20 |
| Prêtre | Soins, résurrection | Livre | Niveau de compte 25 |
| Roi | Chef, compétences royales, garde | Épée royale | Gamepass |
| Dragon | Vol, souffle | Dragon | Gamepass |

Classes suivantes (lots ultérieurs) : Arbalétrier, Berserker, Éclaireur, Cavalier, Bombardier, Chasseur de morts, Dragonnier (le rôle Dragon actuel), Garde royal.

## 6. Roue de compétences

- Un cercle : le centre est le cœur de la classe, trois secteurs sont les trois spécialisations, quatre anneaux sont les paliers.
- L'anneau extérieur porte la maîtrise d'arme et la compétence ultime de chaque spécialisation.
- 1 point par niveau d'unité (30 niveaux), environ 45 nœuds par classe : on ne peut pas tout prendre.
- Réinitialisation gratuite au lobby.

Exemple, Chevalier :

| Spécialisation | Arme | Idée |
|---|---|---|
| Gardien | Épée et pavois | Parade, provocation, mur de boucliers |
| Paladin | Masse | Coups sacrés, petit soin de zone |
| Berserker | Hache à deux mains | Rage, dégâts qui montent quand la vie baisse |

## 7. Évolution de l'unité

- Chaque classe a son propre niveau (1 à 30), gagné en tuant, en soignant, en défendant le château.
- Évolution visuelle aux niveaux 10 et 20 : recrue, vétéran, champion (armure, plumet, arme plus travaillée), dans le style Blockbench du jeu.
- Un niveau de compte additionne les niveaux de toutes les classes et débloque les classes gratuites.

## 8. Custom

- Couleurs du royaume, motif de bannière (les 16 motifs du jeu), casque, cape, apparence d'arme, effet de pas, emote de victoire.
- Uniquement visuel : aucun bonus de combat.

## 9. Pass (déblocages)

- Une saison de 30 paliers, XP de pass gagnée en jouant.
- Piste gratuite : pièces, quelques apparences, une classe.
- Piste premium : deux classes (Mage, Prêtre), apparences, bannières, emotes.
- Pas de tirage au sort : chaque palier montre ce qu'il donne.

## 10. Sauvegarde

- Un profil par joueur (DataStore) : niveaux et XP par classe, nœuds de la roue, classes débloquées, custom équipé, pass (saison, XP, paliers pris), records.
- Sauvegarde à la fin de chaque partie, toutes les 60 s et au départ du joueur.
- À activer par le Roi dans Studio pour tester : « Enable Studio Access to API Services » (aujourd'hui désactivé, les sauvegardes échouent en test).

## 11. Technique : ce qu'on réutilise

| Existant | Usage dans le revamp |
|---|---|
| `NaranxiaKing` (vue et contrôle du Roi) | Contrôleur générique de toutes les classes |
| `NaranxiaPose`, `NaranxiaUnitMesh`, gabarits d'unités | Corps et animations des joueurs |
| Simulation serveur (vagues, zombies, PNJ, bâtiments) | Gardée, les ordres du joueur remplacés par une IA de royaume |
| `regenWorld`, écran de chargement, menu titre | Retour au lobby et nouvelle carte |
| `NaranxiaUI`, `NaranxiaPrefs`, réglages | Menus du lobby |
| Rôle Dragon | Classe Dragonnier |

Scripts retirés ou réduits : menu Bâtir, barre Former, onglet Command, sélection, ordres, choix du site, panneaux marché / académie / guilde.

## 12. Lots proposés

| Lot | Contenu | Jouable à la fin |
|---|---|---|
| 1 | Lobby, portail, partie pour tout le serveur, retour au lobby quand le château tombe, royaume automatique | Oui, avec le Roi pour tous |
| 2 | Contrôleur générique, 3 classes de départ, mort et réapparition, difficulté selon le nombre de joueurs | Oui |
| 3 | Profil sauvegardé, niveaux par classe, évolutions visuelles | Oui |
| 4 | Roue de compétences, spécialisations et armes des 3 classes | Oui |
| 5 | Classes 4 à 8, custom, garde-robe | Oui |
| 6 | Pass et déblocages | Oui |
| 7 | Retrait du code RTS inutilisé, performances à 20 joueurs et plus | Oui |

## 13. Décisions du Roi (5 décembre 2026)

- Le mode co-op du menu est supprimé : le lobby le remplace, tout le monde prend le même portail et peut rejoindre la partie en cours.
- Le **Roi** et le **Dragon** sont des classes **gamepass** (une par gamepass). Les ID des gamepass sont dans `NaranxiaClasses` (`GAMEPASS`), à remplir par le Roi après création sur Roblox ; à 0 la classe reste verrouillée, sauf dans Studio où elle est ouverte pour les tests.
- **200 joueurs** par serveur. Le réglage « Maximum Players » de la place est à mettre par le Roi. La tenue à 200 joueurs n'est pas prouvée : c'est l'objet du lot 7, à mesurer.
- Le revamp **remplace directement** le RTS sur la branche `roblox-port`.
- Sans réponse du Roi, retenu par défaut : le royaume grandit seul entre les vagues ; sans Roi joueur, le Roi est un PNJ ; pas de tir allié ; Mage et Prêtre passent en déblocage par niveau de compte (20 et 25) tant que le pass saisonnier n'est pas décidé payant ou gratuit.
