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
	COLOR = vec4(renk.rgb, a);
}
"

var perde := ColorRect.new()
var yagmur := Node2D.new()
var malzeme := ShaderMaterial.new()
var yagmur_siddet := 0.0
var _damlalar: Array = []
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
	yagmur.draw.connect(_yagmur_ciz)
	add_child(yagmur)
	for i in 140:
		_damlalar.append(Vector2(randf() * 1600.0, randf() * 900.0))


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
	if yagmur_siddet > 0.02:
		for i in _damlalar.size():
			var d: Vector2 = _damlalar[i]
			d += Vector2(-220, 900) * dt * (0.8 + (i % 5) * 0.1)
			if d.y > boyut.y + 20 or d.x < -40:
				d = Vector2(randf() * (boyut.x + 300), -20)
			_damlalar[i] = d
	yagmur.queue_redraw()


func _yagmur_ciz() -> void:
	if yagmur_siddet <= 0.02:
		return
	var n := int(_damlalar.size() * clampf(yagmur_siddet, 0.0, 1.0))
	var renk := Color(0.85, 0.9, 1.0, 0.35 * yagmur_siddet)
	for i in n:
		var d: Vector2 = _damlalar[i]
		yagmur.draw_line(d, d + Vector2(-5, 18), renk, 1.5)
	if yagmur_siddet > 1.2:
		yagmur.draw_rect(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size), Color(0.1, 0.12, 0.2, 0.12 * (yagmur_siddet - 1.0)))
