shader_type canvas_item;
// Mixes a flat colour over a drawing without changing its shape.
uniform vec4 tint : source_color = vec4(0.357, 0.29, 0.58, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, tint.rgb, amount);
}
