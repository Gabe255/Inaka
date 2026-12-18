shader_type canvas_item;

// HD sheets have nine 96 px cells per row. Preserve the hands below
// the waistband, clipping only the legs behind the trouser layer.
void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	float column = floor(pixel.x / 96.0);
	float cut = column == 6.0 ? 75.0 : 65.0;
	if (mod(pixel.y,96.0) >= cut) {
		discard;
	}
}
