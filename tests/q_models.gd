extends Node
func run() -> void:   # у каждой вещи и карты есть модель?
	var L := []
	for k: String in Tale.ITEMS: L.append(["вещь " + k, Tale.ITEMS[k].m])
	for c: Array in Tale.CARDS: L.append(["карта " + c[0], c[3]])
	for q: Array in L:
		var n := QuestUI.Pict.mesh_name(q[1]); if not ResourceLoader.exists("res://art/%s.res" % (n.substr(2) if n.begins_with("c_i_") else n)): print("НЕТ МОДЕЛИ ", q)
	print("готово")
