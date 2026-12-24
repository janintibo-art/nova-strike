# Nova Strike

Shoot'em up spatial en 3D fait avec **Godot 4.8** et **Blender**.
On pilote un chasseur dans l'espace, on détruit des vagues d'ennemis, on monte
son arme avec les bonus et on déclenche le **super tir** quand la jauge est pleine.
Jouable sur PC (clavier ou manette), sur téléphone Android (tactile) et en VR sur PC.

## Télécharger

Chaque envoi sur `main` lance la compilation sur GitHub. Les fichiers prêts
sont sur la page **Releases → « dernier »** :

- `NovaStrike_Windows.zip` : dézipper, puis lancer `NovaStrike.exe`. C'est la version **PC VR** :
  avec un casque branché (SteamVR, Quest Link ou Air Link en route), le jeu démarre dans le casque
  et se joue avec ses manettes. Sans casque, il passe tout seul sur l'écran ;
  `NovaStrike_ecran.bat` force l'écran même si un casque est branché.
- `NovaStrike.apk` : à installer sur un téléphone Android (autoriser les sources inconnues).
- `NovaStrike_Quest.apk` : version VR autonome pour Meta Quest, à installer avec
  SideQuest ou `adb install` (mode développeur du casque activé).

## Commandes

| Action | Clavier | Manette | Téléphone | VR |
|---|---|---|---|---|
| Déplacer | Flèches ou ZQSD | Stick gauche | Glisser le doigt | Stick |
| Avancer / reculer | T / G (ou Page haut / bas) | Stick droit haut / bas | | Stick droit avant / arrière (ou avancer la main) |
| Tirer | Espace | A / RB / gâchette droite | Automatique | Gâchette |
| Super tir | B ou Maj | B / gâchette gauche | Bouton SUPER | A/X ou poignée |
| Arme spéciale | E ou F | Y | Bouton SPÉCIAL | Y manette gauche |
| Vue intérieure / extérieure | V ou C | Select (Back) | | B manette droite |
| Pause | Échap ou P | Start | | |
| Musique oui/non | M | | | |

## VR

- **Mode Confort** (par défaut) : siège fixe derrière l'aire de jeu, rien ne bouge sans toi,
  vignette qui assombrit le bord de la vue quand le décor défile vite (saut hyperespace, super tir),
  pas de secousses, flashs adoucis.
- **Mode Extrême** : collé derrière le vaisseau, la vue penche avec lui dans les virages
  et tremble avec les explosions. Pour les sensations.
- **Sensations (Extrême)** : une mer de nuages défile 150 m sous le vaisseau (et un fond lumineux à 650 m),
  des rochers frôlent la tête avec un souffle, la vue plonge vers l'abîme pendant le saut,
  le tonneau fait tourner la vue à 360°, et les manettes vibrent.
- **Trou de ver** : entre deux galaxies (sur écran et en Extrême), un tunnel de verre façon grand 8 :
  descentes, looping, tire-bouchon, grande chute. En Confort, on garde le saut en ligne droite.
- **Vue cockpit** (Extrême) : on est assis dans le vaisseau, avec un cadre fin, un tableau de bord bas
  et le nez du vaisseau sous le regard : la vue reste dégagée. Les tirs partent sous le nez.
  La vue extérieure (derrière le vaisseau) reste au choix : V, Select, B sur la manette VR droite
  ou la ligne VUE dans Options. Passer en intérieur depuis Confort bascule en Extrême.
- **Tonneau** : R ou L au clavier, X ou LB à la manette, X sur la manette VR gauche. Esquive invincible.
- **Pilotage** : au stick, ou à la main (le vaisseau suit la main droite et tire là où tu pointes).
- Le HUD complet (score, jauges, menus) flotte devant toi. Bouton Menu : pause. Bouton B : retour.
- Les deux réglages sont dans Options. Sans casque, `--vr-sim` simule la vue VR sur PC.

## Test de fluidité (PC)

- Lancer le jeu avec `-- --perf` : les images par seconde s'affichent en haut à gauche
  (ou devant les yeux dans le casque), vert = fluide, rouge = saccades. F3 cache/montre.
- Un rapport est écrit toutes les 10 s et à la fermeture : `--perf-log=DOSSIER`
  (sinon `user://perf`), `--perf-nom=NOM`, `--perf-duree=S` pour arrêter tout seul.
  Fichier `NOM_date.csv` (une ligne par seconde) et `NOM_date_resume.txt` (moyenne,
  1 % les plus lentes, images en retard, pire image et où, verdict).
- Dans l'éditeur, F5 lance déjà avec `--perf`.

## Menus

- **Menu principal** : jouer, Luméria (planète féerique), Aéropolis (cité-affiche), Sonara (monde-musique), Coupe des karts, course, options, meilleurs scores, quitter.
- **Options** (gardées entre deux parties) : volume de la musique, volume des effets,
  difficulté (facile / normal / difficile), secousses de l'écran.
- **Graphismes** (dans Options) : BAS (petites machines), NORMAL, HAUT (occlusion ambiante,
  ombres douces, plus de décor) et EXTRA (tout au maximum : image suréchantillonnée, anticrénelage 8x,
  éclairage indirect, ombres ultra, décor 2,4 fois plus dense, modèles toujours en pleine définition).
- **Pause** (Échap / Start) : reprendre, options, quitter la partie.
- **Meilleurs scores** : les 10 meilleures parties avec le secteur et la vague atteints.
- Au clavier ou à la manette : haut/bas pour choisir, gauche/droite pour régler, Espace ou A pour valider,
  Échap pour revenir. Sur téléphone, on touche la ligne. En VR, le stick et la gâchette.

## Le jeu

- **Armes** (bonus bleu `W`) : 5 niveaux. Double laser, canons d'ailes, tir en éventail,
  missiles à tête chercheuse, puis lasers latéraux et cadence accélérée.
- **Bouclier** (bonus vert `S`) : recharge le bouclier.
- **Armes spéciales** : avant chaque secteur, l'écran ARSENAL fait choisir une arme spéciale.
  Sa jauge se remplit toute seule (environ 11 s) ; pleine, la touche spéciale la déclenche.
  Laser continu (5 s, perce tout et efface les tirs), bombe à fusion (gros souffle devant),
  drones d'attaque (3 drones qui tirent seuls 10 s), bouclier réflecteur (5 s, renvoie les tirs ennemis).
- **Super tir** (bonus or `N` et ennemis détruits) : un rayon géant pendant 3 secondes,
  qui pulvérise tout devant le vaisseau et efface les tirs ennemis.
- **Ennemis** : drones, intercepteurs qui plongent sur le joueur, astéroïdes,
  croiseurs, et un vaisseau amiral toutes les 6 vagues. La difficulté augmente à chaque cycle.
- **Nouveaux ennemis** : kamikazes qui foncent sur le vaisseau, poseurs de mines (les mines
  éclatent en couronne), tourelles blindées à rafales, et le **Gardien**, mini-boss à la vague 3 de chaque secteur.
- **Tranchée** (vague 4 de chaque secteur) : 24 secondes en rase-mottes entre deux murs géants.
  Ponts à passer dessus ou dessous, portes à traverser par l'ouverture (cadre lumineux), piliers,
  canons sur les murs. Un choc coûte 35 % de bouclier ; le tonneau passe à travers.
- **Secteurs** : Nébuleuse d'Orion, Ceinture de Kepler, Géante rouge, puis **Le Noyau**
  (cœur de la galaxie, sous un trou noir), chacun avec son boss.
- **Boss final : l'Oméga** (vague 24). Un œil géant entouré de six griffes qui tournent.
  Phase 1 : spirales et salves visées. Phase 2 (2/3 de vie) : les griffes tirent aussi et
  appellent des kamikazes. Phase 3 (1/3 de vie) : murs de plasma avec une seule ouverture.
  À chaque changement de phase il se protège quelques secondes.
- **Fin du jeu** : l'Oméga explose au ralenti, fanfare de victoire, bonus de 5 000 points par vie
  restante, générique face au trou noir, puis le score entre au classement.
- **Au-delà du trou noir** : après la victoire, « Continuer » garde le vaisseau et le score,
  ouvre la boutique, puis on plonge dans le trou noir. On ressort dans le **monde d'Élysion** :
  le ciel d'une planète au coucher de soleil, une mer extraterrestre aux lueurs vivantes,
  des pics de cristal, des colonnes de roche et des arches géantes sous lesquelles on passe,
  une planète à anneaux dans le ciel. Le secteur suivant, c'est Élysion la nuit, avec des aurores.
  Le jeu continue ensuite sans fin, de plus en plus dur, en alternant le jour et la nuit.
- **Créatures d'Élysion** : des **sauteurs** (poissons cuirassés) jaillissent de la mer en arc devant
  le vaisseau, crachent une gerbe au sommet et replongent ; des **raies volantes** battent des ailes et
  plongent sur toi. Des îles flottantes avec leurs cascades dérivent haut dans le ciel.
- **Boss d'Élysion : le Kraken**. Il monte des profondeurs dans une gerbe d'eau, huit tentacules
  qui ondulent. Jet d'encre en éventail, tirs des bouts de tentacules, et geysers qui montent de la mer
  sous le vaisseau ; blessé, il appelle des sauteurs.
- **Luméria, la planète féerique** (secteurs 7 et 8, ou directement par le menu principal) :
  un livre d'images vivant, tout en aplats peints et contours à l'encre. **La Vallée enchantée** le jour
  (arc-en-ciel, rivière, champignons géants, châteaux sur des îles du ciel, arches fleuries), puis
  **la Nuit des fées** (lune, lucioles, lanternes). Les créatures sont ensorcelées : on ne les détruit pas,
  on les délivre, et elles éclatent en pétales. Leurs tirs sont des étoiles. Le Gardien devient le
  **Grand Hibou**, la tranchée un **tunnel de ronces** fleuri, et le boss est le **Dragon-Lune**.
  Après Luméria, cap sur Aéropolis.
- **Aéropolis, la cité-affiche** (secteurs 9 et 10, ou directement par le menu principal) :
  une affiche de voyage des années 1930 dans laquelle on vole. Une avenue de laque noire au-dessus des nuages,
  des gratte-ciel à degrés bordés d'or, et des colosses qui joignent les mains au-dessus de la route et tournent
  la tête vers toi. **Matin d'exposition** (secteur 9), puis **Minuit jazz** (secteur 10).
  Les ennemis sont des machines Art déco : hirondelles de laque, avions de course, lévriers chromés, paquebots
  volants, phares, globes. Le gardien devient la **Grande Radio**, et la tranchée se vole **entre deux express géants**.
  Boss : le **Colosse Zénith** (vise son horloge en phase 2 ; en phase 3 il fait basculer le jour en nuit, ou l'inverse).
  Un code simple : tout ce qui est **rouge vermillon** fait mal, tout ce qui est **turquoise** est à toi.
  Trois musiques de big band originales. Après Aéropolis, le voyage revient sur Élysion et continue sans fin.
- **Sonara, le monde-musique** (menu principal) : tout est noir, seul le son se voit, en lignes de lumière.
  La route se dessine devant le vaisseau et change de forme : ruban, tunnel, canyon, cylindre (on tourne autour) et gouffre.
  Même pilotage que la course. Trois modes de jeu :
  - *Pulsation* (3 morceaux) : les notes à attraper sont la vraie mélodie ; les gongs dorés se frappent en rythme
    (gâchette / Espace / A ; tout seuls au doigt). Rang C, B, A ou S.
  - *Carrefours* : six embranchements, une porte calme ou une porte risquée (points x2 ou x3), trois arrivées.
  - *Fuite* : le Silence avale la route derrière ; chaque note donne de l'élan. Record de distance.
  En VR Confort, pas de looping ni de vrille : l'horizon reste droit.
- **Coupe des karts** (menu principal) : de vraies courses au sol, 3 tours, 8 pilotes originaux (chacun sa vitesse,
  son départ et ses virages), 14 circuits en trois coupes,
  en course libre ou en **Grand Prix** (un par coupe : points 15-12-10-8-6-4-2-1, podium et record).
  - *Coupe des jouets* : Plage des toboggans, Forêt des sucettes, Forge du volcan, Nuit des lanternes.
  - *Coupe des explorateurs* (v28) : Ferme des tournesols, Banquise des pingouins (glace : volant plus lent, dérapage qui
    charge plus vite), Jungle des totems, Canyon rouge, Récif du galion (au fond de la mer, sauts plus longs).
  - *Coupe des rêves* (v28) : Fête foraine, Chambre du géant, Manoir des chuchotis, Base lunaire (très faible pesanteur),
    Palais des nuages (route arc-en-ciel).
  - Sur les circuits de la v28, des bêtes ou des objets traversent la route : les toucher fait partir en toupie.
  - Tourner : flèches / stick. **Déraper** : garder Espace (ou gâchette droite) en tournant ; plus on tient, plus le
    mini-turbo est fort (étincelles bleues, orange, roses). Freiner : bas. Objet : E / Y / gâchette gauche en VR.
  - Appuyer sur dérapage pendant le « 1 » : départ canon. Pendant un saut : figure et petit turbo à l'atterrissage.
  - Pièces (10 maximum, un peu plus de vitesse) et cadeaux : fusées, gelée collante, ballon rebond, abeille curieuse,
    bulle, nuage grondeur, comète, et depuis la v27 : **boomerang** (il revient, deux lancers), **aimant** (attire les
    pièces et vole celles des voisins), **tarte à la crème** (les trois karts devant n'y voient plus rien),
    **rétrécisseur** (rivaux minuscules et lents, on peut les écraser), **méga klaxon** (souffle tout autour, détruit
    aussi les projectiles), **trois ballons** (ils tournent autour du kart, le protègent et se lancent un par un) et
    **météore** (tombe sur le premier ; la cible au sol prévient). Plus on est loin derrière, plus l'objet est fort.
    L'objet tenu tourne en 3D en haut de l'écran, et on voit celui des rivaux derrière leur kart.
  - Chaque circuit a sa musique, qui accélère au dernier tour, son grand monument, ses tribunes et son public.
  - VR : avec PILOTAGE VR = MAIN, on tient les deux manettes comme un volant. L'horizon reste toujours droit.
  - Téléphone : le pouce gauche glisse pour tourner, boutons DÉRAPE et OBJET à droite.
- **Crédits et boutique** : les ennemis lâchent des cristaux dorés qui filent vers le vaisseau.
  Après chaque boss, la boutique propose arme +1, cadence de tir, options latérales,
  blindage, réparation, vie supplémentaire et super tir chargé
  (haut/bas pour choisir, Espace ou A pour acheter, Échap pour continuer, ou toucher l'article).

## Mode course

Dans le menu principal, **COURSE** ouvre le choix du circuit. Chaque course se joue en **3 tours
contre 5 pilotes** (VEGA, ORKA, ZÉPHYR, KAÏ, NOVA-7). Le vaisseau avance tout seul sur la piste :
on se décale (gauche, droite, haut, bas) pour éviter les obstacles, passer sur les **accélérateurs**
(chevrons au sol) et dans les **anneaux dorés** qui remplissent la jauge de **turbo**.

- **Turbo** : Espace, A, gâchettes, gâchette ou poignée VR (au doigt : automatique).
- **Freiner** : G / Page bas, stick droit vers l'arrière.
- **Tonneau** (R / X) : on passe à travers un obstacle, avec un temps de recharge.
- **Vue** (V) : derrière le vaisseau ou dans le cockpit. Pause : Échap / Start / bouton menu VR.
- Un choc ralentit fort ; frotter le bord ralentit un peu. On va plus vite en descente.
- Les circuits sont toujours les mêmes : on peut les apprendre. Records (temps, meilleur tour,
  médaille OR / ARGENT / BRONZE selon la place) gardés dans `user://course.cfg`.
- La difficulté des Options règle la vitesse des rivaux.

Les 6 circuits :

1. **Anneau d'Orion** (niveau 1) : grandes courbes relevées, une bosse, un creux, un S rapide.
2. **Grand 8 de Kepler** (niveau 2) : tube de lumière, chute de 375 m, looping géant, vrille, hélice.
3. **Tranchée de la Géante** (niveau 3) : tranchée étroite sous le soleil rouge, chicanes en épingle.
4. **Vrille du Noyau** (niveau 4) : la route se tord sur elle-même, hélice autour du trou noir,
   looping à ciel ouvert, chandelle.
5. **Canyons d'Élysion** (niveau 3) : slalom au ras de la mer sous les arches, montée vers les îles du ciel, plongeon.
6. **Aurore Vertigo** (niveau 5) : chute libre de 750 m vers la mer sous les aurores, double looping,
   double vrille, hélice vers le ciel.

**Courses de combat** (3 grands circuits : Guerre des anneaux, Bataille d'Élysion, Duel au Noyau) :
des rangées de **boîtes d'armes** sur la route. En passer une donne un objet au hasard (meilleur quand
on est derrière) ; on l'utilise avec **E / F**, **bouton Y**, **Y de la manette VR gauche** ou le bouton OBJET au doigt.
Missile à tête chercheuse (vise le pilote juste devant), triple laser, mine, essaim de 3 mines (pièges
laissés derrière soi), bouclier 7 s, super turbo, onde de choc (secoue tous ceux qui sont devant).
Touché, on part en vrille et on ralentit. Les rivaux ramassent et utilisent les armes eux aussi
(`scripts/race_combat.gd`).

Les tracés sont décrits dans `scripts/race.gd` (liste `CIRCUITS`), comme une tortue :
ligne droite, virage, looping, vrille, hélice. La piste est une courbe 3D fermée ; le décor
(ciel, planètes, mer) suit le vaisseau pour paraître infiniment loin.

## Organisation

```
scenes/main.tscn          scène de départ
scripts/game.gd           boucle de jeu, vagues, tirs, collisions, VR, captures
scripts/space_env.gd      décor : ciel, soleil, planètes, astéroïdes, poussière
scripts/player.gd         vaisseau du joueur
scripts/cockpit.gd        cockpit de la vue intérieure
scripts/specials.gd       armes spéciales (laser, bombe, drones, bouclier réflecteur)
scripts/race.gd           mode course : 9 circuits, piste 3D, rivaux, turbo, tours
scripts/race_combat.gd    courses de combat : boîtes d'armes, missiles, lasers, mines, boucliers
shaders/race_track        route et murs lumineux du mode course
shaders/blackhole_disk    disque du trou noir (secteur Le Noyau)
scripts/world.gd          monde d'Élysion : mer, arches, cristaux (après le trou noir)
shaders/world_sky, ocean  ciel de planète et mer d'Élysion
scripts/feerie.gd         style de Luméria : peinture, encre, créatures et Dragon-Lune (modèles faits en code)
scripts/feerie_monde.gd   paysage de Luméria : vallée, forêt, arches, châteaux, pétales et lucioles
shaders/feerie*           peinture, contours, ciel, sol et pétales de Luméria
scripts/affiche.gd        style d'Aéropolis : panneaux à l'aérographe, ennemis et Colosse Zénith (modèles faits en code)
scripts/karts.gd          Coupe des karts : circuits, conduite, objets, rivaux, podium (hérite de race.gd)
scripts/kart_pistes.gd    les 14 circuits et les trois coupes : tracés, couleurs, décors, musiques, particularités
scripts/jouet_mondes.gd   modèles des circuits 5 à 14 : décors, arches, monuments, bêtes
scripts/jouet.gd          modèles « jouet » des karts, pilotes et décors, faits en code
scripts/kart_monde.gd     habillage des circuits : herbes, tribunes, public, fanions, monuments, traces de pneus
scripts/kart_sons.gd      sons continus des karts : moteurs, dérapage, public
shaders/kart_*            route, sol, ciel, eau, public et végétation des circuits de karts
scripts/sonara.gd         Sonara : route sans fin, notes, gongs, carrefours et fuite (hérite de race.gd)
scripts/partitions.gd     mélodies de Sonara, écrites par « python tools/make_music.py partitions »
shaders/sonara_*          traits de lumière, égaliseurs, portes et ciel de Sonara
scripts/affiche_monde.gd  ville d'Aéropolis : avenue, gratte-ciel, colosses, brume et confettis
shaders/affiche*          ciel en rayons, encres, avenue, mer de brume et tirs en cocarde d'Aéropolis
scripts/enemy.gd          ennemis et leurs motifs de vol
shaders/                  ciel étoilé, planètes, atmosphères, anneaux, rayon
assets/models/*.glb       modèles générés par tools/blender/make_models.py
scripts/audio.gd          son 3D, bus Musique/Effets/Interface, fondus de musique
assets/sfx/*.wav          bruitages générés par tools/make_sfx.py
assets/music/*.wav        musiques (titre, combat, boss, course, feerie, feerie_boss,
                          affiche, affiche_nuit, affiche_boss, sonara_1 à 3, kart, kart_bonbon, kart_volcan, kart_nuit, puis un morceau par circuit de la v28) générées par tools/make_music.py
tools/kart_airs.py        partitions des dix musiques de la v28 (jouées par make_kart.py)
tools/make_kart.py        musiques et bruitages des karts en pleine qualité (appelé par les deux autres)
tools/audio_dsp.py        boîte à outils de synthèse (filtres, réverbération, supersaw)
.github/workflows/        compilation automatique (.exe + .apk)
```

Régénérer les modèles : `blender --background --python tools/blender/make_models.py`

## Sons et musiques

Tous les sons sont fabriqués par programme (Python, numpy et scipy) : aucun fichier
téléchargé, aucun droit d'auteur. La compilation GitHub les régénère à chaque envoi,
donc les zips de mise à jour restent légers. Pour les refaire sur PC :

```
pip install numpy scipy
python tools/make_sfx.py
python tools/make_music.py
```

## Captures automatiques

Le jeu sait se piloter seul et prendre des captures :

```
godot --fixed-fps 30 -- --capture=captures --shots=4,8 --prefix=jeu --wave=1 --super-at=7
# boutique : --wave=6 --shop-at=1.5
# sans tirer (pour bien voir les ennemis) : --nofire
# un menu : --menu=title (ou options, scores, over, pause)
# vue VR simulée : --vr-sim --vr-mode=0 (confort) ou 1 (extrême)
# trou de ver : --wormhole-at=2   tonneau : --roll-at=5
# vue cockpit : --inside   vue extérieure : --outside
# Kraken : --wave=30   créatures : --wave=26
# monde d'Élysion : --wave=25 (jour) ou --wave=31 (nuit)   plongée dans le trou noir : --wave=20 --wormhole-at=1
# Luméria : --feerie --wave=1 (jour, 1 à 6) ou --wave=7 (nuit, 7 à 12)   Dragon-Lune : --feerie --wave=6
# Karts : --kart=0 à 13   pilote : --pilote=0 à 7   menus : --menu=karts, kart_fin, kart_podium
# Sonara : --sonara=0 à 2 (Pulsation), 3 (Carrefours), 4 (Fuite)
# Aéropolis : --affiche --wave=1 (jour, 1 à 6) ou --wave=7 (nuit, 7 à 12)   Colosse : --affiche --wave=6 --boss-hp=0.6
# arme spéciale : --special=laser (bombe, drones, miroir) --special-at=5   écran de choix : --menu=arsenal
# boss final : --wave=24 --boss-hp=0.3 (phase 3)   fin du jeu : --wave=24 --victory-at=3
# course : --race=1 (0 à 5)   plus loin sur la piste : --race-skip=1500   choix du circuit : --menu=course
```

`--wave=6` démarre directement au vaisseau amiral.

## Note sur l'APK

L'APK est signé avec une clé jetable créée à chaque compilation (jamais dans le dépôt).
Si le téléphone refuse d'installer une nouvelle version par-dessus l'ancienne, désinstaller d'abord l'ancienne.
La version Quest est compilée à part avec le plugin
GodotOpenXRVendors, ajouté seulement pendant la compilation.
