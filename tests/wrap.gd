extends Node
# длинная подпись в плашке без ширины не должна вставать столбиком
func _ready() -> void:
	var bad := 0
	for w: float in [0.0, 300.0]:
		var p := PanelContainer.new(); add_child(p); var v := VBoxContainer.new(); v.custom_minimum_size.x = w; p.add_child(v)
		var l := UI.wrap(UI.label("Сейчас отвечают другие. Цифры 1–8: эмоции", 17)); v.add_child(l); await get_tree().process_frame; await get_tree().process_frame
		if l.get_line_count() > 3 or (w > 0.0 and l.size.x > w + 1.0): bad += 1
		print("ширина ", w, " -> ", l.size.x, " строк ", l.get_line_count())
	print("ИТОГ ошибок ", bad); get_tree().quit(bad)
