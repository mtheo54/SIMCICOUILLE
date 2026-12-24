extends "base.gd"
# un seul écran à la fois : chaque écran ouvert, puis chaque touche d'écran, puis Échap jusqu'au retour au jeu
const E = {"menu": KEY_ESCAPE, "forge": KEY_TAB, "fiche": KEY_I, "journal": KEY_J}
var bon = 0
var faux = 0


func appui(k):
	for b in [true, false]:
		var e = InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
	await att(0.5)


func ouverts():
	return E.keys().filter(func(n): return m.get(n).visible) + (["dialogue"] if m.dialogue.visible else [])


func scenario():
	for a in E:
		for b in E:
			await appui(E[a])
			var un = ouverts()
			await appui(E[b])
			var deux = ouverts()
			var n = 0
			while not ouverts().is_empty() and n < 5:
				await appui(KEY_ESCAPE)
				n += 1
			var ok = un == [a] and deux.size() <= 1 and ouverts().is_empty() and not get_tree().paused
			if ok:
				bon += 1
				print("OK   %s puis %s" % [a, b])
			else:
				faux += 1
				print("FAUX %s puis %s : %s puis %s, fermé en %d, pause %s" % [a, b, un, deux, n, get_tree().paused])
	print("bilan ", bon, " bons, ", faux, " faux")
