class_name Salon
extends Node
## Le salon Steam : ouvrir son monde aux amis, les inviter, rejoindre le leur. Passe par le module GodotSteam, installé à part
## (tools/import_steam.py) ; sans lui, ou sans Steam ouvert, « pret » reste faux et le jeu en ligne garde les adresses IP.
##
## Numéro de jeu : 480 est le jeu d'essai public de Valve (Steam affiche « Spacewar »). Le jour où Onirique a le sien,
## le mettre ici : c'est tout ce qu'il y a à changer.

const APPLI := 480
const CLE := "onirique"                   # marque nos salons parmi ceux des autres jeux d'essai

var pret := false
var steam: Object
var numero := 0                           # salon où l'on se trouve
var invitation := {}                      # la dernière reçue : {nom, salon}
var raison := ""                          # pourquoi Steam n'est pas là, en clair


## Steam n'est réveillé que lorsqu'on ouvre l'écran « En ligne » : tes amis ne te voient pas « en jeu » avant
func reveiller() -> bool:
	if pret:
		return true
	if OS.has_environment("ONIRIQUE_ESSAI"):
		raison = "Essai automatique : pas de Steam."
		return false
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		raison = "Le module Steam n'est pas installé."
		return false
	steam = Engine.get_singleton("Steam")
	if not steam.isSteamRunning():
		raison = "Ouvre Steam, puis reviens ici."
		return false
	var r: Dictionary = steam.steamInitEx(APPLI, true)
	if int(r.get("status", 1)) != 0:
		raison = "Steam ne répond pas : %s" % r.get("verbal", "")
		return false
	steam.initRelayNetworkAccess()
	steam.lobby_created.connect(_cree)
	steam.lobby_joined.connect(_rejoint)
	steam.lobby_invite.connect(_invite)
	steam.join_requested.connect(func(salon_id: int, _ami: int): rejoindre(salon_id))
	steam.lobby_data_update.connect(func(_ok, _s, _m): Reseau.change.emit())
	pret = true
	raison = ""
	return true


func nom() -> String:
	return steam.getPersonaName() if pret else ""


# ---------------------------------------------------------------- héberger

func ouvrir() -> void:
	if not reveiller():
		Reseau.etat = ""
		Reseau.echec.emit(raison)
		return
	steam.createLobby(1, Reseau.PLACES)       # 1 : visible des amis seulement


func _cree(resultat: int, salon_id: int) -> void:
	if resultat != 1:
		Reseau.etat = ""
		Reseau.echec.emit("Steam n'a pas pu ouvrir le salon.")
		return
	numero = salon_id
	steam.setLobbyData(salon_id, CLE, str(Reseau.VERSION))
	steam.setLobbyJoinable(salon_id, true)
	var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	p.set_server_relay(true)
	if p.host_with_lobby(salon_id) != OK:
		fermer()
		Reseau.etat = ""
		Reseau.echec.emit("Steam n'a pas pu ouvrir le monde.")
		return
	Reseau.ouvert(p)


func fermer() -> void:
	quitter()


func quitter() -> void:
	if pret and numero != 0:
		steam.leaveLobby(numero)
	numero = 0


# ---------------------------------------------------------------- rejoindre

func rejoindre(salon_id: int) -> void:
	if Reseau.actif or not reveiller():
		return
	invitation = {}
	Reseau.etat = "Connexion…"
	Reseau.change.emit()
	steam.joinLobby(salon_id)


func _rejoint(salon_id: int, _droits: int, _ferme: bool, reponse: int) -> void:
	if Reseau.hote or numero == salon_id:
		return                                # l'hôte entre aussi dans son propre salon
	if reponse != 1:
		Reseau.etat = ""
		Reseau.echec.emit("Ce monde est fermé ou complet.")
		return
	numero = salon_id
	if steam.getLobbyData(salon_id, CLE) == "":
		quitter()
		Reseau.etat = ""
		Reseau.echec.emit("Cet ami joue à un autre jeu.")
		return
	var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	p.set_server_relay(true)
	if p.connect_to_lobby(salon_id) != OK:
		quitter()
		Reseau.etat = ""
		Reseau.echec.emit("Impossible de rejoindre ce monde.")
		return
	Reseau.rejoindre(p)


func _invite(ami: int, salon_id: int, _jeu: int) -> void:
	invitation = {"nom": steam.getFriendPersonaName(ami), "salon": salon_id}
	if Reseau.monde and is_instance_valid(Reseau.monde):
		Reseau.monde.ecran.message("%s t'invite dans son monde : pause, puis EN LIGNE" % invitation.nom, Reseau.COULEURS[1])
	Reseau.change.emit()


# ---------------------------------------------------------------- amis

## Amis connectés : [{id, nom, salon}] ; salon = 0 s'il n'a pas de monde ouvert. Ceux qui en ont un d'abord.
func amis() -> Array:
	var l := []
	if not pret:
		return l
	for i in steam.getFriendCount(4):         # 4 : les vrais amis
		var id: int = steam.getFriendByIndex(i, 4)
		if steam.getFriendPersonaState(id) == 0:
			continue
		var jeu: Dictionary = steam.getFriendGamePlayed(id)
		var s := 0
		if int(jeu.get("id", 0)) == APPLI and jeu.get("lobby", 0) is int:
			s = jeu.lobby
			if s != 0 and steam.getLobbyData(s, CLE) == "":
				steam.requestLobbyData(s)     # la réponse arrive par lobby_data_update
				s = 0
		l.append({"id": id, "nom": steam.getFriendPersonaName(id), "salon": s})
	l.sort_custom(func(a, b): return a.nom.naturalnocasecmp_to(b.nom) < 0 if (a.salon != 0) == (b.salon != 0) else a.salon != 0)
	return l


func inviter(ami: int) -> bool:
	return pret and numero != 0 and steam.inviteUserToLobby(numero, ami)
