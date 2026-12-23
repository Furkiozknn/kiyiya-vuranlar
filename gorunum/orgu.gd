extends "kayit.gd"
## Malzemeli zemin ağı (zemin.gdshader). UV.x = malzeme * 16 + boyuna konum (0..8), UV.y = malzemeye göre veri.

enum { DUZ, KUM, CIMEN, SU, KAYA, DERE }
var u := PackedVector2Array()
var _m := DUZ


func malzeme(m: int) -> void:
	_doldur()
	_m = m


func _doldur() -> void:
	var i := u.size()
	u.resize(v.size())
	while i < u.size():
		u[i] = Vector2(_m * 16.0 + 4.0, 0.0)
		i += 1


## İki çizgi arasında şerit; a ve b eşit uzunlukta, ua / ub köşe UV'leri.
func serit(a: PackedVector2Array, b: PackedVector2Array, ua: PackedVector2Array, ub: PackedVector2Array, renk := Color.WHITE) -> void:
	_doldur()
	for i in a.size() - 1:
		v.append_array(PackedVector2Array([a[i], a[i + 1], b[i + 1], a[i], b[i + 1], b[i]]))
		u.append_array(PackedVector2Array([ua[i], ua[i + 1], ub[i + 1], ua[i], ub[i + 1], ub[i]]))
		for k in 6:
			r.append(renk)


func ag() -> ArrayMesh:
	_doldur()
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = r
	a[Mesh.ARRAY_TEX_UV] = u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
