shader_type canvas_item;
// Makes the constellation's dotted line crawl along.

void fragment() {
	COLOR = texture(TEXTURE, vec2(UV.x + TIME * 0.44, UV.y));
}
