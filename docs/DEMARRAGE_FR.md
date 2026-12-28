# THE EYES — démarrage rapide

**Version du dépôt** · Ouvre le projet `game/project.godot` avec Godot 4.7.2
et lance-le avec **F5**. Dans **Trial Workshop**, la première page contient les
neuf épreuves de l’observatoire. **Next** donne accès aux 16 adaptations solo
de la [salle d’inspection](qa/inspection/README.md) sur les pages deux et trois.
Utilise **E** pour interagir, **Tab** pour la carte locale et **H** pour replier
le guide. Le carnet conserve les anciens résultats. Les sections chronométrées
peuvent être retentées sans perdre les étapes déjà validées.

## Partie privée sur réseau local

Dans **Private Room / LAN Playtest**, choisis l’adresse IPv4 privée de ton
ordinateur et de cinq à sept survivants. Sélectionne **First Observance**,
**Second Observance**, **Third Observance** ou **Seeded Mix**. Clique sur
**Create Room**. Envoie
l’adresse et le code d’invitation en privé. **127.0.0.1** ne fonctionne
que sur le même ordinateur. Les données circulent sans chiffrement.
Utilise uniquement un réseau de confiance et ne redirige aucun port.

Sur la même version du jeu, tes invités choisissent leur rôle, saisissent
l’adresse et le code puis cliquent sur **Join Room** et **Ready Up**.
Tu diriges l’équipe. Un seul invité peut jouer l’Œil. L’IA prend les places
vides. Le temps continue dans les menus. Aucune récompense de campagne n’est attribuée.

Dans **Second Observance**, appuie sur **R** au pupitre pour épingler une
ligne visible. Les autres survivants voient la note. Rapproche ta lampe
de la mèche menacée pour la protéger. À l’horloge, **R** inverse le geste
et **X** bloque une aiguille alignée. L’hôte contrôle la portée et la vue.

Dans **Third Observance**, reste immobile deux secondes en maintenant **E**
pour aligner la lampe ou couper une corde. **R** marque la corde pour tes
alliés ou règle la sourdine d’une cloche. Pour lire un pupitre masqué,
passe derrière. Dans **Seeded Mix**, l’hôte tire une épreuve pour chacun
des trois emplacements. Les invités retrouvent les mêmes salles au retour.

En cas de coupure, rouvre **Private Room** dans le même processus et utilise
**Return to my seat** dans les 60 secondes. L’IA contrôle ton personnage
pendant ton absence. La partie s’arrête si l’hôte quitte la salle.
Le [guide réseau](technical/PRIVATE_ROOM.md) détaille les essais et les limites.

## Beneath the Seals · 0.8.0

Dans **Choose your observance**, sélectionne **Twisted Carnival**,
**Labyrinth of Shadows**, **Dollhouse** ou **Void of Despair**, puis Solo,
Squad ou Eye. Pour commencer, essaie **Twisted Carnival**, **Story**,
**Keeper** et la graine **1**.

Après chacune des deux premières épreuves, **Tab** trace l’itinéraire du
porteur. Marche sur la plaque nord de l’aile indiquée. Suis la rampe vers
le balcon à l’ouest ou la cave à l’est, touche la plaque du palier, puis celle
du sud et reviens au vestibule. Le dénivelé atteint 2,8 m dans les deux sens.
Le liseré des plaques indique la portée d’activation de 1,15 m. La flèche
montre dans quelle direction repartir après le contact. Elle disparaît à
la dernière plaque. L’Œil n’a pas accès à ces flèches.

Tu peux aussi utiliser **E** devant les planches après la plaque nord.
Ce passage évite le détour par le palier. Le fracas signale la brèche à
l’Œil pendant sept secondes. Le bois reste cassé jusqu’à la fin de la partie.

En escouade, **B** délègue à un allié et **F** te rend la main. Après le
troisième sceau, maintiens **E** pendant 1,5 seconde à la porte nord.

En Standard et Ruthless, l’Œil anticipe les courses en ligne droite.
Un changement de direction ou une cloison peut le déjouer. Au Carnaval,
reste près du centre de la scène et accroupis-toi avec **Ctrl** entre les
poses. Les enseignes suspendues te cachent alors des deux postes dans l’axe.
Relève-toi pour les poses **Step** et **Freeze**.

Dans les trois autres royaumes, passe sous les draps de la Maison de poupées,
les casiers du Labyrinthe ou les plaques d’ardoise du Vide. Les abris coupent
la vue depuis une direction. Si l’Œil change de poste, traverse l’allée et
cherche un autre angle. L’allée centrale reste exposée. Dans **Threads**,
tire le traîneau en marchant vers le bord extérieur des ancrages pour éviter
les pièges. Attends que **SECURE** s’allume avant d’appuyer sur **E**.

Dans **Glass Symphony**, cherche le panneau en fer avec deux barres en
croix. Déclenche la vague avec **E** et reste entre les volets. Accroupis-toi
devant **LOW SHIELD**. La vitre et le cadre vide laissent passer la vague et
le regard de l’Œil. Le côté sud reste ouvert, surveille tes arrières.

Au Carnaval en solo avec **Keeper**, graine 1 en Ruthless, brise les planches à
la première traversée. À la seconde, passe par la cave. Si tu as perdu au
moins 30 PV, profite du palier pour attendre **Mend**. Repars dès que l’Œil
te repère.

Les visages dans le plâtre, les mains et les nuées de papillons sont inoffensifs.
En sortant d’une flaque, tu peux laisser quatre empreintes qui sèchent
en six secondes. L’Œil ne les voit pas. **Reduced motion** masque ces
traces, les apparitions et les éclaboussures. Les [captures des quatre
royaumes](qa/beneath/README.md) montrent les salles et les passages.
Dans [la séquence de 20 secondes](qa/beneath/sequence.mp4), observe la
brèche à 12 s puis le cercle d’attaque du Hollow à 16 s. Le [test au
casque](qa/beneath/headphones.wav) commence par un pas à gauche puis à droite.

L’affichage adapte la taille des commandes et des messages de secours aux
petites fenêtres. Tu peux réduire **3D RESOLUTION** pour alléger le rendu sans
réduire le texte. Compare la même entrée dans la Maison de poupées sous
[OpenGL](qa/beneath/squad-gl.png) et [Vulkan](qa/beneath/squad-vk.png).

Sur une carte compatible, la commande `THE_EYES.exe --rendering-method forward_plus`
active le brouillard volumétrique et la diffusion sous la surface de l’Œil.
Un lancement normal utilise OpenGL. Les sauvegardes restent dans le même dossier.

## The Inspection dans la version 0.6.0

Choisis **The Inspection** avant de lancer Solo, Squad ou Eye. Pour découvrir le
contrat, essaie **Story / Keeper / graine 2**. Les graines 1 à 16 commencent
par les épreuves des pages 2 et 3 de l’atelier, dans l’ordre. Le jeu en tire
deux autres sans répétition. Tu as huit secondes de répit. Utilise les cloisons
latérales pour couper la ligne de vue de l’Œil et **Tab** pour situer les pièges.
Approche-toi à moins de 1,9 m d’une station visible pour agir avec **E**.

En escouade, **B** délègue le mécanisme à un allié, **F** te rend la main et
**V** demande aux alliés de garder leur position. Les étapes validées restent
acquises. Après trois sceaux, maintiens **E** pendant 1,5 s à la porte nord.
Les [captures et le bilan des tests](qa/inspection-contract/README.md)
concernent la version candidate. Les instructions ci-dessous concernent la 0.5.0.

## Version Windows publiée

Le prototype **0.5.0, The Trial Workshop**, ajoute un atelier pour apprendre
chacune des **neuf épreuves** à ton rythme, sans Œil ni compte à rebours. Les
trois modes de partie restent disponibles : survivant Solo, **toi avec quatre
alliés IA**, ou l'Œil contre quatre survivants IA. Une partie ordinaire conserve
trois épreuves actives ; l'atelier se concentre sur celle que tu choisis.
Le jeu et sa bible sont en anglais, conformément au concept fourni.

## Lancer le jeu

**Windows :** télécharge le [ZIP Windows x64 0.5.0](https://github.com/darknigthmare/THE_EYES/releases/download/v0.5.0/THE_EYES_v0.5.0_Windows_x64.zip)
depuis la [release 0.5.0](https://github.com/darknigthmare/THE_EYES/releases/tag/v0.5.0).
Décompresse entièrement `THE_EYES_v0.5.0_Windows_x64.zip`, puis ouvre
**THE_EYES.exe**. Godot n'est pas nécessaire pour ce paquet. C'est un exécutable
de développement non signé, avec les données du jeu intégrées.

La publication exige le démarrage du même paquet sur Windows, sans affichage,
pour **21 sélections : les douze combinaisons mode × contrat et les neuf
entraînements**. `WINDOWS_SMOKE.json` donne les résultats réellement obtenus.
Une partie graphique sur un PC Windows reste une validation distincte.
Consulte le [rapport 0.5](qa/V0_5_VERIFICATION.md) pour les contrôles terminés
et ceux qui restent à faire.

**Sources :** dans Godot **4.7.2**, importe `game/project.godot`, attends la fin
de l'import et appuie sur **F5**. Aucun compte, serveur, plugin ni clé API.

## Choisir sa partie

Commence par **The Trial Workshop** pour apprendre une épreuve tranquillement.
Pour ta première partie contre l'Œil, choisis **Story / Keeper / First Observance**.

| Bouton | Partie |
| --- | --- |
| **Play Solo as a Survivor** | Un survivant contre l'Œil IA ; récupération Solo avec Second Sight |
| **Lead a Local Squad · You + 4 AI** | Ton survivant et quatre alliés IA contre l'Œil IA |
| **Take the Eye's Seat** | L'Œil contre quatre survivants IA |
| **Enter the Trial Workshop** | Ton survivant apprend une seule épreuve, sans Œil ni délai |

Il n'y a ni salon réseau ni second joueur humain local. Dans les trois modes
de partie, une seule évasion valide fait gagner toute l'équipe, même si ton
propre survivant a déjà été éliminé. L'atelier se termine dès que tu réussis
l'épreuve choisie.

## Apprendre dans l'atelier

Choisis l'une des **neuf cartes d'épreuve**, ta classe et une graine (`Seed`).
Lis l'objectif, les étapes, les points de progression conservés et les
commandes, puis clique sur **Start This Trial**. Aucun entraînement n'est
bloqué derrière une victoire ou un déverrouillage.

Tu pars du point de départ habituel et rejoins réellement les objets. Une seule
épreuve est active. Les transports, énigmes, délais d'action et maintiens
utilisent leurs règles normales. Ta classe garde ses capacités. L'Œil n'attaque
pas, son regard ne blesse pas, aucun délai de partie ne te presse et tu n'as
pas à rejoindre la sortie après le sceau. Le guide à l'écran explique l'action
à réaliser ; les indices générés restent à lire sur place.

Pendant l'entraînement, **H** replie le guide à droite pour dégager la vue sur
l'épreuve. Le titre, la progression, l'objectif, l'objet porté et les commandes
restent visibles. Le petit rappel **H Show Workshop Guide** permet de réafficher
les conseils. Le jeu continue pendant cette commande d'affichage ; utilise F1
ou Échap pour faire une pause.

Chaque nouvelle tentative réouvre le guide. La carte, le panneau Echoes, la
pause et le manuel le masquent temporairement avec son rappel, puis retrouvent
ton choix au retour. H ne fait rien sur ces écrans, dans les menus/résultats ou
pendant une partie ordinaire. Ce choix n'est pas enregistré entre les tentatives.

Après la réussite, **Retry Same Seed** recommence la même configuration,
**Try Another Seed** change la graine, et **Next Trial** passe à l'épreuve
suivante. **Choose a Trial** revient au choix des neuf cartes. Les objets,
paliers, maintiens partiels et chronomètre repartent à zéro à chaque relance.
Échap permet aussi de recommencer ou de choisir une autre épreuve avant la fin.
Une nouvelle tentative est comptée ; l'abandon ne devient pas une réussite.

Le carnet local compte tes tentatives et réussites, puis conserve ton meilleur
temps **séparément pour Veil, Tinker, Runner et Keeper**. Les classes gardent
leurs différences de vitesse et de mécanique ; leurs temps ne sont donc pas
mélangés. Une réussite d'atelier est un entraînement terminé, sans victoire
contre l'Œil ni récompense de puissance.

**F1** ouvre le manuel pendant le jeu ou depuis la pause. La simulation s'arrête
pendant la lecture. Fermer le manuel ramène à la pause ; choisis **Resume**
pour reprendre. Changer d'application met aussi le jeu en pause. Revenir dans
la fenêtre ne relance pas automatiquement la partie.

## Contrats des parties

| Contrat | Épreuves |
| --- | --- |
| **First Observance** | Silent Countdown, Trial of the Echoes, Clockwork Relay |
| **Second Observance** | The Memory Vault, The Ritual Circle, The Clock Room |
| **Third Observance** | Light in the Darkness, Strings of Despair, Chimes of Doom |
| **Seeded Mix** | Une épreuve parmi trois dans chaque zone : 27 combinaisons possibles |

Les trois modes de partie acceptent tous les contrats. L'atelier choisit une
épreuve directement et n'ajoute pas de cinquième contrat. Le nombre `Seed` fixe
la sélection et les énigmes dans une même version ; il ne reproduit pas exactement les temps
de déplacement ou les décisions de l'IA. Standard et Ruthless augmentent la
pression. Les huit premières secondes protègent les survivants. Le passage à
neuf épreuves change la sélection Mix : une graine 0.3 peut donner un autre
ensemble en 0.4. First et Second gardent leurs énigmes déterministes.

## Diriger l'escouade

Le groupe contient ton personnage et un bot de chaque classe. Les noms restent
distincts ; le bot de ta classe utilise une identité alternative de la bible.
Le tableau à droite affiche l'état, les PV, la tâche, le temps avant élimination
et la progression du secours. Tab le remplace par la carte.

| Touche | Ordre | Effet |
| --- | --- | --- |
| **B** | Work | Les alliés avancent sur les épreuves actives |
| **F** | Follow | Ils viennent vers toi ; si tu es inactif, ils peuvent reprendre le travail |
| **V** | Hold | En passant à cet ordre, chaque bot mémorise sa propre position |

Le danger immédiat, un secours possible et l'évacuation par une sortie ouverte
peuvent passer avant l'ordre normal. Un bot qui voit une ombre proche peut se
dégager en courant sur un trajet praticable, puis reprendre sa tâche. Cette
esquive interrompt un secours et remet sa progression à zéro. Hold ne bloque
pas l'évacuation quand la porte s'ouvre.

### Secourir un allié

Chaque membre dispose d'**une seule réanimation**. Sa première chute mortelle
l'immobilise au sol avec **35 secondes avant élimination**. Approche à moins de
**1,8 m**, garde une ligne de vue dégagée, reste immobile et **maintiens E six
secondes sans interruption avant la fin du délai**. Les bots respectent les
mêmes conditions physiques. Un seul secouriste peut aider une personne à la fois.

Bouger, sauter, relâcher E, sortir de portée, perdre la visibilité ou recevoir
un coup annule la tentative et remet sa progression à zéro. La pause fige le
délai mais annule le secours partiel ; il faut recommencer le maintien après
reprise. Le secours rend
**35 PV et cinq secondes de protection**. La chute mortelle suivante élimine le
membre. Le délai de 35 secondes expiré l'élimine aussi. Si personne ne reste
debout pour aider, l'escouade perd immédiatement.

Les objets indispensables sont libérés sans être détruits quand leur porteur
tombe. Après ton élimination, **1–4 / molette** permet de regarder les survivants
restants depuis leur position réelle. Leur sortie peut encore faire gagner
l'équipe.

### Keeper et les autres classes

**Keeper / Mend** rend jusqu'à **30 PV**, avec **35 secondes de recharge**, au
membre actif admissible le plus blessé, **toi compris**. Un allié doit être à
moins de 4 m avec une vue dégagée. À PV égaux, le soin privilégie Keeper, puis
un ordre stable entre alliés. Mend ne relève pas un membre au sol et ne rend
pas une réanimation déjà utilisée. En Solo, il te soigne toi-même.

**Veil** réduit le bruit et temporairement l'exposition au regard. **Runner** a
plus d'endurance et une accélération temporaire. **Tinker** contribue plus vite
au Relay et peut obtenir pendant huit secondes un conseil pour le prochain
levier de l'horloge ; il faut toujours se déplacer et agir. Le travail cumulé
de l'escouade sur le Relay est limité à **1,8 fois sa vitesse de base**, avec une
seule mise à jour par pas physique. Les règles Solo restent inchangées.

## Commandes

| Commande | Action |
| --- | --- |
| ZQSD/WASD ou flèches ; souris | Se déplacer ; regarder |
| Maj ; Ctrl/C ; Espace | Sprinter ; s'accroupir ; sauter |
| E / maintenir E | Interagir, charger, secourir ou sortir selon le contexte |
| **A sur AZERTY / Q sur QWERTY** | Pouvoir de classe |
| G | Déposer un fragment ou rendre une relique, braise ou cellule à son support |
| B / F / V en Squad | Work / Follow / Hold |
| 1–4 ; R dans Echoes | Saisir les symboles ; rejouer la séquence |
| E / R près d'un levier ; X au centre | Avancer / reculer l'horloge ; la réinitialiser |
| E / R près d’une cloche | Frapper / déplacer ou enlever la sourdine commune |
| 1–4 / molette après élimination en Squad | Observer un allié |
| Tab ; Échap | Carte ; pause et réglages |
| F1 | Ouvrir le manuel ; le fermer ramène à la pause pendant une session |
| H pendant un entraînement | Replier ou réafficher le guide ; le jeu continue |

Le jeu affiche les positions physiques d'un clavier QWERTY : son « Q »
correspond à **A sur AZERTY**. Les positions 1–4 de la rangée supérieure
fonctionnent sans Maj, pour les symboles, les points d'observation et le
spectateur.

## Réussir First Observance

1. Rapporte **trois fragments lumineux**, un par un, à **Silent Countdown** au
   nord-ouest. E les prend et les dépose. Courir avec un fragment fait du bruit.
2. À **Trial of the Echoes**, au nord-est, observe les quatre symboles puis
   reproduis-les avec 1–4. R rejoue la séquence ; E/Échap permet de partir.
   L'Œil continue d'agir pendant l'énigme.
3. À **Clockwork Relay**, au sud, maintiens E. Les paliers d'un tiers et de deux
   tiers restent acquis si tu dois te cacher.
4. Les trois sceaux ouvrent **The Unseen Door**, au nord. Rejoins-la et maintiens
   E pendant **1,5 seconde** avant la fin du nouveau compte à rebours d'évasion.

## Réussir Second Observance

1. **The Memory Vault, nord-ouest :** E au bureau affiche quatre reliques pendant
   huit secondes, avec relecture possible. Cherche-les parmi les six supports
   du sud et transporte chaque objet vers son berceau numéroté exact. Une erreur
   conserve l'objet en main ; G le remet sur son support. Les succès sont acquis.
2. **The Ritual Circle, nord-est :** prends la braise commune et allume les cinq
   réceptacles dans l'ordre. Les paires validées restent acquises. Une erreur
   sur un réceptacle éteint annule seulement la partie non validée et rend la
   braise. Ensuite, reste huit secondes dans le cercle : **continue à bouger
   à l'intérieur de son rayon de 2,8 m** pour éviter le danger. Sortir remet
   uniquement ce maintien à zéro. Le secours, lui, exige de rester immobile.
3. **The Clock Room, sud :** lis la cible des trois aiguilles, de 0 à 5. A déplace
   A+B, B déplace B+C, C déplace C+A. Près d'un levier, E avance et R recule.
   Chaque départ généré exige quatre actions optimales. Une fois aligné,
   confirme avec E au centre ; X y permet de repartir de l'état initial.
4. Sors par la même porte nord après les trois sceaux. L'ordre des épreuves est
   libre. Seeded Mix reprend les règles de ses trois épreuves sélectionnées.

## Réussir Third Observance

1. **Light in the Darkness, parcours ouest :** chaque cellule porte le numéro
   de sa lampe. Prends-la avec E et rejoins le refuge correspondant. Maintiens
   E **deux secondes**, immobile, à moins de **1,8 m**, avec une vue dégagée.
   Chaque lampe allumée reste acquise. La charge commence à 100 et baisse de
   **4 points par seconde uniquement quand tu portes une cellule hors refuge**.
   Le refuge initial et les lampes déjà allumées rendent **12 points par seconde**
   dans leur rayon de **3 m**, avec visibilité. Une charge vide bloque
   l’alignement ; tu peux toujours marcher et revenir recharger. G rend la cellule.
2. **Strings of Despair, nord-est :** lis les deux indices du pupitre. Le premier
   désigne la paire de gauche ou de droite ; le second une forme courbe
   (**cercle ou croissant**) ou anguleuse (**triangle ou losange**). Une seule
   corde satisfait les deux indices. Maintiens E **deux secondes** près d’elle,
   sans bouger. Chacun des **trois paliers** reste acquis. Une erreur déclenche
   un arrêt de sécurité de **trois secondes**, puis laisse réessayer.
3. **Chimes of Doom, sud :** lis la partition de quatre notes, puis marche
   jusqu’aux cloches numérotées. **E frappe** ; **R place ou retire l’unique
   sourdine** sur la cloche proche. Deux phrases terminent l’épreuve. Une erreur
   remet seulement la phrase actuelle à zéro ; la première phrase validée reste
   acquise. La sourdine réduit le bruit d’une note juste ; une erreur reste bruyante.
4. Les trois sceaux ouvrent la même porte nord. Bouger, sauter, subir un coup,
   perdre la portée ou la vue, relâcher E ou mettre en pause annule un
   alignement ou une coupe partielle. Les paliers déjà validés restent acquis.

Les murs et le monument central coupent réellement le regard. Quitte les
avertissements dorés avant les piques ; les ombres annoncent leur arrivée.
Le microphone n'est jamais utilisé : le bruit vient des déplacements, des actions et des cloches du jeu.

**En Solo uniquement**, la première chute mortelle propose **Second Sight** :
trois appuis sur E quand l'anneau est vert, dans un délai de 25 secondes. Un
mauvais appui retire deux secondes. Réussir rend 50 PV et cinq secondes de
protection ; la chute mortelle suivante est définitive. Squad utilise le
secours entre alliés à la place.

## Jouer l'Œil

Vise à la souris. **1–4** ou la molette changent de point d’observation.
Arme un piège visible au **clic gauche** et marque un survivant au **clic droit**.
**R** change de créature sans dépenser d’énergie. **A** sur AZERTY ou **Q** sur
QWERTY l’invoque sur du sol libre et visible à au moins trois mètres des
survivants. Une invocation coûte 45 points et prend deux secondes. L’Œil
peut maintenir deux créatures à la fois. Ses quatre adversaires IA utilisent
les éléments du décor pour résoudre les épreuves et tenter la sortie.

### Survivre aux cinq créatures

Le bandeau indique le nom de la menace, sa direction et le délai avant
l’impact. Le cercle extérieur marque la limite de portée. Les indications
restent visibles lorsque tu coupes le son.

| Créature | Parade |
| --- | --- |
| Hollow | Sors du cercle ou passe derrière un mur avant la frappe. |
| Listener | Accroupis-toi pour couper le bruit des pas, même à la dernière seconde. |
| Reflection | Garde le masque au centre du regard jusqu’à sa disparition. |
| Seamstress | Accroupis-toi sous le fil ou coupe-le avec **E** à une extrémité. |
| Usher | Immobilise-toi ou accroupis-toi dans sa zone. |

## Réglages, traces et contenu livré

**Échap** met la partie en pause. Ouvre **Settings** dans le menu principal
pour régler le jeu avant de commencer.

- **Sound** propose les enceintes, le casque binaural et le mode nuit avec
  compression. Ajuste séparément les effets et l’ambiance. Pour le casque,
  commence avec la stéréo normale du système, sans second effet spatial.
  Les pas des alliés proches indiquent leur direction. La surface du sol
  change le son des pas dans chaque royaume. [Écoute les trois extraits
  stéréo](qa/beneath/README.md#listen-to-the-same-ten-cues) au même volume
  pour comparer les réglages.
- **Picture** propose Low (67 %), Balanced (83 %), High (100 %, par défaut)
  et Ultra (100 %, anticrénelage 4×). Le curseur **3D Resolution** ajuste la
  scène de 60 à 100 % et conserve la netteté des textes. Les lumières
  réactives, le plafond d’images par seconde et le compteur de rendu se
  règlent séparément.
- **Controls** règle les mouvements réduits, la vignette, l’inversion
  verticale, la sensibilité et le champ de vue du survivant et du spectateur.
  L’Œil conserve un angle fixe de 85°.

Pour mesurer le débit de ta machine, lance `BENCHMARK_1080P.cmd` dans le
dossier extrait. Le script démarre deux scènes de référence trois fois chacune
en High. Le rapport `%APPDATA%\THE_EYES\profile.json` indique le périphérique,
les temps moyen et au 95ᵉ percentile et les appels de dessin. Ce test n’écrit
ni partie ni record et ne change pas tes réglages.

Pour comparer les quatre royaumes, lance **COMPARE_REALMS_1080P.cmd**.
Garde la fenêtre au premier plan sans la redimensionner. Le test mesure
180 images par passage après 60 images de chauffe. Il fait trois passages
par royaume en Low, puis trois en High. Les commandes de jeu sont bloquées
pendant la mesure. Fermer la fenêtre annule le test.

Tu trouveras les 24 mesures dans `%APPDATA%\THE_EYES\comparison.json` et
le tableau dans `comparison.txt`. Chaque colonne affiche la médiane des
trois passages. Pour une même salle, compare surtout **P95 ms**. Dans un
passage à 16,7 ms au 95ᵉ percentile, 95 % des images ont pris au plus
16,7 ms. Un chiffre plus faible indique un meilleur résultat.

F1 permet de lire le manuel sans laisser tourner la simulation.
La perte de focus met le jeu en pause ; la reprise reste volontaire. Les
maintiens partiels sont annulés, tandis que les paliers validés restent acquis.
Le changement des touches, les manettes et l'entraînement de l'Œil restent à
ajouter.

Depuis la v0.5, les fichiers personnels utilisent le dossier stable **THE_EYES**.
Sous Windows, saisis `%APPDATA%\THE_EYES` dans l'Explorateur pour l'ouvrir.
Un changement de sous-titre de version ne change plus ce dossier. Les anciens
dossiers portant le titre du jeu restent intacts et ne sont pas importés
automatiquement.

`settings.cfg` conserve les réglages. `last_observance.json`, en **schéma 3**,
conserve mode de session, contrat, épreuves, graine, résultat, événements et
bilan d'escouade. C'est un compte rendu après partie, sans reprise d'une partie
interrompue ni relecture complète de sa simulation.

`practice_records.json`, en **schéma 1**, conserve séparément le carnet de
l'atelier : neuf épreuves avec quatre fiches de classe chacune, nombres de
tentatives et de réussites, temps et graines associés. Il ne crée pas une
liste d'historique sans limite et ne permet pas de reprendre un entraînement
interrompu. Une seule copie `practice_records.json.bak` conserve le carnet
précédent avant son remplacement. Si le fichier principal manque, le jeu peut
charger cette copie valide. Un principal illisible ou provenant d'un schéma
inconnu reste conservé, sans chargement de secours ni écrasement automatique.
Une copie de secours invalide bloque aussi l'enregistrement.
Tu peux continuer à t'entraîner. Un échec d'enregistrement est signalé même si
le carnet précédent a pu être restauré.

Le [rapport 0.5](qa/V0_5_VERIFICATION.md) distingue les tests de règles, les
parcours physiques des neuf entraînements, le carnet et la pause, les parties
contre l'Œil actif et les démarrages Windows. Il donne les résultats réellement
mesurés pour cette version. Les anciennes mesures restent dans les rapports
de leurs versions respectives. Les contrôles de démarrage ne remplacent pas
une partie graphique complète sous Windows.

Le prototype conserve une arène, trois modes de partie et un atelier local,
neuf épreuves, quatre
classes et les huit noms de personnages de la bible pour distinguer l'équipe.
La [bible](bible/README.md) détaille les **25 épreuves**, quatre univers et la
production visée. `unreal/` prépare le portage **UE5 en Blueprints uniquement**
avec projet, paramètres, **dix tables CSV** et recettes ; il ne fournit pas
encore de carte jouable ni de Blueprints compilés. Le réseau, les 16 autres
épreuves et les variantes complètes restent des étapes suivantes.

Voir les [notes 0.5.0](releases/V0_5_0.md) pour les changements et le
[rapport de vérification](qa/V0_5_VERIFICATION.md) pour leur validation exacte.
