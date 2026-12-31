// Discrete texels on the live sprite. No texture copies or additive quad.
uniform vec4 eye_hint = vec4(0.0);
vec3 warning_pixels(vec3 base, vec2 uv, vec2 px) {
 vec2 at = floor(uv / px);
 vec2 a = abs(at - eye_hint.xy);
 vec2 b = abs(at - eye_hint.zw);
 float d = min(a.x + a.y * 1.35, b.x + b.y * 1.35);
 if (eye_hint.z < 0.0) d = abs(a.x + a.y - 2.0) * 2.5;
 if (d > 3.0) return base;
 if (d > 2.0) return mix(base,vec3(0.0,0.27,0.12),0.66);
 return d < 0.5 ? vec3(0.56,3.6,0.87) : vec3(0.05,2.4,0.38);
}
