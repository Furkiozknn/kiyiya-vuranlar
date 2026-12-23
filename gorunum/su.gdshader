shader_type canvas_item;
// Deniz ve dere: kıyı dalgası, köpük, su ağı ve akış burada oynar. Malzeme UV.x'ten okunur (orgu.gd).
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform float zaman = 0.0;
uniform vec4 sig : source_color;
uniform vec4 orta : source_color;
uniform vec4 deniz : source_color;
uniform vec4 derin : source_color;
uniform vec4 kopuk : source_color;
varying vec2 d;

void vertex() {
	d = VERTEX;
}

void fragment() {
	vec3 c;
	float a;
	if (UV.x > 72.0) {                          // dere
		float y = abs(UV.y);
		float boy = (UV.x - 80.0) * 140.0;
		float t = texture(doku, vec2(boy / 260.0 - zaman * 0.16, UV.y * 0.07)).b;
		c = mix(orta.rgb * 1.25, vec3(0.37, 0.72, 0.85), smoothstep(0.85, 0.35, y)) + t * 0.20;
		c = mix(c, kopuk.rgb, smoothstep(0.80, 0.90, y + t * 0.10) * 0.55);
		a = smoothstep(1.0, 0.95, y);
	} else {                                    // deniz: UV.y kıyıdan uzaklık
		float s = UV.y;
		vec4 t = texture(doku, d / 620.0 + vec2(zaman * 0.006, 0.0));
		float ag = min(texture(doku, d / 300.0 + vec2(zaman * 0.021, zaman * 0.013)).b, texture(doku, d / 410.0 - vec2(zaman * 0.017, -zaman * 0.011)).b);
		float w = (t.a - 0.5) * 34.0;
		c = mix(sig.rgb, orta.rgb, smoothstep(43.0, 48.0, s + w * 0.5));
		c = mix(c, deniz.rgb, smoothstep(107.0, 113.0, s + w));
		c = mix(c, derin.rgb, smoothstep(255.0, 263.0, s + w * 1.6));
		c += ag * mix(0.30, 0.07, smoothstep(0.0, 300.0, s)) * vec3(0.75, 1.0, 0.95);
		float uc = 5.0 * sin(zaman * 1.1 + d.x * 0.004) + w * 0.25;        // dalganın vardığı yer
		float ic = smoothstep(-1.2, 1.2, s - uc);
		c *= 1.0 - 0.22 * smoothstep(13.0, 1.0, s - uc);
		float kop = smoothstep(4.6, 2.2, abs(s - uc - 2.0 + t.r * 4.0 - 2.0));
		float g = 25.0 + 12.0 * sin(zaman * 0.7 + 1.0) + w * 0.35;
		kop = max(kop, smoothstep(2.6, 0.8, abs(s - g)) * smoothstep(0.35, 0.6, t.r + t.a * 0.25) * 0.55);
		c = mix(c, kopuk.rgb, kop * 0.85);
		float islak = smoothstep(-34.0, -6.0, s) * 0.30;                    // ıslak kum
		a = max(ic, max(islak, kop * 0.85));
		c = mix(vec3(0.42, 0.30, 0.22), c, clamp(max(ic, kop), 0.0, 1.0));
	}
	COLOR = vec4(c, a);
}
