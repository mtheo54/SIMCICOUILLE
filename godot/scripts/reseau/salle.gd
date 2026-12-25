class_name Salle
extends Node
## La galerie des boss à plusieurs. L'hôte choisit et lance ; chacun bâtit la même arène et le même boss chez lui, sous un numéro
## convenu. L'ordinateur de l'hôte dirige le boss (Reseau, zone SALLE) ; les coups reçus se jugent chez celui qui les reçoit.
## Le combat commence quand tout le monde est là et que quelqu'un sort du cercle. Tombé, on se relève à l'entrée au bout de
## A_TERRE secondes ; si tous sont à terre en même temps, on reprend au début de la partie où l'on était.

const DELAI := 40.0                      # au-delà, on n'attend plus un retardataire
const A_TERRE := 9.0
const NUMERO := 700000000                # numéros réservés à ces boss, loin de ceux des monstres

var essai := 0
var phase := 0                           # où reprendre, décidé par l'hôte
var en_reprise := false                  # on remet tout en place : ce n'est pas une chute
var terre := {}                          # id -> vrai : ceux qui sont tombés
var _reglage := {}
var _prets := {}
var _depuis := 0.0                       # depuis le lancement
var _go := false                         # chez l'hôte : un invité est sorti du cercle
var _demande := false                    # chez l'invité : on l'a déjà dit
var _moi_t := 0.0                        # depuis notre chute
var _tous_t := 0.0                       # depuis que tout le monde est à terre
var _attend := false                     # relevé, à l'entrée, en attendant de pouvoir y retourner


func _dedans() -> Arene:
	return Arene.dedans if Reseau.actif and Partie.galerie and Arene.dedans and Arene.dedans.zone_reseau() == Reseau.SALLE else null


func nombre() -> int:
	return int(_reglage.get("joueurs", 1)) if Reseau.actif and Partie.galerie else 1


# ---------------------------------------------------------------- lancer, fermer

func lancer(r: Dictionary) -> void:
	if not Reseau.hote or not Partie.galerie:
		return
	r = r.duplicate()
	r.joueurs = Reseau.joueurs.size()
	_ouvrir.rpc(r, essai + 1)


@rpc("authority", "call_local", "reliable")
func _ouvrir(r: Dictionary, n: int) -> void:
	if not Partie.galerie or Reseau.monde == null or not r.get("id", "") in Galerie.LISTE or r.id in Galerie.SEUL:
		return
	var g: Galerie = Reseau.monde.galerie
	r.niveau = clampi(int(r.get("niveau", 1)), Galerie.NIVEAUX[0], Galerie.NIVEAUX[1])
	r.phase = clampi(int(r.get("phase", 0)), 0, Galerie.parties(r.id).size() - 1)
	r.difficulte = clampi(int(r.get("difficulte", 1)), 0, 3)
	r.joueurs = clampi(int(r.get("joueurs", 1)), 1, Reseau.PLACES)
	essai = n
	_reglage = r
	_prets.clear()
	_remettre()
	_depuis = 0.0
	var t := 0.0
	while g.occupe and t < 10.0:            # on sort encore du combat précédent
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	if essai != n or not Reseau.actif or not is_instance_valid(g):
		return
	await g.jouer(r)
	if essai == n and _dedans():
		_pret.rpc()


@rpc("any_peer", "call_local", "reliable")
func _pret() -> void:
	_prets[_qui()] = true


func _qui() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else Reseau.moi


func _remettre() -> void:
	terre.clear()
	_go = false
	_demande = false
	_tous_t = 0.0
	if _attend:
		_attend = false
		Reseau.monde.heros.fige = false


## Le combat de l'hôte est fini : celui des autres aussi
func fermer() -> void:
	if Reseau.actif and Reseau.hote:
		_fermer.rpc()


@rpc("authority", "call_remote", "reliable")
func _fermer() -> void:
	var a := _dedans()
	if a and a.etat != "gagne" and not a.monde.envers.occupe:
		_remettre()
		a.sortir()


## Reprises plus fortes à plusieurs : comme les boss du monde
func inscrire(b: Boss) -> void:
	b.pv_max = round(b.pv_max * (1.0 + 0.6 * (nombre() - 1)))
	b.pv = b.pv_max
	Reseau._inscrire(b, NUMERO + essai)


# ---------------------------------------------------------------- le départ

## Le héros est sorti du cercle : le combat peut-il commencer ? Chez l'invité, c'est l'hôte qui le dira.
func commence(dehors: bool) -> bool:
	if not tous_la():
		return false
	if Reseau.hote:
		return dehors or _go
	if dehors and not _demande:
		_demande = true
		_sorti.rpc_id(1, essai)
	return false


@rpc("any_peer", "call_remote", "reliable")
func _sorti(n: int) -> void:
	if Reseau.hote and n == essai:
		_go = true


func tous_la() -> bool:
	return _depuis > DELAI or Reseau.joueurs.keys().all(func(i: int) -> bool: return _prets.has(i))


func attente() -> String:
	return "ON ATTEND LES AUTRES   %d / %d" % [Reseau.joueurs.keys().filter(func(i: int) -> bool: return _prets.has(i)).size(), Reseau.joueurs.size()]


# ---------------------------------------------------------------- tomber, se relever

## Notre héros vient de tomber
func je_tombe() -> void:
	if _dedans() and _dedans().etat == "combat":
		_moi_t = 0.0
		_terre.rpc(true)


@rpc("any_peer", "call_local", "reliable")
func _terre(oui: bool) -> void:
	if oui:
		terre[_qui()] = true
	else:
		terre.erase(_qui())


## L'animation de sa chute est finie : il attend à l'entrée. Vrai si l'on s'occupe de lui (Arene.recommencer ne fait rien d'autre)
func releve(a: Arene) -> bool:
	if a != _dedans() or en_reprise:
		return false
	a._placer()
	if terre.has(Reseau.moi):
		_attend = true
		a.heros.fige = true
	return true


func _process(dt: float) -> void:
	_depuis += dt
	_moi_t += dt
	var a := _dedans()
	if a == null:
		_attend = false
		return
	if _attend:
		a.monde.combat._invuln = 1.0
		a.monde.interface.invite = "TU TE RELÈVES DANS %d" % maxi(ceili(A_TERRE - _moi_t), 1)
		if _moi_t >= A_TERRE:
			_attend = false
			a.heros.fige = false
			a.monde.interface.invite = ""
			a.monde.combat._invuln = 2.0
			_terre.rpc(false)
	if not Reseau.hote or a.etat != "combat" or not is_instance_valid(a.boss) or a.boss.mort:
		return
	var la := Reseau.joueurs.keys().filter(func(i: int) -> bool: return Reseau.joueurs[i].zone == Reseau.SALLE)
	if not la.is_empty() and la.all(func(i: int) -> bool: return terre.has(i)):
		_tous_t += dt
		if _tous_t > 2.6:
			_tous_t = 0.0
			_reprendre.rpc(essai + 1, maxi(a._phase() if int(Qualite.o.difficulte) < 3 else 0, Galerie.phase()))
	else:
		_tous_t = 0.0


@rpc("authority", "call_local", "reliable")
func _reprendre(n: int, ph: int) -> void:
	var a := _dedans()
	essai = n
	phase = ph
	_remettre()
	if a == null or a.etat == "gagne":
		return
	en_reprise = true
	Reseau.en_silence(func() -> void:
		var m: Mort = a.monde.combat.mort
		if m:
			m.passer()                       # il se relève tout de suite, et l'arène se remet en place avec lui
		else:
			a.recommencer())
	en_reprise = false
	a.monde.ecran.message("Tout le monde est tombé. On reprend !", Color(1.0, 0.8, 0.5))
