shader_type canvas_item;

// These six source illustrations have a pale paper backdrop.
// Editable material; original PNG files stay intact.
uniform float paper_threshold : hint_range(0.7, 1.0) = 0.86;
uniform float feather : hint_range(0.001, 0.12) = 0.012;
uniform bool remove_paper = true;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	if (remove_paper) {
		float pale = min(pixel.r, min(pixel.g, pixel.b));
		pixel.a *= 1.0 - smoothstep(paper_threshold - feather, paper_threshold + feather, pale);
	}
	COLOR = pixel * tint;
}
