shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
// Each live blade sample owns a narrow section of a single pixel lattice.
// A wall erases only its samples. The tongues trail the bright leading edge.
void fragment(){
 vec2 uv=floor(vec2(UV.x*12.,UV.y*20.));
 float n=fract(sin(uv.x*3.71+floor(TIME*19.)*2.7)*679.);
 float v=abs(uv.y-10.+floor(n*3.)-1.);
 float core=1.-smoothstep(0.,2.8,v);
 float outer=1.-smoothstep(1.,5.+n*5.,v);
 ALBEDO=mix(vec3(.92,.053,.008),vec3(1.,.79,.36),core);
 EMISSION=ALBEDO*(.45+core*.95);
 ALPHA=outer*(.46+.5*core);
}
