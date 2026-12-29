shader_type canvas_item;

// One picture of the sheet of the dolphin of the loading screen (LoadingCover):
// `frame` counts along the rows of the sheet.

uniform float frame = 0.0;
uniform vec2 cells = vec2(6.0, 8.0);

void vertex() {
	UV = (vec2(mod(frame, cells.x), floor(frame / cells.x)) + UV) / cells;
}
