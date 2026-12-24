"""Les dix musiques des circuits 5 à 14 de la Coupe des karts : partitions seulement, jouées par make_kart.py.

motifs : une mesure = « barreau durée barreau durée… » ; le barreau 0 est la note de l'accord juste au-dessus de « bas »,
1 la note d'accord suivante, etc. ; « 2+ » ou « 2- » = la note de la gamme voisine ; « x » = silence.
Un thème = huit accords et huit lettres de motifs, donc la même idée voyage d'accord en accord.
jeu : la section rythmique (temps des coups, basse, accords, arpèges) ; voix : qui chante chaque thème.
"""
MAJEUR, MINEUR, HARM = (0, 2, 4, 5, 7, 9, 11), (0, 2, 3, 5, 7, 8, 10), (0, 2, 3, 5, 7, 8, 11)
CROCHES = tuple(k * 0.5 for k in range(8))
CONTRE = (0.5, 1.5, 2.5, 3.5)

AIRS = {
    # Bal à la ferme : banjo, violon, contrebasse qui marche.
    "kart_ferme": {"bpm": 164, "swing": 0.54, "gamme": ("G", MAJEUR), "bas": 66, "acc": {
        "A": "G G C G G Em A D", "B": "C G D G C G D7 G", "C": "Em C G D Em C D D7"},
        "motifs": {
            "a": "0 .5 0+ .5 1 1 2 .5 1 .5 1- 1", "b": "2 .5 3 .5 2 .5 1 .5 0 1 1 1", "c": "3 1 2+ .5 2 .5 1 1 0 1", "d": "1 .5 1+ .5 2 .5 2+ .5 3 2",
            "e": "3 1.5 2 .5 3 1 4 1", "f": "3 .5 2+ .5 2 .5 1+ .5 1 2", "g": "2 .5 2 .5 3 .5 2 .5 1 .5 2 .5 1 1", "h": "0 2 x 1 1 .5 1+ .5", "z": "0 1 1 1 3 2"},
        "forme": {"A": "abacabgd", "B": "efebefgz", "C": "cgcgcgdh"},
        "jeu": {"caisse": (0, 2), "claire": ((1, .4), (3, .4), (1.75, .13), (2.75, .13), (3.5, .2)), "charley": .5, "basse": ("ronde", ((0, 0, .8), (5, 1, .7), (0, 2, .8), (5, 3, .7))),
                "accord": ("guitare", CONTRE, .3, 12, .42), "arpege": ("banjo", .25, (0, 2, 3, 1, 2, 3, 2, 1), 24, .2)},
        "voix": {"A": (("violon", .7, .42, 0, 0), ("sifflet", .3, .62, 12, 2)), "B": (("violon", .7, .4, 0, 0), ("violon", .45, .62, 0, 1)), "C": (("clarinette", .55, .55, 0, 0), ("banjo", .4, .35, 0, 1))}},
    # Glissades : grelots, célesta et clarinette.
    "kart_neige": {"bpm": 148, "swing": 0.6, "gamme": ("C", MAJEUR), "bas": 71, "acc": {
        "A": "C Am F G C Em F G", "B": "F G Em Am Dm G C C", "C": "Ab Bb C C Ab Bb G G7"},
        "motifs": {
            "a": "2 1 1 .5 0 .5 1 1 0 1", "b": "0 .5 1 .5 2 1 3 1 2 1", "c": "3 .5 3 .5 3 1 2 .5 1 .5 2 1", "d": "1 1.5 1+ .5 2 2",
            "e": "3 1.5 2+ .5 2 1 1 1", "f": "2 .5 3 .5 4 1 3 2", "g": "4 .5 3 .5 2 .5 1 .5 0 1 2 1", "h": "3 3 x 1", "p": "0 2 2 2"},
        "forme": {"A": "abcdabcd", "B": "efefgfgh", "C": "ppgepfcd"},
        "jeu": {"caisse": (0, 2), "claire": ((1, .28), (3, .28)), "grelots": .5, "basse": ("tuba", ((0, 0, .6), (5, 1, .5), (0, 2, .6), (5, 3, .5))),
                "accord": ("guitare", CONTRE, .22, 12, .3), "arpege": ("boite", .5, (0, 1, 2, 3, 2, 3, 1, 2), 36, .16), "nappe": 1300},
        "voix": {"A": (("boite", .62, .55, 0, 0), ("clarinette", .55, .42, 0, 0)), "B": (("violon", .55, .45, 0, 0), ("boite", .4, .65, 12, 0), ("clarinette", .34, .3, 0, 1)), "C": (("flute", .55, .5, 0, 0), ("cloches", .3, .5, -12, 1))}},
    # Tambours et marimbas sous les arbres.
    "kart_jungle": {"bpm": 156, "swing": 0.5, "gamme": ("D", MINEUR), "bas": 69, "acc": {
        "A": "Dm Dm C Dm Dm F C Dm", "B": "F C Gm Dm F C A A", "C": "Bb C Dm Dm Bb C A A7"},
        "motifs": {
            "a": "0 .5 x .5 0 .5 1 .5 2 1 1 1", "b": "2 .5 1 .5 0 1 x 1 0 .5 1 .5", "c": "3 1.5 2 .5 1 1 2 1", "d": "0 .5 0 .5 1 .5 0 .5 2 2",
            "e": "3 1 4 1 3 .5 2 .5 1 1", "f": "2 1.5 2+ .5 3 2", "g": "4 .5 3 .5 4 .5 3 .5 2 1 3 1", "h": "2 2 3 1 4 1"},
        "forme": {"A": "abcdabcd", "B": "efefgcfh", "C": "gfgdgfhh"},
        "jeu": {"caisse": (0, 1.5, 2), "maracas": .25, "peaux": ((45, 0, .5), (57, .75, .3), (52, 1, .34), (45, 1.5, .4), (57, 2.25, .3), (60, 2.5, .3), (52, 3, .4), (57, 3.5, .34), (60, 3.75, .26)),
                "clap": (3,), "basse": ("ronde", ((0, 0, .7), (0, .75, .4), (5, 1.5, .5), (8, 2, .5), (5, 2.75, .4), (3, 3.5, .4))), "arpege": ("marimba", .5, (0, 2, 3, 2, 1, 3, 2, 4), 12, .36)},
        "voix": {"A": (("flute", .62, .55, 0, 0), ("marimba", .4, .35, 12, 0)), "B": (("cuivre", .55, .45, 0, 0), ("flute", .45, .62, 12, 0)), "C": (("marimba", .7, .5, 0, 0), ("flute", .5, .6, 0, 1), ("cuivre", .3, .35, -12, 0))}},
    # Chevauchée : guitare de poussière, sifflet et trompettes.
    "kart_canyon": {"bpm": 170, "swing": 0.5, "gamme": ("A", HARM), "bas": 69, "acc": {
        "A": "Am Am F G Am Dm E Am", "B": "C G Am Em F C E E7", "C": "Dm Am E Am Dm Am F E"},
        "motifs": {
            "a": "0 .75 1 .25 2 1 1 .5 0 .5 1 1", "b": "2 1.5 3 .5 2 2", "c": "3 .5 2+ .5 2 .5 1+ .5 1 1 2 1", "d": "0 .5 0 .25 0 .25 1 .5 2 .5 3 2",
            "e": "3 2 4 1 3 1", "f": "2 1 2+ .5 2 .5 1 2", "g": "4 .5 3 .5 2 1 3 .5 2 .5 1 1", "h": "2 3 x 1", "i": "1 1 2 1 3 1 4 1"},
        "forme": {"A": "abcbabdh", "B": "efeffeii", "C": "gbcbgbci"},
        "jeu": {"caisse": (0, 1, 2, 3), "claire": ((.5, .16), (.75, .22), (1, .42), (1.5, .16), (1.75, .22), (2.5, .16), (2.75, .22), (3, .42), (3.5, .16), (3.75, .22)),
                "basse": ("medi", ((0, 0, .45), (0, .5, .2), (0, .75, .2), (5, 1, .45), (0, 2, .45), (0, 2.5, .2), (0, 2.75, .2), (5, 3, .45))),
                "accord": ("guitare", (0, .5, .75, 1, 1.5, 1.75, 2, 2.5, 2.75, 3, 3.5, 3.75), .2, 12, .26), "coup": ("fouet", (3,), .3)},
        "voix": {"A": (("solo", .62, .45, 0, 0), ("sifflet", .34, .6, 12, 2)), "B": (("cuivre", .7, .42, 0, 0), ("cuivre", .42, .62, 0, 1)), "C": (("sifflet", .6, .55, 12, 0), ("solo", .42, .38, 0, 1))}},
    # Fond de la mer : tambour d'acier dans la réverbération, nappes et basse ronde.
    "kart_ocean": {"bpm": 138, "swing": 0.5, "gamme": ("E", MAJEUR), "bas": 68, "acc": {
        "A": "E C#m A B E G#m A B", "B": "A B G#m C#m A B E E", "C": "C D E E C D B B7"},
        "motifs": {
            "a": "0 .5 1 .5 x .5 2 1 1 .5 2 1", "b": "3 1.5 2 .5 1 2", "c": "2 .5 2+ .5 3 1 x .5 2 .5 1 1", "d": "1 1 0 .5 1 .5 2 2",
            "e": "4 1.5 3 .5 2 1 3 1", "f": "3 .5 4 .5 3 .5 2 .5 1 2", "g": "2 2 3 2", "h": "3 3 x 1"},
        "forme": {"A": "abcdabcd", "B": "efefcfbh", "C": "ggfbggfd"},
        "jeu": {"caisse": (0, 1.5, 2.5), "clap": (1, 3), "charley": .5, "maracas": .5, "basse": ("synthe", ((0, 0, .6), (0, 1.5, .4), (5, 2, .4), (8, 2.5, .4), (5, 3.5, .4))),
                "nappe": 1700, "arpege": ("koto", .25, (0, 2, 3, 4, 3, 2, 4, 3), 24, .13), "coup": ("bulles", (1.75, 3.25), .16)},
        "voix": {"A": (("acier", .7, .5, 0, 0), ("acier", .26, .8, 12, 0)), "B": (("flute", .55, .45, 0, 0), ("acier", .5, .6, 0, 1)), "C": (("nappeur", .6, .5, 0, 0), ("acier", .5, .6, 12, 0))}},
    # Manège : orgue de barbarie, tuba, cymbales.
    "kart_foire": {"bpm": 160, "swing": 0.58, "gamme": ("Bb", MAJEUR), "bas": 70, "acc": {
        "A": "Bb Bb Eb Bb G7 Cm F7 Bb", "B": "Eb Bb C7 F Eb Bb F7 Bb", "C": "Gm D7 Gm Gm Eb Bb C7 F7"},
        "motifs": {
            "a": "2 .5 2- .5 2 .5 2+ .5 3 1 2 1", "b": "1 .5 1- .5 1 .5 2 .5 0 1 x 1", "c": "3 .5 2 .5 3 .5 4 .5 3 1 2 1", "d": "0 .5 0+ .5 1 .5 1+ .5 2 2",
            "e": "4 1 3 .5 2 .5 3 1 2 1", "f": "2 .5 3 .5 2 .5 1 .5 0 1 1 1", "g": "3 .5 3- .5 3 .5 2 .5 1 1 2 1", "h": "3 1 2 .5 1 .5 0 1 x 1"},
        "forme": {"A": "abcbagdh", "B": "efcdefdh", "C": "gbgdecdf"},
        "jeu": {"caisse": (0, 2), "claire": ((1, .34), (3, .34), (3.5, .16), (3.75, .2)), "charley": .5, "cymbalette": (1, 3), "basse": ("tuba", ((0, 0, .5), (5, 1, .5), (0, 2, .5), (5, 3, .5))),
                "accord": ("orgue", CONTRE, .3, 12, .24)},
        "voix": {"A": (("orgue", .62, .5, 0, 0), ("orgue", .24, .7, 12, 0)), "B": (("orgue", .5, .4, 0, 0), ("cuivre", .46, .6, 0, 1), ("boite", .3, .7, 12, 0)), "C": (("clarinette", .6, .45, 0, 0), ("orgue", .34, .65, 0, 1))}},
    # Fantômes farceurs : clavecin, thérémine, contrebasse sur la pointe des pieds.
    "kart_manoir": {"bpm": 150, "swing": 0.62, "gamme": ("C", HARM), "bas": 67, "acc": {
        "A": "Cm Cm Ab G Cm Fm G Cm", "B": "Fm Cm G Cm Fm Cm D7 G", "C": "Ab G Ab G Fm Cm G G7"},
        "motifs": {
            "a": "0 .5 x .5 1 .5 x .5 2 .5 1 .5 0 1", "b": "2 .5 2+ .5 2 .5 2- .5 1 1 0 1", "c": "3 1 2 .5 1 .5 2 1 x 1", "d": "0 .5 0- .5 0 .5 1 .5 0 2",
            "e": "3 2 2+ 1 2 1", "f": "2 1.5 1 .5 0 2", "g": "4 .5 3 .5 2 .5 1 .5 2 1 3 1", "h": "2 3 x 1"},
        "forme": {"A": "abcdabcd", "B": "efefegch", "C": "babdgfch"},
        "jeu": {"caisse": (0, 2), "clap": (1, 3), "maracas": .5, "basse": ("ronde", ((0, 0, .4), (3, 1, .4), (5, 2, .4), (3, 3, .4), (0, 3.5, .3))),
                "accord": ("clavecin", CONTRE, .3, 12, .3), "arpege": ("clavecin", .5, (0, 1, 2, 3, 2, 1, 2, 1), 24, .18), "coup": ("cloches", (0,), .22, 12)},
        "voix": {"A": (("clavecin", .75, .45, 0, 0), ("clarinette", .4, .6, -12, 0)), "B": (("theremine", .6, .5, 0, 0), ("clavecin", .4, .65, 0, 1)), "C": (("clarinette", .55, .4, 0, 0), ("theremine", .4, .6, 12, 0))}},
    # Défilé de jouets : piano d'enfant, mirliton, caisse claire de plomb.
    "kart_geant": {"bpm": 152, "swing": 0.56, "gamme": ("A", MAJEUR), "bas": 69, "acc": {
        "A": "A A D E A F#m D E", "B": "D A E A D A B7 E", "C": "F#m D A E F#m D E E7"},
        "motifs": {
            "a": "0 1 1 .5 1 .5 2 1 1 1", "b": "3 .5 2 .5 1 .5 2 .5 0 2", "c": "2 .5 2+ .5 3 1 2 .5 1+ .5 1 1", "d": "1 .5 2 .5 1 .5 0 .5 1 1 2 1",
            "e": "3 1 3 .5 2 .5 3 1 4 1", "f": "4 .5 3 .5 2 1 1 .5 2 .5 1 1", "g": "2 1 0 1 1 .5 1+ .5 2 1", "h": "0 1 1 1 3 1 x 1"},
        "forme": {"A": "abcdabch", "B": "efefefcd", "C": "gfgdgfdh"},
        "jeu": {"caisse": (0, 2), "claire": ((0, .16), (.5, .12), (.75, .14), (1, .34), (1.5, .12), (2, .16), (2.5, .12), (2.75, .14), (3, .34), (3.5, .2), (3.75, .22)), "charley": .5,
                "basse": ("tuba", ((0, 0, .55), (5, 1, .5), (0, 2, .55), (3, 3, .5))), "accord": ("pianet", CONTRE, .3, 12, .26)},
        "voix": {"A": (("pianet", .72, .5, 0, 0), ("sifflet", .34, .62, 12, 2)), "B": (("mirliton", .55, .45, 0, 0), ("pianet", .5, .6, 12, 0)), "C": (("flute", .55, .5, 0, 0), ("pianet", .42, .35, 0, 1), ("mirliton", .3, .68, -12, 2))}},
    # Apesanteur : arpèges électroniques et grande nappe.
    "kart_lune": {"bpm": 146, "swing": 0.5, "gamme": ("F#", MINEUR), "bas": 66, "acc": {
        "A": "F#m F#m D E F#m A D E", "B": "D E F#m C#m D E A A", "C": "Bm F#m D A Bm F#m C# C#7"},
        "motifs": {
            "a": "0 1.5 1 1.5 2 1", "b": "3 1.5 2 1.5 1 1", "c": "2 .5 3 .5 x .5 2 .5 1 2", "d": "0 .5 1 .5 2 .5 3 .5 2 2",
            "e": "4 1.5 3 .5 2 2", "f": "3 .75 3 .25 4 1 3 1 2 1", "g": "2 1 3 1 4 2", "h": "3 4"},
        "forme": {"A": "abcdabcd", "B": "efefefgh", "C": "abcbabgg"},
        "jeu": {"caisse": (0, 1, 2, 3), "claire": ((1, .5), (3, .5)), "charley": .5, "nappe": 2000, "basse": ("synthe", tuple((0, t, .4) for t in CROCHES)),
                "arpege": ("synthe_a", .25, (0, 1, 2, 3, 4, 3, 2, 1), 24, .2)},
        "voix": {"A": (("nappeur", .7, .5, 0, 0), ("nappeur", .22, .8, 12, 0)), "B": (("nappeur", .66, .42, 0, 0), ("nappeur", .4, .62, 0, 1), ("cloches", .2, .5, 0, 0)), "C": (("flute", .5, .5, 0, 0), ("nappeur", .36, .6, 0, 1))}},
    # Final dans les nuages : violons, trompettes et cloches, quatre temps bien marqués.
    "kart_ciel": {"bpm": 166, "swing": 0.5, "gamme": ("Eb", MAJEUR), "bas": 70, "acc": {
        "A": "Eb Bb Cm Ab Eb Bb Ab Bb", "B": "Ab Bb Gm Cm Ab Bb Eb Eb", "C": "B C# Eb Eb B C# Bb Bb7"},
        "motifs": {
            "a": "1 .5 2 .5 3 1.5 2 .5 1 1", "b": "2 1 2+ .5 2 .5 1 1 0 1", "c": "0 .5 1 .5 2 1 3 1 4 1", "d": "3 1.5 2 .5 2 2",
            "e": "4 1.5 3 .5 2 1 3 1", "f": "3 1 4 1 3 .5 2 .5 1 1", "g": "2 2 4 2", "h": "3 3 x 1"},
        "forme": {"A": "abcdabcd", "B": "efefeffh", "C": "ggfeggcc"},
        "jeu": {"caisse": (0, 1, 2, 3), "claire": ((1, .45), (3, .45)), "charley": .5, "contre": True, "clap": (1, 3), "nappe": 1800,
                "basse": ("medi", ((0, 0, .4), (8, .5, .3), (0, 1, .4), (8, 1.5, .3), (0, 2, .4), (8, 2.5, .3), (5, 3, .4), (8, 3.5, .3))),
                "accord": ("guitare", (.5, .75, 1.5, 2.5, 2.75, 3.5), .2, 12, .26), "arpege": ("boite", .5, (0, 2, 3, 2, 4, 3, 2, 1), 24, .14)},
        "voix": {"A": (("violon", .66, .45, 0, 0), ("violon", .34, .65, 12, 0)), "B": (("cuivre", .66, .42, 0, 0), ("cuivre", .4, .62, 0, 1), ("violon", .4, .55, 12, 0)), "C": (("violon", .6, .5, 0, 0), ("cloches", .28, .5, 0, 0), ("cuivre", .36, .4, -12, 1))}},
}
