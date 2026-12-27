class_name Outfit
# форма двух сторон: части на костях зверя. Орден: сталь и синее. Гильдия: кожа и тёмно-красное
const COL := [Color("a81c2c"), Color("2f6ad8")]
static func wear(r: GunRig, a: Animal, side: int, look: int) -> void:
	var arm := 0 if side == 0 else 2 - look % 2
	for q: Array in [["dchest", Animal.SPINE], ["dskirt", Animal.HIPS], ["dpaull", Animal.ARML], ["dpaulr", Animal.ARMR], ["dbracl", Animal.FOREL], ["dbracr", Animal.FORER]]: put(r, a, "c_%s%d" % [q[0], arm], q[1])
	r.armor = arm
static func put(r: GunRig, a: Animal, n: String, bone: int) -> Node3D: var ba := BoneAttachment3D.new(); a.skel.add_child(ba); ba.bone_name = a.skel.get_bone_name(bone); var o := Kit.kart(n); o.position = -a.skel.get_bone_global_rest(bone).origin; ba.add_child(o); r._parts.append(ba); return o
static func shade(n: Node, only: bool) -> void:   # своё оружие в чужих глазах тень, в своих рисуют лапы
	if n is GeometryInstance3D: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children(): shade(c, only)
