shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D frame : source_color, filter_nearest, repeat_disable;
uniform vec3 main_edge: source_color=vec3(1.,.51,.13);
uniform vec3 bounce: source_color=vec3(.31,.77,1.);
uniform vec3 response=vec3(1.);
uniform float reverse=1.;
uniform float signal_value=0.;
#include "res://flow53/eye_hint.gdshaderinc"
uniform float strength=1.;
uniform bool advanced_edges=true;
#include "res://equipment.gdshaderinc"
// Fragment transforms must retain their physical spin and original ice facets.
uniform bool ice_piece=false;
uniform vec2 ice_origin=vec2(0.);
void vertex(){
 if(!ice_piece){
 vec3 look=normalize(vec3(INV_VIEW_MATRIX[2].x,.0,INV_VIEW_MATRIX[2].z));
 vec3 right=vec3(look.z,.0,-look.x);
 float s=length(MODEL_MATRIX[1].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right*s,0.),vec4(.0,s,.0,.0),vec4(look*s,0.),MODEL_MATRIX[3]);
 }
}
float coverage(vec2 t, vec2 delta) {
 vec2 uv=t+delta;
 vec2 safe=step(vec2(.0),uv)*step(uv,vec2(1.));
 return texture(frame,uv).a*safe.x*safe.y;
}
void fragment(){
 vec4 texel=texture(frame,UV);
 vec2 px=1./vec2(textureSize(frame,0));
 float flame=0.;
 if(burning>0.) flame=plume(UV,px,texel.a,burning);
 if(texel.a<.5 && signal_value==0. && flame<.5)discard;
 float y=UV.y;
 vec2 L=vec2(px.x*reverse,0.);
 vec2 U=vec2(0.,-px.y);
 float top=1.-coverage(UV,U);
 float hot=1.-coverage(UV,-L);
 float cold=1.-coverage(UV,L);
 float inner=.44*top+.56*hot;
 vec3 rgb=texel.rgb;
 float val=dot(rgb,vec3(.23,.66,.11));
 vec3 base=rgb*response*vec3(.92,.9,.95)*(1.08-.36*y);
 float emb=.0;
 if(advanced_edges) {
  inner=1.-coverage(UV,U*2.-L*2.);
  emb=clamp(val-dot(texture(frame,UV+U-L).rgb,vec3(.23,.66,.11)),0.,1.);
 }
 vec3 rim=main_edge*(.48*hot+.51*top+.112*inner+emb*.32)+bounce*(.41*cold+val*.085);
 rim*=strength*(1.02-.68*y)*(.68+min(1.,val*3.));
 base+=max(.0,rgb.r-rgb.g*2.)*smoothstep(.42,.91,rgb.r)*vec3(.69,.035,.005);
 ALBEDO=base+rim;
 if(frost>0.) ALBEDO=iced(ALBEDO,floor(UV/px)+ice_origin,max(top,max(hot,cold)));
 if(burning>0.) {
  vec3 heat=firelight(texel.a<.5 ? vec3(0.) : ALBEDO,flame);
  ALBEDO=mix(ALBEDO,heat,signal_value!=0. ? .26 : (frost>0. ? .58 : 1.));
 }
 if(signal_value!=0.){
  float around=3.-((top+hot)+cold)+coverage(UV,-U);
  float near_edge=coverage(UV,L+U)+coverage(UV,L-U)+coverage(UV,-L+U)+coverage(UV,-L-U);
  vec3 glow=(signal_value>0.?vec3(2.35,1.48,.46):vec3(.58,1.7,2.62));
  float pulse=abs(signal_value);
  if(signal_value>1.5){
    glow=vec3(.18,2.7,.47);
    pulse=signal_value-2.;
    ALBEDO+=glow*(.21+.18*step(.5,val))*pulse;
  }
  if(texel.a<.5) {
    if(around+near_edge<.5)discard;
    ALBEDO=glow*pulse*(around>.5?1.42:.58);
  } else if (around<3.99) {
    ALBEDO+=glow*pulse*.63;
  }
 }
 if(eye_hint.x>0. && signal_value==0. && texel.a>=.5 && !ice_piece && frost<=0.) {
  ALBEDO=warning_pixels(ALBEDO,UV,px);
 }
}
