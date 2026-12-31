shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 tint:source_color;
uniform float height=9.;
uniform bool rain=false;
uniform bool soot=false;
varying float strength;
void vertex(){
 float s=INSTANCE_CUSTOM.x;
 float u=INSTANCE_CUSTOM.y;
 vec3 p=MODEL_MATRIX[3].xyz;
 float t=TIME*(.61+u*.88);
 p.y=mod(p.y+t*(rain?-9.2:(soot?1.27:.37)),height);
 p.x+=sin(s*75.+p.z*.12+t*.9)*.74;
 p.z+=cos(t*.84+s*20.)*.42;
 vec2 sz=(rain?vec2(.007,.16):vec2(.018,.021))*(.36+1.12*s);
 vec2 card=VERTEX.xy*sz;
 card.x+=card.y*(rain?.16:.26*sin(t*4.));
 POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.)+vec4(card,.0,.0));
 strength=(.61+.39*sin(s*45.+t*3.))*s*(rain?.29:.86);
 strength*=smoothstep(.0,.54,p.y)*smoothstep(1.45,3.,length(p-CAMERA_POSITION_WORLD));
}
void fragment(){
 ALBEDO=tint*(rain?1.:2.6);
 ALPHA=strength;
}
