shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
 return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
 vec2 uv = UV;
 vec2 edge = abs(uv * 2.0 - 1.0);
 float rim = smoothstep(0.44, 1.02, max(edge.x, edge.y));
 vec2 tiles = uv * vec2(23.0, 15.0);
 vec2 cell = floor(tiles);
 vec2 offset = vec2(hash(cell), hash(cell + 9.0));
 vec2 fleck = fract(tiles) - 0.21 - 0.57 * offset;
 float powder = 1.0 - smoothstep(0.035, 0.09 + 0.15 * offset.y, length(fleck));
 // A patch of packed snow where the ball bursts against the hero.
 vec2 impact = (uv - vec2(338.0 / 1440.0, 469.0 / 900.0)) * vec2(1.6, 1.0);
 float angle = atan(impact.y, impact.x + 0.00001);
 float radius = 0.13 + 0.022*cos(5.0*angle) + 0.012*sin(9.0*angle);
 float splat = 1.0 - smoothstep(radius*0.45, radius, length(impact));
 float alpha = 0.27 + rim*0.40 + splat*0.49 + powder*(0.22 + rim*0.12);
 COLOR = vec4(0.90, 0.97, 1.0, min(alpha, 0.88) * strength);
}
