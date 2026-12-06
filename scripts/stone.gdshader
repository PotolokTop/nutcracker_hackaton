shader_type canvas_item;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
 vec4 original = COLOR;
 float light = dot(original.rgb, vec3(0.299, 0.587, 0.114));
 float ripple = 0.025*sin(UV.x*26.0)+0.012*sin(UV.x*71.0+UV.y*14.0);
 float edge = UV.y + ripple - mix(1.09,-0.10,amount);
 float frozen = smoothstep(-0.025,0.025,edge);
 float rim = 1.0-smoothstep(0.0,0.049,abs(edge));
 float facet = smoothstep(0.76,0.83,fract(UV.y*3.1+UV.x*1.8));
 vec3 ice = mix(vec3(0.075,0.17,0.29),vec3(0.75,0.92,1.0),light);
 ice += facet*vec3(0.06,0.08,0.09);
 COLOR = vec4(mix(mix(original.rgb,ice,frozen),vec3(0.84,0.98,1.0),rim*0.9),original.a);
}
