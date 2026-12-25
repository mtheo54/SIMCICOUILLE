class_name Paroles
## Ce que disent les habitants, en haut et en bas, et les missions qu'ils donnent. Rien que du texte et des chiffres :
## la marche des missions est dans Missions, la fenêtre de dialogue dans Dialogue.

## id → nom, métier, modèle (assets/habitants), couleur, hauteur de voix, quête du tableau, saluts, conversations
const GENS := {
	"maud": {"nom": "Maud", "metier": "boulangère", "modele": "maud", "couleur": Color(0.95, 0.5, 0.52), "voix": 520.0, "quete": 0,
		"bonjour": ["Ah, te voilà ! T'as mangé ce matin ? Non, ça se voit.", "Attention, c'est chaud. Le pain, je veux dire. Le reste de la journée, on verra.", "Entre, entre… enfin, reste dehors, y a pas de place."],
		"causer": [
			["Vous faites ça depuis longtemps ?", ["Le pain ? Depuis toujours.", "C'est drôle, d'ailleurs. Je me souviens de tous mes pains, un par un. Mais petite fille, avant le four… rien.", "Ça doit être la farine. Ça bouche la mémoire."]],
			["Un conseil pour se battre ?", ["Quand un monstre va taper, le sol rougit et ça fait comme un anneau. Attends que ça devienne doré, et pare à ce moment-là.", "Moi je fais pareil avec les croûtes : trop tôt c'est mou, trop tard c'est noir."]],
			["Et les gens d'ici ?", ["Anselme râle, Zélie parle aux étoiles, le Père Odilon parle aux morts. Et Pip vole mes brioches.", "Des gens normaux, quoi."]]]},
	"anselme": {"nom": "Anselme", "metier": "meunier", "modele": "anselme", "couleur": Color(0.45, 0.72, 0.92), "voix": 210.0, "quete": 1,
		"bonjour": ["Mes genoux annoncent la pluie. Ils se trompent jamais, sauf quand il pleut pas.", "Hein ? Ah. C'est toi. Parle plus fort, y a pas de vent.", "Pose-toi deux minutes. Tout le monde court, ici."],
		"causer": [
			["Qui a construit le moulin ?", ["Mon père. Non… il disait que c'était le sien, de père.", "Et lui, il disait qu'il était déjà là. Un moulin que personne n'a construit, tu y crois, toi ?", "Bah. Il tourne. C'est tout ce qu'on lui demande."]],
			["Un conseil ?", ["Toujours le même grand sort, encore et encore ? Il s'use. Comme une meule.", "Change de geste, laisse-le reposer, et il repart comme neuf."]],
			["Ça va, les genoux ?", ["Le gauche est honnête. Le droit ment."]]]},
	"isaure": {"nom": "Isaure", "metier": "tailleuse de pierre", "modele": "isaure", "couleur": Color(0.62, 0.68, 0.82), "voix": 260.0, "quete": 2,
		"bonjour": ["Salut.", "Touche pas au bloc. Il réfléchit.", "T'as les mains propres. Ça t'arrive de travailler ?"],
		"causer": [
			["Vous taillez quoi ?", ["Une statue.", "De qui ? Je sais pas encore. Je tape, je m'arrête quand je reconnais quelqu'un.", "Pour l'instant, à chaque fois, c'est quelqu'un qui dort."]],
			["Comment on casse un monstre en fer ?", ["Une bête avec des plaques, ça sert à rien de la chatouiller.", "Tape vite et souvent, ou pare-la deux fois au bon moment. Les plaques sautent. Après, c'est de la viande."]],
			["Vous parlez toujours aussi peu ?", ["Oui."]]]},
	"odilon": {"nom": "Père Odilon", "metier": "gardien du registre", "modele": "odilon", "couleur": Color(0.82, 0.66, 0.42), "voix": 180.0, "quete": 3,
		"bonjour": ["Bonjour, mon enfant. Ou bonsoir. Je n'ai pas levé le nez du registre.", "Ah ! Un vivant. C'est reposant, un vivant.", "Chut… Non, rien. Je croyais qu'ils recommençaient."],
		"causer": [
			["Qu'est-ce qu'il y a dans ce registre ?", ["Tous les noms du village. Les naissances, les mariages, les départs.", "Seulement voilà : la colonne des naissances est vide. Entièrement.", "J'ai dû mal ranger une page."]],
			["Les morts ne vous font pas peur ?", ["Les morts, non. Ils radotent, c'est tout.", "Ce qui m'inquiète, ce sont les gens qui ne dorment plus. J'en rêve souvent. Une ville entière."]],
			["Bénissez-moi, au cas où.", ["Voilà, voilà. C'est fait. Ça ne remplace pas une esquive."]]]},
	"zelie": {"nom": "Zélie", "metier": "astronome", "modele": "zelie", "couleur": Color(0.68, 0.52, 1.0), "voix": 680.0, "quete": 4,
		"bonjour": ["Bouge pas ! … Non, c'est bon, c'était un pigeon.", "J'ai trouvé une étoile qui clignote. Trois courts, trois longs. Tu crois qu'elle s'ennuie ?", "Tu tombes bien, il me fallait quelqu'un avec des jambes."],
		"causer": [
			["Il y a quoi, là-haut ?", ["Des lumières. Bien alignées, bien droites. Trop droites.", "On dirait des fenêtres. Des milliers de fenêtres allumées, toute la nuit.", "Ne le dis à personne, on me prend déjà pour une folle."]],
			["Les élites, c'est quoi ?", ["Les monstres qui brillent ? Des bêtes qui ont avalé un rêve trop gros pour elles.", "Bleu, elles foudroient. Orange, elles explosent en mourant. Rouge, elles te boivent. Et le doré commande aux autres : commence par lui !"]],
			["Et la double classe ?", ["Deux métiers dans une seule tête ! Chacun a son talent à lui.", "Regarde ta fiche, change de duo, essaie-les. Il y en a quatorze. Statistiquement, un des tiens te va mal."]]]},
	"berthe": {"nom": "Berthe", "metier": "capitaine de la garde", "modele": "berthe", "droit": ["main_d"], "couleur": Color(0.95, 0.3, 0.28), "voix": 240.0,
		"bonjour": ["Halte. Ah, c'est toi. Repos.", "Rien à signaler. C'est justement ça que j'aime pas.", "La garde, c'est moi. Oui, toute la garde."],
		"causer": [
			["Vous êtes toute seule ?", ["On était douze. Les onze autres sont partis dormir.", "C'était y a longtemps. Je les réveille pas, ils ont l'air bien."]],
			["Comment on pare ?", ["Tu lèves ta garde quand l'anneau devient doré. Pas avant.", "Un coup bien paré, la bête reste sonnée et tu frappes. Deux, et même le fer se fend.", "Garder la garde levée tout le temps, ça marche aussi. Mais c'est moins beau."]],
			["C'est dangereux, dehors ?", ["Plus tu t'éloignes des murs, plus c'est méchant. C'est tout.", "Et si c'est trop facile pour toi, va dans les réglages. Y a une ligne « difficulté ». Moi je dis ça…"]]]},
	"pip": {"nom": "Pip", "metier": "dix ans et demi", "modele": "pip", "couleur": Color(0.95, 0.76, 0.25), "voix": 820.0, "petit": 0.72,
		"bonjour": ["T'es qui ? T'es fort ? T'as déjà mangé une araignée ?", "J'ai rien fait ! … Ah, c'est toi.", "Un jour, je serai chef. De quoi, je sais pas. De tout."],
		"causer": [
			["Où sont tes parents ?", ["Ils travaillent. Tout le temps. Même la nuit.", "Enfin je crois. Je les ai jamais vus en vrai. C'est normal, non ?"]],
			["C'est quoi, l'immeuble gris ?", ["Près de la place ? Personne sait. Y a un bouton. Un seul, vers le bas.", "Maud dit de pas y toucher. J'y ai touché. Ça fait « ding ». Après j'ai couru."]],
			["Tu voles des brioches ?", ["Non.", "… Elle t'a dit combien ?"]]]},
	"colin": {"nom": "Colin", "metier": "coursier", "modele": "colin", "couleur": Color(0.35, 0.75, 0.45), "voix": 420.0,
		"bonjour": ["Pfff… deux secondes… je reprends… mon souffle.", "Lettre pour toi ! … Ah non. Désolé.", "Tu marches vite, toi. Ça t'intéresse pas, un boulot ?"],
		"causer": [
			["Tu livres loin ?", ["Partout où y a une route. Mais y a une lettre que j'arrive pas à livrer.", "« À moi, en bas. » C'est tout ce qu'il y a d'écrit. En bas de quoi ?"]],
			["Un truc pour aller plus vite ?", ["Le toboggan : tu cours, tu t'accroupis, et dans une descente tu voles presque.", "Et le premier gros monstre que tu bats, il paraît qu'il garde un grappin. Moi j'ai pas été vérifier."]],
			["Tu te reposes, parfois ?", ["Me reposer ? Et qui livrerait les lettres ?", "… Tiens. J'ai déjà dit ça quelque part, moi."]]]},
	"ysolde": {"nom": "Ysolde", "metier": "herboriste", "modele": "ysolde", "droit": ["main_g"], "couleur": Color(0.45, 0.82, 0.5), "voix": 330.0,
		"bonjour": ["Marche pas sur les petites bleues. Merci.", "Tu sens la ville et la foudre. Assieds-toi.", "Les gens viennent me voir quand ça va mal. Alors : qu'est-ce qui va mal ?"],
		"causer": [
			["Pourquoi vivre hors des murs ?", ["Les plantes parlent plus fort quand les gens se taisent.", "Et puis les monstres me laissent tranquille. Je leur fais de la tisane."]],
			["Une plante pour dormir ?", ["Ça existe. Trois feuilles, de l'eau chaude, et on ferme les yeux.", "C'est la première chose que j'ai plantée ici. Je ne sais plus pour qui."]],
			["Comment vous soignez ?", ["Un médecin dans ton duo, et tu poses un dôme : tu guéris dedans, eux s'y affaiblissent.", "Sinon, y a la patience. Mais t'as pas une tête à ça."]]]},
	# ---------------------------------------------------------------- en bas : des gens qui ne dorment plus
	"mira": {"nom": "Mira", "metier": "mécanicienne", "couleur": Color(0.25, 0.88, 1.0), "voix": 380.0, "zone": 0,
		"bonjour": ["Tu clignes des yeux. C'est rare, ici.", "Si c'est pour une réparation, c'est non. Si c'est pour casser un robot, parle.", "Quelle heure il est ? Laisse tomber. Ça change rien."],
		"causer": [
			["Personne ne dort, ici ?", ["Plus depuis cent ans. On a une machine pour ça. Le Réveil.", "Au début c'était génial. T'imagines, tout ce temps en plus ?", "Et puis on a rempli tout ce temps avec du travail. Et voilà."]],
			["D'où viennent les robots ?", ["On les a construits pour nous aider. Après, on était trop vides pour travailler, alors ils ont continué sans nous.", "Certains gardent encore des portes. Y a plus rien derrière."]]]},
	"hana": {"nom": "Hana", "metier": "nouilles, jour et nuit", "couleur": Color(1.0, 0.55, 0.25), "voix": 560.0, "zone": 1,
		"bonjour": ["Un bol ? C'est toujours le même. Ils commandent tous le même.", "Assieds-toi. Personne s'assoit jamais.", "Ça sent bon, non ? Je crois. Je sens plus grand-chose."],
		"causer": [
			["C'est ouvert toute la nuit ?", ["Y a plus de nuit. Y a « avant » et « après ».", "Ma grand-mère fermait à dix heures. Elle disait que le bouillon aussi doit se reposer."]],
			["Vous rêvez de quoi ?", ["De rien. On sait plus faire.", "Quand j'étais petite, il paraît que je racontais une boulangère. Avec un four. C'est bête, hein ?"]]]},
	"vera": {"nom": "Véra", "metier": "cartographe", "couleur": Color(0.45, 1.0, 0.8), "voix": 300.0, "zone": 7,
		"bonjour": ["Doucement. Le bois bouge quand on fait du bruit.", "J'ai dessiné cette colline hier. Elle n'est plus au même endroit.", "Tu viens d'en haut. Tes chaussures ont de la vraie terre."],
		"causer": [
			["Pourquoi il y a une forêt sous terre ?", ["Parce que quelqu'un en a eu envie, je crois. Les plans de la ville n'en parlent pas.", "Je pense que ce sont des restes. Des bouts de rêves tombés du mauvais côté."]],
			["Que voyez-vous de loin ?", ["Des petits points, là-haut, dans la voûte. Comme une ville à l'envers.", "Parfois l'un d'eux me regarde avec une longue-vue."]]]},
	"noe": {"nom": "Noé", "metier": "livreur, onze ans", "couleur": Color(1.0, 0.82, 0.25), "voix": 760.0, "zone": 0, "petit": 0.74, "reve": "roi_gobelin",
		"bonjour": ["Bouge, je suis en retard.", "T'as une planche ? Elle est à toi ? Trop bien."]},
	"leandre": {"nom": "Léandre", "metier": "ancien jardinier", "couleur": Color(0.4, 0.9, 0.5), "voix": 170.0, "zone": 2, "reve": "chene",
		"bonjour": ["Je regarde l'eau monter. C'est lent. C'est bien."]},
	"colombe": {"nom": "Colombe", "metier": "couturière", "couleur": Color(0.9, 0.4, 0.75), "voix": 480.0, "zone": 1, "reve": "hydre",
		"bonjour": ["Quoi ? … Pardon. Je réponds à quelqu'un qui n'est pas là."]},
	"octave": {"nom": "Octave", "metier": "possède onze tours", "couleur": Color(1.0, 0.7, 0.2), "voix": 230.0, "zone": 0, "reve": "ver",
		"bonjour": ["Tu vois cette tour ? Elle est à moi. La suivante aussi. Presque."]},
	"soren": {"nom": "Soren", "metier": "veilleur du gel", "couleur": Color(0.65, 0.85, 1.0), "voix": 200.0, "zone": 5, "reve": "yeti",
		"bonjour": ["… Ah. Quelqu'un.", "Tu peux rester. Ou pas."]},
	"lila": {"nom": "Lila", "metier": "comédienne", "couleur": Color(1.0, 0.45, 0.55), "voix": 600.0, "zone": 8, "reve": "kitsune",
		"bonjour": ["Attends. Je fais laquelle, aujourd'hui ? La gentille ? La drôle ?"]},
	"abel": {"nom": "Abel", "metier": "ne travaille plus", "couleur": Color(0.62, 0.5, 0.95), "voix": 160.0, "zone": 6, "reve": "ryu",
		"bonjour": ["On m'a dit de passer à autre chose. Alors je suis passé à autre chose."]},
	"gaspard": {"nom": "Gaspard", "metier": "ouvrier", "couleur": Color(1.0, 0.6, 0.2), "voix": 190.0, "zone": 3, "reve": "colosse",
		"bonjour": ["Reste derrière la ligne jaune. Y a plus de ligne jaune, mais reste derrière."]},
	"irene": {"nom": "Irène", "metier": "ingénieure", "couleur": Color(0.8, 0.95, 0.35), "voix": 440.0, "zone": 4, "reve": "dragon",
		"bonjour": ["Quarante-trois secondes. C'est ce que je peux t'accorder. Quarante-deux."]},
}

## Chaque gros boss est le rêve abandonné de quelqu'un d'en bas (docs/HISTOIRE.md). Le vaincre permet de le lui rendre.
##   avant : ce qu'il dit tant que le boss est debout ; rendre : le moment où on lui rend ; apres : ensuite
const REVES := {
	"roi_gobelin": {"titre": "Le chef de la bande", "avant": ["Avant, je voulais être le chef. J'avais une couronne en carton et tout.", "Ils m'écoutaient jamais. Alors j'ai crié plus fort. Et un matin, j'avais plus envie.", "Je sais plus où je l'ai laissée, cette envie. Quelque part en haut, dans l'herbe."],
		"rendre": ["Attends… cette couronne. Elle est en carton. C'est la mienne !", "Je voulais pas qu'ils obéissent. Je voulais juste… qu'ils viennent quand j'appelle.", "Je crois que je vais aller les chercher. Et cette fois, je demanderai gentiment."], "apres": ["On est quatre, maintenant ! Et j'ai pas crié une seule fois.", "Hier j'ai bâillé. C'est quoi, ce truc ? C'est trop bien."]},
	"chene": {"titre": "Le jardin", "avant": ["J'avais un jardin. Un vrai, avec de la terre sous les ongles.", "Un jour on m'a dit : vous êtes vieux, reposez-vous. Et il n'y avait plus d'endroit pour se reposer.", "Il doit être en colère, mon arbre. À ma place, je le serais."],
		"rendre": ["Un gland. Encore vert. Il t'a laissé prendre ça ?", "Il n'était pas méchant, tu sais. Il attendait que quelqu'un l'arrose.", "Je vais le planter là, dans la flaque. J'ai tout mon temps. C'est ça, être vieux : on a tout son temps."], "apres": ["Regarde. Deux feuilles. Deux !", "Je me suis assoupi contre le mur, tout à l'heure. Cinq minutes. J'avais oublié comme c'est doux."]},
	"hydre": {"titre": "La dispute", "avant": ["Avec ma sœur, on se dispute depuis trente ans. Je gagne une fois, elle recommence. Elle gagne, je recommence.", "Je ne sais même plus pourquoi. Mais si j'arrête, c'est qu'elle avait raison."],
		"rendre": ["C'était pour un manteau. Un manteau ! Trente ans, pour un manteau rouge.", "On coupait une tête, il en repoussait deux. Personne n'avait pensé à… poser l'épée.", "Je vais l'appeler. Non. Je vais y aller à pied. Avec le manteau."], "apres": ["Elle a dit « tu m'as manqué ». J'ai répondu « moi d'abord ». On a ri. C'était bien.", "Elle s'est endormie sur mon canapé. En plein milieu d'une phrase. J'ai pas osé la contredire."]},
	"ver": {"titre": "Encore un peu", "avant": ["Quand j'aurai la douzième tour, je serai content. Avant, c'était la troisième.", "Tu connais ça, toi ? Avoir faim la bouche pleine ?"],
		"rendre": ["Du sable. Il n'avait que du sable, dans le ventre ? Tout ce temps ?", "J'ai onze tours et je ne suis jamais monté regarder par la fenêtre.", "Tu sais quoi ? Garde-la, la douzième. Je vais aller voir la vue."], "apres": ["J'ai donné six tours. Personne ne m'avait jamais dit merci avec les yeux.", "J'ai trouvé un lit, dans la quatrième. J'avais un lit !"]},
	"yeti": {"titre": "La porte fermée", "avant": ["J'ai coupé les ponts. Tous. Un par un, proprement.", "C'est calme. … C'est très calme."],
		"rendre": ["Il hurlait ? Tout seul, dans la neige ? Mais… il appelait.", "C'est idiot. J'ai fermé la porte et après j'ai attendu qu'on frappe.", "Tu as frappé, toi. Merci."], "apres": ["J'ai écrit une lettre. Une seule. J'ai mis trois jours.", "On m'a répondu ! Il y avait un dessin de travers. Je l'ai accroché. Assieds-toi, il fait moins froid, ici."]},
	"kitsune": {"titre": "Les neuf visages", "avant": ["Je peux être qui tu veux. Une reine, un fantôme, ta cousine. Le public adore.", "Et quand le rideau tombe… bon. Il tombe pas, ici. Ça m'arrange."],
		"rendre": ["Neuf masques. Et dessous ? … Tu as vu, toi, ce qu'il y avait dessous ?", "Rien de spécial. Quelqu'un d'un peu timide qui aime les cerises.", "Oh. C'est moi. Je m'étais complètement oubliée."], "apres": ["Bonjour. Moi, c'est Lila. Juste Lila. J'ai le trac, c'est merveilleux.", "Ce soir je joue une dame qui dort. Et je crois que je ne vais pas faire semblant."]},
	"ryu": {"titre": "Ce que personne n'a pleuré", "avant": ["Le jour où elle est partie, la ville a donné une heure. Une heure pour être triste. Après, au travail.", "J'ai été très efficace. J'ai fini en quarante minutes.", "Le reste, je l'ai mis quelque part. C'est devenu grand. Et noir."],
		"rendre": ["Il était lourd, hein. Je sais. C'était à moi de le porter.", "Elle chantait faux. Elle mettait trop de sel. Elle me manque.", "… Voilà. C'était pas si long à dire. Reste une minute. S'il te plaît."], "apres": ["Je pleure un peu tous les jours, à la même heure. Après, je fais du thé. Trop salé.", "J'ai rêvé d'elle. Elle chantait faux. J'aurais voulu que ça dure."]},
	"colosse": {"titre": "Le quartier rasé", "avant": ["J'avais un ordre signé. « Démolir l'îlot neuf. » Alors j'ai démoli l'îlot neuf.", "J'habitais l'îlot neuf.", "Depuis, la machine continue toute seule. Elle a l'ordre, elle aussi."],
		"rendre": ["Elle s'est arrêtée ? Vraiment arrêtée ? Qui a donné l'ordre ? … Personne ?", "Alors on pouvait. On pouvait juste dire non.", "Il me reste une truelle. On va commencer par un mur. Après, on verra."], "apres": ["Regarde ce mur. Il est de travers. C'est le plus beau mur de la ville.", "On m'a donné un ordre ce matin. J'ai dit « pourquoi ? ». Le gars savait pas. On a mangé ensemble."]},
	"dragon": {"titre": "Le premier rêve en machine", "avant": ["J'ai pris un rêve, le plus beau, et je l'ai branché. Rendement : parfait.", "Un dragon, tu te rends compte ? Je voulais juste voler. Maintenant il vole pour la production.", "Trente et une secondes."],
		"rendre": ["Il y avait un défaut dans mon calcul. J'ai optimisé tout, sauf la raison de le faire.", "Je voulais voler. C'était pas pour aller vite. C'était pour le vent.", "… Combien de temps on a parlé ? J'ai arrêté de compter."], "apres": ["J'ai fabriqué un cerf-volant. Il ne sert à rien. J'en suis très fière.", "J'ai dormi sept heures. SEPT. C'est inefficace et je recommence ce soir."]},
}

## Les missions. genre : voir Missions. xp : part du niveau à gagner (1 = un niveau entier du héros).
const MISSIONS := [
	# ---- en haut
	{"id": "maud_1", "qui": "maud", "titre": "Le pain n'attend pas", "genre": "livrer", "vers": "ysolde", "temps": 75.0, "niveau": 1, "xp": 0.5,
		"dit": ["J'ai une miche pour Ysolde, l'herboriste. Elle habite hors des murs, au bord de la route.", "Seulement, son pain, elle le veut chaud. Tu cours vite ?"], "rappel": "Ysolde attend son pain. Il refroidit !", "merci": ["Encore tiède ! La dernière fois, c'était une brique. Dis merci à Maud."]},
	{"id": "maud_2", "qui": "maud", "titre": "Chapeaux d'or", "genre": "ramasser", "biome": GenMonde.B.FORET, "n": 5, "objet": "champignons dorés", "niveau": 2, "xp": 0.6,
		"dit": ["Pour ma tourte, il me faut des champignons dorés. Ils poussent dans la forêt, et ils brillent un peu.", "Si le champignon te court après, c'est pas le bon."], "rappel": "Cinq champignons dorés, dans la forêt.", "merci": ["Parfaits ! Ça sentira la tourte jusqu'au château. Je t'en garde une part. Une petite."]},
	{"id": "maud_3", "qui": "maud", "titre": "La tournée des croissants", "genre": "tournee", "vers": ["berthe", "odilon", "zelie", "colin"], "temps": 95.0, "niveau": 4, "xp": 0.7,
		"dit": ["Quatre croissants, quatre personnes, et le temps qu'ils refroidissent. Berthe, Odilon, Zélie, Colin.", "N'en mange pas un. Je les ai comptés."], "rappel": "Il reste des croissants à livrer.", "merci": ["Tous livrés et pas une miette sur ta veste ? Tu es quelqu'un de bien."]},
	{"id": "anselme_1", "qui": "anselme", "titre": "Moutons en vadrouille", "genre": "betes", "n": 3, "loin": 190.0, "niveau": 1, "xp": 0.6,
		"dit": ["Trois de mes moutons ont filé. C'est pas qu'ils sont malins, c'est que la barrière est fatiguée.", "Approche-toi doucement, ils te suivront. Ramène-les-moi sans les faire courir."], "rappel": "Mes moutons ! Approche-toi, ils te suivront.", "merci": ["Un, deux… trois. Le compte est bon. Le troisième a l'air de t'aimer. C'est mauvais signe, il aime personne."]},
	{"id": "anselme_2", "qui": "anselme", "titre": "Les épouvantails s'ennuient", "genre": "tuer", "espece": "epouvantail", "n": 4, "niveau": 3, "xp": 0.7,
		"dit": ["Mes épouvantails, dans les champs autour des murs… ils bougent. La nuit, je comprendrais. Mais là, c'est en plein jour.", "Va leur rappeler le métier. Attention, ils font semblant jusqu'au bout."], "rappel": "Quatre épouvantails, dans les champs près des murs.", "merci": ["Les corbeaux sont revenus. J'aurais jamais cru dire ça : tant mieux."]},
	{"id": "anselme_3", "qui": "anselme", "titre": "Dix sacs de farine", "genre": "escorte", "route": 0, "long": 330.0, "niveau": 6, "xp": 1.0,
		"dit": ["La charrette part pour le hameau. Dix sacs, un sanglier dressé, et des affamés plein les buissons.", "Reste à côté. S'il y a un monstre près d'elle, elle s'arrête. Le sanglier est courageux, mais pas à ce point."], "rappel": "Reste près de la charrette et nettoie la route.", "merci": ["Dix sacs partis, dix sacs arrivés ! Mon père aurait versé une larme. Moi, j'ai de la farine dans l'œil."]},
	{"id": "isaure_1", "qui": "isaure", "titre": "De la bonne pierre", "genre": "ramasser", "biome": GenMonde.B.MONTAGNE, "n": 4, "objet": "blocs de marbre", "niveau": 4, "xp": 0.7,
		"dit": ["Il me faut du marbre. Montagne. Quatre blocs.", "Voilà."], "rappel": "Marbre. Montagne. Quatre.", "merci": ["Beau grain.", "… Merci. Je le dis pas souvent, garde-le."]},
	{"id": "isaure_2", "qui": "isaure", "titre": "Le Vieux Roc", "genre": "chasse", "espece": "cristallin", "sorte": "colosse", "nom": "LE VIEUX ROC", "biome": GenMonde.B.MONTAGNE, "suite": 1, "niveau": 8, "xp": 1.2,
		"dit": ["Y a un golem, en montagne. Plus gros que les autres. Il a avalé mon meilleur ciseau.", "Tourne autour. Il est lent. S'il lève les bras, sois ailleurs."], "rappel": "Le Vieux Roc. En montagne. Il a mon ciseau.", "merci": ["Mon ciseau. Même pas ébréché.", "Je crois que je sais qui c'est, ma statue. Reviens la voir un jour."]},
	{"id": "odilon_1", "qui": "odilon", "titre": "Les clochettes muettes", "genre": "ramasser", "biome": GenMonde.B.PRAIRIE, "n": 4, "objet": "clochettes", "niveau": 2, "xp": 0.6,
		"dit": ["Autrefois, la prairie sonnait. De petites clochettes, pour guider ceux qui rentrent tard.", "Le vent les a dispersées. Si tu les entends tinter, ramasse-les, veux-tu ?"], "rappel": "Quatre clochettes, quelque part dans la prairie.", "merci": ["Écoute… Tu entends ? Quelqu'un, quelque part, vient de retrouver son chemin."]},
	{"id": "odilon_2", "qui": "odilon", "titre": "L'abbé sans tombe", "genre": "chasse", "espece": "squelette", "sorte": "vampire", "nom": "L'ABBÉ SANS TOMBE", "biome": GenMonde.B.TOUNDRA, "suite": 3, "niveau": 9, "xp": 1.2,
		"dit": ["Mon prédécesseur est parti dans la toundra lire son registre aux morts. Il lit toujours. Il est mort aussi, entre-temps.", "Il vole la vie de ceux qu'il touche. Ne le laisse pas te toucher, et ne traîne pas."], "rappel": "L'abbé erre dans la toundra. Offre-lui le repos.", "merci": ["Il s'est couché ? Tout seul ? Alors il était seulement fatigué.", "Je vais écrire son nom. À la bonne page, cette fois."]},
	{"id": "zelie_1", "qui": "zelie", "titre": "Mesurer le ciel", "genre": "aller", "ou": "sommet", "niveau": 3, "xp": 0.7,
		"dit": ["J'ai besoin d'une mesure ! Tout en haut, au plus haut sommet du monde. Tu montes, tu lèves la main, tu redescends.", "Pourquoi la main ? Pour voir si on touche. On sait jamais."], "rappel": "Le plus haut sommet ! Et lève bien la main.", "merci": ["Alors ? Tu as touché ? Non ? Donc le ciel est PLUS HAUT que la montagne plus toi. C'est une énorme avancée."]},
	{"id": "zelie_2", "qui": "zelie", "titre": "Poussière d'étoiles", "genre": "ramasser", "biome": GenMonde.B.ENCHANTEE, "n": 5, "objet": "éclats d'étoile", "niveau": 7, "xp": 0.9,
		"dit": ["Cette nuit, cinq étoiles sont tombées dans la forêt enchantée. J'ai compté. Deux fois.", "Rapporte-les avant que les champignons les mangent. Ils mangent TOUT."], "rappel": "Cinq éclats d'étoile, dans la forêt enchantée.", "merci": ["Oh… regarde, à l'intérieur. On dirait une petite fenêtre. Avec quelqu'un derrière.", "… Je vais reprendre un café."]},
	{"id": "zelie_3", "qui": "zelie", "titre": "L'œil du cyclone", "genre": "chasse", "espece": "oeil_volant", "sorte": "orage", "nom": "L'ŒIL DU CYCLONE", "biome": GenMonde.B.MARAIS, "suite": 3, "niveau": 11, "xp": 1.2,
		"dit": ["Quelque chose regarde dans MA longue-vue. De l'autre côté. Je le vois me voir.", "C'est au-dessus du marais, ça appelle la foudre. Quand le sol s'allume, tu t'en vas. Simple !"], "rappel": "Un œil énorme, au-dessus du marais. Il triche.", "merci": ["La vue est dégagée ! Je t'ai donné son nom, à l'étoile qui était derrière. À toi, je veux dire. Elle s'appelle « Toi »."]},
	{"id": "berthe_1", "qui": "berthe", "titre": "La garde, ça s'apprend", "genre": "parer", "n": 5, "niveau": 1, "xp": 0.6,
		"dit": ["Tu veux aider ? Montre-moi que tu sais te protéger. Cinq coups parés au bon moment, sur de vraies bêtes.", "Au bon moment, j'ai dit. Quand c'est doré."], "rappel": "Cinq parades nettes. Quand l'anneau devient doré.", "merci": ["Pas mal. Je t'engage. C'est pas payé, y a pas d'uniforme, et on travaille le dimanche."]},
	{"id": "berthe_2", "qui": "berthe", "titre": "Tenir la porte", "genre": "vagues", "ou": "porte", "n": 3, "troupes": ["gobelin", "loup", "sanglier"], "niveau": 3, "xp": 0.9,
		"dit": ["Une bande tourne devant la porte. Ils vont charger, je le sens. Trois vagues, sûrement.", "Va te planter devant, et recule pas. Moi ? Moi je surveille… l'autre porte."], "rappel": "Devant la porte. Trois vagues. Recule pas.", "merci": ["La porte est encore là. Toi aussi. C'est ce que j'appelle une bonne journée."]},
	{"id": "berthe_3", "qui": "berthe", "titre": "Croc-de-Brume", "genre": "chasse", "espece": "loup", "sorte": "chef", "nom": "CROC-DE-BRUME", "biome": GenMonde.B.FORET, "suite": 4, "niveau": 6, "xp": 1.1,
		"dit": ["Les loups de la forêt ont un chef. Croc-de-Brume. Depuis qu'il est là, ils attaquent ensemble.", "Tant qu'il hurle, les autres tiennent debout. Tu sais par qui commencer."], "rappel": "Croc-de-Brume, dans la forêt. Le doré. D'abord lui.", "merci": ["La meute s'est dispersée. J'ai entendu un loup bâiller, cette nuit. C'est joli, en fait."]},
	{"id": "berthe_4", "qui": "berthe", "titre": "La longue nuit", "genre": "vagues", "ou": "porte", "n": 5, "troupes": ["squelette", "loup", "gobelin", "cristallin", "oeil_volant"], "niveau": 10, "xp": 1.6,
		"dit": ["Cette fois, c'est pas une bande. C'est tout le monde. Cinq vagues.", "J'ai compté mes options : il y en a une, et je lui parle.", "Prépare tes sorts. On ne recule pas."], "rappel": "Cinq vagues, devant la porte.", "merci": ["Cinq. Je les ai comptées. À la fin, je les ai plus comptées, je t'ai regardé faire.", "Capitaine, ça te va bien. Je te prête le titre. Le casque, je le garde."]},
	{"id": "pip_1", "qui": "pip", "titre": "Biscotte", "genre": "betes", "n": 1, "loin": 260.0, "niveau": 2, "xp": 0.6,
		"dit": ["J'ai perdu Biscotte ! C'est une brebis mais elle croit que c'est un chien.", "Tu me la ramènes ? Je peux pas y aller, y a des loups et j'ai… j'ai un truc à faire."], "rappel": "Elle répond quand on l'appelle Biscotte. Enfin, elle répond pas. Mais elle vient.", "merci": ["BISCOTTE ! T'étais où ? Elle dit que t'es gentil. Elle ment jamais."]},
	{"id": "pip_2", "qui": "pip", "titre": "Montre-moi ton truc", "genre": "talent", "n": 6, "niveau": 1, "xp": 0.5,
		"dit": ["Berthe dit que t'as des talents spéciaux. Un pour chaque classe !", "Vas-y, fais-les six fois ! En vrai, hein, avec les effets et tout !"], "rappel": "Tes talents ! Six fois ! Je compte sur mes doigts.", "merci": ["T'AS VU ÇA ? T'as vu ? C'était TOI ! Quand je serai grand, je ferai pareil, mais en mieux."]},
	{"id": "pip_3", "qui": "pip", "titre": "Mes billes", "genre": "ramasser", "biome": GenMonde.B.PRAIRIE, "n": 7, "objet": "billes", "niveau": 5, "xp": 0.7,
		"dit": ["J'ai fait une expérience. J'ai lancé toutes mes billes du haut du rempart, pour voir jusqu'où ça va.", "Ben ça va loin."], "rappel": "Sept billes. Même la verte. Surtout la verte.", "merci": ["Même la verte ! Tiens, je t'en donne une. … Non, pas celle-là. Pas celle-là non plus."]},
	{"id": "colin_1", "qui": "colin", "titre": "Remplaçant d'un jour", "genre": "tournee", "vers": ["maud", "anselme", "isaure", "berthe"], "temps": 80.0, "niveau": 2, "xp": 0.6,
		"dit": ["Rends-moi service : quatre lettres, quatre portes. Maud, Anselme, Isaure, Berthe.", "Une bonne tournée, c'est pas la vitesse, c'est l'ordre. Bon, c'est aussi la vitesse."], "rappel": "Il reste des lettres dans ton sac.", "merci": ["Déjà ? … Déjà ?! Bon. Tu dis à personne que c'est faisable, d'accord ?"]},
	{"id": "colin_2", "qui": "colin", "titre": "Urgent, très urgent", "genre": "livrer", "vers": "ysolde", "temps": 48.0, "niveau": 6, "xp": 0.8,
		"dit": ["Un pli pour Ysolde. C'est marqué « urgent » trois fois. La quatrième fois, le crayon a cassé.", "Coupe par où tu peux. Saute, glisse, vole si tu sais faire."], "rappel": "Chez Ysolde ! Vite !", "merci": ["« Cher Colin, n'oublie pas de te reposer. » C'est ma propre écriture, ça. … Attends, c'est ma lettre ? Je me l'étais envoyée ?"]},
	{"id": "colin_3", "qui": "colin", "titre": "Le courrier du bout du monde", "genre": "escorte", "route": 2, "long": 430.0, "niveau": 12, "xp": 1.4,
		"dit": ["Une charrette entière de courrier en retard. Cent ans de retard, d'après les tampons.", "La route est longue et y a du monde. Du monde pas commode."], "rappel": "Reste près de la charrette.", "merci": ["Toutes livrées. Y en avait une pour toi, dedans. Elle dit juste « bientôt »."]},
	{"id": "ysolde_1", "qui": "ysolde", "titre": "Roseaux bleus", "genre": "ramasser", "biome": GenMonde.B.MARAIS, "n": 4, "objet": "roseaux bleus", "niveau": 3, "xp": 0.7,
		"dit": ["Il me faut des roseaux bleus. Ils poussent dans le marais, là où l'eau fait semblant de dormir.", "Ne bois rien. Ne réponds pas aux crapauds."], "rappel": "Quatre roseaux bleus. Dans le marais.", "merci": ["Bien coupés. Avec ça, je peux faire dormir un cheval. Ou un meunier."]},
	{"id": "ysolde_2", "qui": "ysolde", "titre": "Lumières de travers", "genre": "tuer", "espece": "feu_follet", "n": 3, "niveau": 6, "xp": 0.8,
		"dit": ["Les feux follets guidaient les gens. Maintenant ils les perdent.", "Il en reste trois de trop, dans le marais ou la forêt enchantée. Éteins-les gentiment. Ou pas gentiment."], "rappel": "Trois feux follets, au marais ou en forêt enchantée.", "merci": ["C'est plus sombre, mais c'est plus honnête."]},
	{"id": "ysolde_3", "qui": "ysolde", "titre": "Le Bolet gris", "genre": "chasse", "espece": "champignon", "sorte": "instable", "nom": "LE BOLET GRIS", "biome": GenMonde.B.ENCHANTEE, "suite": 4, "niveau": 10, "xp": 1.2,
		"dit": ["Une recette ratée. Ça arrive. D'habitude, ça ne s'enfuit pas.", "Il est gonflé de gaz. Quand il tombera, ne reste pas à côté. Je te le dis en amie."], "rappel": "Le Bolet gris, en forêt enchantée. Et cours, à la fin.", "merci": ["Tu as encore tes sourcils. Bien joué.", "Je vais noter : « moins de soufre »."]},
	# ---- en bas
	{"id": "mira_1", "qui": "mira", "titre": "Chiens de garde", "bas": true, "genre": "tuer", "espece": "limier", "n": 6, "niveau": 3, "xp": 0.8,
		"dit": ["Les limiers gardent des rues où plus personne n'habite. Ils mordent les vivants, par habitude.", "Mets-en six au repos. Au repos, tu vois ce que je veux dire ?"], "rappel": "Six limiers. Tu les reconnaîtras aux dents.", "merci": ["Merci. J'en avais construit un, moi. Il s'appelait Boulon. C'était pas lui, j'espère."]},
	{"id": "mira_2", "qui": "mira", "titre": "Cellules pleines", "bas": true, "genre": "ramasser", "zone": 0, "n": 5, "objet": "cellules d'énergie", "niveau": 4, "xp": 0.8,
		"dit": ["Il me faut des cellules. Le Centre en est plein, mais les patrouilles sont assises dessus.", "Cinq, et je répare la lampe de la rue. Une vraie lampe, jaune. Pas leurs néons."], "rappel": "Cinq cellules, dans le Centre Néon.", "merci": ["Regarde. Du jaune. Ça fait une ombre douce. J'avais oublié les ombres douces."]},
	{"id": "mira_3", "qui": "mira", "titre": "Molosse", "bas": true, "genre": "chasse", "espece": "limier", "sorte": "vif", "nom": "MOLOSSE", "zone": 3, "suite": 2, "niveau": 9, "xp": 1.2,
		"dit": ["Boulon, tu te souviens ? Ben… c'était un modèle réduit. Le grand frère s'appelle Molosse.", "Il est dans les Ateliers et il est très, très rapide. Pare-le, tu le toucheras jamais autrement."], "rappel": "Molosse, dans les Ateliers.", "merci": ["Il avait encore sa médaille. J'avais gravé « gentil ». … Il l'était."]},
	{"id": "hana_1", "qui": "hana", "titre": "Bol à emporter", "bas": true, "genre": "livrer", "vers": "mira", "temps": 80.0, "niveau": 3, "xp": 0.8,
		"dit": ["Un bol pour Mira, au Centre Néon. Elle oublie de manger. On oublie tous.", "En planche, tu y es avant que les nouilles gonflent."], "rappel": "Mira attend son bol, au Centre Néon.", "merci": ["C'est chaud. Attends… ça a du goût. Dis à Hana que ça a du goût !"]},
	{"id": "hana_2", "qui": "hana", "titre": "Pas dans ma rue", "bas": true, "genre": "vagues", "ou": "hana", "n": 3, "troupes": ["limier", "guetteur", "milicien"], "niveau": 7, "xp": 1.2,
		"dit": ["Ils veulent fermer mon étal. « Activité inefficace. » Ils arrivent en trois groupes, c'est écrit sur l'avis.", "Cinquante ans que je suis ici. Je bouge pas. Tu restes ?"], "rappel": "Reste près de l'étal. Ils arrivent.", "merci": ["Ils ont écrit un nouvel avis : « activité tolérée ». Je l'ai mis sous un pied de table.", "Ton bol est offert. À vie."]},
	{"id": "vera_1", "qui": "vera", "titre": "La pierre qui chante", "bas": true, "genre": "ramasser", "zone": 12, "n": 5, "objet": "cristaux chanteurs", "niveau": 6, "xp": 1.0,
		"dit": ["Ma boussole ne marche plus, ici. Mais les cristaux du grand champ chantent tous la même note, vers le même endroit.", "Rapporte-m'en cinq. Je veux savoir ce qu'ils regardent."], "rappel": "Cinq cristaux, dans le Champ de cristal.", "merci": ["Écoute-les… Ils pointent tous vers le haut. Vers chez toi.", "Ce n'est pas une chanson. C'est une berceuse."]},
	{"id": "vera_2", "qui": "vera", "titre": "La Fileuse", "bas": true, "genre": "chasse", "espece": "tisseuse", "sorte": "fer", "nom": "LA FILEUSE", "zone": 7, "suite": 1, "niveau": 11, "xp": 1.3,
		"dit": ["Une tisseuse a pris le bois. Elle s'est fait des plaques avec les portes des gens.", "Fais sauter le fer d'abord. En dessous, c'est une machine comme les autres : elle a peur."], "rappel": "La Fileuse, dans le Bois luisant. Le fer d'abord.", "merci": ["J'ai récupéré une porte. Avec un numéro et une sonnette. Je vais chercher à qui elle est.", "Merci. Je peux finir ma carte."]},
]

## Les contrats de Berthe, quand elle n'a plus rien d'autre : une bête prise au hasard, sans fin
const CONTRATS := [["loup", GenMonde.B.FORET], ["gobelin", GenMonde.B.PRAIRIE], ["sanglier", GenMonde.B.PRAIRIE], ["scorpion", GenMonde.B.DESERT], ["cactus", GenMonde.B.DESERT], ["squelette", GenMonde.B.TOUNDRA], ["bonhomme", GenMonde.B.TOUNDRA],
	["cristallin", GenMonde.B.MONTAGNE], ["crapaud", GenMonde.B.MARAIS], ["champignon", GenMonde.B.ENCHANTEE], ["souche", GenMonde.B.FORET], ["tortue", GenMonde.B.MONTAGNE]]
const NOMS_CONTRAT := ["LE BOITEUX", "GROS-MALIN", "SANS-SOMMEIL", "LA TEIGNE", "VIEUX-CHAGRIN", "MANGE-TOUT", "L'INCONSOLABLE", "TROIS-DENTS", "BONNE-MAMAN", "LE PRESSÉ", "GRAND-RIEN", "FAUX-FRÈRE"]

## En bas, quand le jour s'est levé (Trame.jour) : ce que chacun en dit la première fois
const MATIN := {
	"mira": "Il y a une grosse lampe au plafond. J'ai cherché l'interrupteur toute la matinée. Personne ne bouge, surtout.",
	"hana": "J'ai fermé une heure. Une heure entière ! Je me suis assise, et quand j'ai rouvert les yeux, les nouilles étaient froides. C'était merveilleux.",
	"vera": "Toutes mes cartes sont fausses. Avec la lumière, on voit que la ville a des couleurs. Il va falloir tout recommencer. Je suis ravie.",
	"noe": "T'as vu mon ombre ? Elle me suit partout ! Elle court aussi vite que moi !",
	"leandre": "Une pousse. Là, entre deux dalles. Je n'ai rien fait, je te jure. Elle est venue toute seule.",
	"colombe": "Le noir que je couds depuis trente ans… il est bleu. Tout ce temps, il était bleu.",
	"octave": "Onze tours, et de chacune on voit le matin. J'ai ouvert les portes. On ne garde pas ça pour soi.",
	"soren": "La neige brille. Elle fond un peu, aussi. Je crois que je ne suis plus de garde.",
	"lila": "Enfin un éclairage digne de moi. Et le soir, il paraît qu'il baisse tout seul. Quelle mise en scène.",
	"abel": "Je me suis levé. Ça a l'air de rien, dit comme ça. Mais pour se lever, il faut s'être couché.",
	"gaspard": "Le chantier s'arrête à dix-huit heures. C'est écrit nulle part. On a juste vu la lumière descendre, et on a posé les outils.",
	"irene": "Cent ans de calculs, et je n'avais jamais mis cette ligne-là : attendre le matin.",
}

## Phrases des passants, en haut et en bas
const PASSANTS := ["Belle journée ! Comme hier. Comme toujours, tiens.", "Vous avez vu mon chat ? Moi non plus.", "Je vais au marché. J'en reviens. J'y retourne.", "On dit que la terre bourdonne, la nuit. Collez l'oreille, vous verrez.",
	"Berthe m'a crié dessus. Ça veut dire qu'elle m'aime bien.", "J'ai rêvé que je travaillais. Quelle horreur.", "Le pain de Maud, c'est ce qui tient le village debout.", "Une créature qui brille ? Courez. Ou visez bien.",
	"Ma maison ? La troisième. Enfin, je crois. Elles se ressemblent toutes.", "Il paraît qu'il y a quelqu'un, en bas. En bas de quoi ? Personne sait."]
const PECHEURS := ["Chut. Il m'a regardé.", "Ça mord ? Non. C'est pas pour ça qu'on vient.", "Il y en avait un gros. Gros comme ça. Personne ne me croit.", "L'eau est froide, le pain est bon. Le reste, je le laisse passer.",
	"Pose-toi un peu. Les monstres aiment pas l'eau. Enfin, sauf les crabes.", "Mon père pêchait ici. Le même poisson, je crois.", "Tu fais peur au bouchon.", "Quand la terre bourdonne, ils remontent tous d'un coup. Va savoir."]
const PAYSANS := ["Ça pousse. C'est à peu près tout ce que je lui demande.", "Attention où tu marches, c'est semé.", "L'épouvantail, là-bas ? Je l'ai jamais planté, moi.", "Il va pleuvoir. Ou pas. J'ai le genou qui hésite.", "Les abeilles sont de mauvaise humeur, ces temps-ci."]
const VOYAGEURS := ["La route est longue, mais elle a l'air de savoir où elle va.", "J'ai vu une entrée de mine, dans les rochers. J'ai pas insisté.", "Un coffre tout seul au milieu d'un pré, moi, je l'ouvre pas.", "Il y a des armes plantées par terre, dans le coin. Qui laisse traîner ça ?"]
const CITADINS := ["Excuse-moi, je suis en retard. Je ne sais plus à quoi.", "Tu viens d'en haut ? Il y a encore un en haut ?", "Le distributeur du coin rend la monnaie en jetons de skate. Va comprendre.", "Les robots, tu les laisses passer, ils te laissent passer. En général.",
	"J'habite au quarante-deuxième. L'ascenseur s'arrête au neuvième. Je suis en forme.", "Ça fait combien de temps qu'il pleut ? Non, laisse.", "Je sors prendre l'air. Enfin, ce qu'il y a.", "Tu as vu les circuits, là-haut ? Il faut passer par les anneaux de lumière.",
	"On m'a dit de rester à droite. La rue, elle, elle descend.", "Mon voisin peint des fenêtres sur ses murs. Avec des arbres dedans.", "Il est quelle heure ? … Oui. C'est ce que je pensais."]
const DORMEURS := ["…", "Pas le temps.", "Il est tard. Il est toujours tard.", "Tu as sommeil ? C'est quoi, sommeil ?", "Je marche. Si je m'arrête, je pense.", "Avant, je fermais les yeux et il y avait des choses.", "Ne reste pas dans la lumière, ils te compteront."]
