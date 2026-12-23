shader_type canvas_item;
// Ada zemini: malzeme UV.x'ten okunur (orgu.gd), dokunun kanalı ve gücü köşede seçilir; piksel başına tek doku okuması.
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
varying vec2 d;
varying vec4 renk;
varying vec4 guc;      // taban, kum, çimen, bulut
varying float sari;

void vertex() {
	int m = int(UV.x / 16.0);
	guc = vec4(1.0, 0.0, 0.0, 0.0);
	sari = 0.0;
	d = VERTEX / 380.0;
	if (m == 1) {
		guc = vec4(0.70, 0.52, 0.0, 0.10);
	} else if (m == 2) {
		d = VERTEX / 340.0;
		guc = vec4(0.62, 0.0, 0.76, 0.0);
		sari = 0.55;
	} else if (m == 4) {
		d = VERTEX / 420.0;
		guc = vec4(0.58, 0.44, 0.0, 0.24);
	}
	renk = COLOR;
}

void fragment() {
	vec4 t = texture(doku, d);
	vec3 c = renk.rgb * (guc.x + guc.y * t.r + guc.z * t.g + guc.w * t.a);
	COLOR = vec4(c * (vec3(1.0) + vec3(0.10, 0.03, -0.22) * t.a * sari), renk.a);
}
