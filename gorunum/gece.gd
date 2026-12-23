extends CanvasLayer
## Gece karanlığı (ışık delikli tam ekran katman) ve yağmur. Işıklar: yanan ateşler, meşaleler,
## oyuncunun çevresinde küçük bir görüş alanı.

const KOD := "
shader_type canvas_item;
uniform vec4 renk : source_color = vec4(0.08, 0.1, 0.23, 1.0);
uniform float koyu = 0.0;
uniform vec2 boyut = vec2(1280.0, 720.0);
uniform int adet = 0;
uniform vec3 isik[12];
void fragment() {
	vec2 p = UV * boyut;
	float acik = 0.0;
	for (int i = 0; i < 12; i++) {
		if (i >= adet) break;
		float d = distance(p, isik[i].xy);
		acik = max(acik, 1.0 - smoothstep(isik[i].z * 0.35, isik[i].z, d));
	}
	float a = koyu * (1.0 - acik * 0.92);
	// Işığın çevresi sıcak: ateşin turuncusu karanlığa karışır; akşam alacası mora çalar.
	vec3 c = mix(mix(vec3(0.42, 0.16, 0.20), renk.rgb, smoothstep(0.0, 0.5, koyu)), vec3(1.0, 0.50, 0.16), acik * 0.85);
	COLOR = vec4(c, max(a, koyu * 0.24 * acik * (1.6 - acik)));
}
"

var perde := ColorRect.new()
var yagmur := Node2D.new()
var malzeme := ShaderMaterial.new()
var yagmur_siddet := 0.0
const YAGMUR_KOD := "
shader_type canvas_item;
uniform vec2 boyut = vec2(1280.0, 720.0);
uniform float zaman = 0.0;
uniform float siddet = 0.0;
varying float a;
float karma(float i) { return fract(abs(sin(i * 12.9898) * 43758.5453)); }
void vertex() {
	float h = 0.8 + 0.4 * karma(UV.y + 7.0);
	vec2 g = boyut + vec2(60.0, 40.0);
	vec2 p = mod(vec2(karma(UV.y + 1.0), karma(UV.y * 1.7 + 2.0)) * g + vec2(-220.0, 900.0) * zaman * h, g) - vec2(30.0, 30.0);
	VERTEX = p + vec2(-5.0, 18.0) * h * VERTEX.y + vec2(1.5 * VERTEX.x, 0.0);
	a = UV.y < 140.0 * min(siddet, 1.0) ? 0.4 * siddet * h : 0.0;
}
void fragment() { COLOR = vec4(0.85, 0.9, 1.0, a); }
"
var _yagmur_ag: ArrayMesh
var _yagmur_m := ShaderMaterial.new()
var _firtina := ColorRect.new()
var _zaman := 0.0


func _ready() -> void:
	layer = 5
	var s := Shader.new()
	s.code = KOD
	malzeme.shader = s
	perde.material = malzeme
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	var ys := Shader.new()
	ys.code = YAGMUR_KOD
	_yagmur_m.shader = ys
	yagmur.material = _yagmur_m
	var v := PackedVector2Array()
	var u := PackedVector2Array()
	for i in 140:
		for q: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
			v.append(q)
			u.append(Vector2(0, i))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	_yagmur_ag = ArrayMesh.new()
	_yagmur_ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_yagmur_ag.custom_aabb = AABB(Vector3(-1e4, -1e4, -1), Vector3(2e4, 2e4, 2))
	yagmur.draw.connect(func() -> void: yagmur.draw_mesh(_yagmur_ag, null))
	add_child(yagmur)
	_firtina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_firtina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_firtina)


## isiklar: [Vector3(ekran_x, ekran_y, yarıçap)]
func guncelle(koyu: float, isiklar: Array, siddet: float, dt: float) -> void:
	var boyut := get_viewport().get_visible_rect().size
	malzeme.set_shader_parameter("koyu", koyu)
	malzeme.set_shader_parameter("boyut", boyut)
	var dizi := PackedVector3Array()
	for i in mini(12, isiklar.size()):
		dizi.append(isiklar[i])
	while dizi.size() < 12:
		dizi.append(Vector3(-9999, -9999, 1))
	malzeme.set_shader_parameter("isik", dizi)
	malzeme.set_shader_parameter("adet", mini(12, isiklar.size()))
	perde.visible = koyu > 0.01
	yagmur_siddet = lerpf(yagmur_siddet, siddet, minf(1.0, dt * 1.5))
	_zaman += dt
	yagmur.visible = yagmur_siddet > 0.02
	_yagmur_m.set_shader_parameter("boyut", boyut)
	_yagmur_m.set_shader_parameter("zaman", _zaman)
	_yagmur_m.set_shader_parameter("siddet", yagmur_siddet)
	_firtina.visible = yagmur_siddet > 1.2
	_firtina.color = Color(0.1, 0.12, 0.2, 0.12 * (yagmur_siddet - 1.0))
