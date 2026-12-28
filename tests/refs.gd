extends Node
static func r(d: Dictionary, k: Variant) -> int: return (d[k] as RefCounted).get_reference_count()
func mk(d: Dictionary) -> Material: var m := ShaderMaterial.new(); d["n"] = m; return m
func run() -> void:
	var p := {0: RefCounted.new()}; var d := {"a": ShaderMaterial.new()}; mk(d); var s := StandardMaterial3D.new(); d["s"] = s; s = null
	print("РЕФ probe ", r(p, 0), " a ", r(d, "a"), " n ", r(d, "n"), " s ", r(d, "s"), " weak ", (func() -> bool: var w: WeakRef = weakref(d["a"]); d.erase("a"); return w.get_ref() == null).call())
	var m := Kit.tact_mat("wood"); m = null; print("РЕФ tact ", r(Kit._m, "wood@t"), " всего ", Kit._m.size()); Warm._sweep(); print("РЕФ после ", Kit._m.size())
	get_tree().quit()
