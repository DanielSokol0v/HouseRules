extends SceneTree
# запуск проверки, которой нужны классы игры: -s tests/go.gd -- имя [доп]. Внутри: extends Node, func run()
func _init() -> void: go.call_deferred()
func go() -> void:
	await process_frame; if "backs" in OS.get_cmdline_user_args(): root.add_child(load("res://tests/backs.gd").new())
	var n: Node = load("res://tests/%s.gd" % OS.get_cmdline_user_args()[0]).new(); root.add_child(n); await n.run(); quit()
