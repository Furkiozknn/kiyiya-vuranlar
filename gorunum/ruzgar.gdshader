shader_type canvas_item;
// Yaprakların rüzgârda salınması: UV, köşenin salınımın ucunda ne kadar kaydığıdır (duzen.gd). UV'si olmayan çizim yerinde durur.
uniform float zaman = 0.0;
void vertex() {
	VERTEX += UV * sin(zaman * 1.15 + VERTEX.x * 0.006 + VERTEX.y * 0.004);
}
