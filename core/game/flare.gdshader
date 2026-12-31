shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec3 tint:source_color;
uniform float gain=1.;
uniform float seed=1.;
uniform float fire=.0;
uniform float anamorphic=.0;
void vertex(){
 MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float pulse=1.+fire*(.107*sin(seed+TIME*9.)+.078*sin(TIME*24.+seed)+.12*sin(TIME*13.-seed));
 float halo=exp(-r*4.74)+exp(-r*12.)*.82;
 float glow=halo+anamorphic*exp(-abs(p.y)*75.)*(1.-abs(p.x))*.67;
 ALBEDO=tint*gain*pulse;
 ALPHA=glow*(1.-smoothstep(.68,1.,r))*smoothstep(.54,2.4,-VERTEX.z);
}
