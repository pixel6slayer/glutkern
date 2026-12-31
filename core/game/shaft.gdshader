shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://noise.gdshaderinc"
uniform vec3 tint:source_color;
uniform float gain=1.;
uniform float spread=.14;
uniform float broken=0.;
uniform sampler2D depth_map:hint_depth_texture,repeat_disable,filter_nearest;
void vertex(){
 vec3 direction=normalize(MODEL_MATRIX[1].xyz);
 // Looking exactly along the shaft collapses it instead of normalizing a zero vector.
 vec3 side=cross(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz,direction);
 vec3 x=side*inversesqrt(max(dot(side,side),1e-10));
 vec3 base=MODEL_MATRIX[3].xyz+VERTEX.y*direction;
 vec3 world=base+VERTEX.x*x*mix(spread,1.,UV.y);
 VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
}
void fragment(){
 // Edge pixels may interpolate outside the quad. Never feed an extrapolated
 // negative base to a fractional power, even where alpha should be zero.
 vec2 uv=clamp(UV,vec2(0.),vec2(1.));
 float d=textureLod(depth_map,SCREEN_UV,0.).x;
 vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
 float edge=clamp((-v.z/max(v.w,1e-6)+VERTEX.z)*1.3,0.,1.);
 float weight=edge*smoothstep(.3,2.,-VERTEX.z);
 ALBEDO=tint*gain;
 ALPHA=0.;
 if(weight>0. && uv.y<1.){
  float x=abs(uv.x*2.-1.);
  float aperture=pow(max(0.,1.-smoothstep(.0,1.,x)),1.85);
  float fade=pow(max(0.,1.-uv.y),1.42)*smoothstep(.0,.034,uv.y);
  float filtered=1.;
  if(broken>0.){
   float stripes=.65+.35*sin(uv.x*26.+.7*sin(uv.y));
   filtered=mix(1.,.17+stripes*stripes,broken);
  }
  float veil=cells(vec2(uv.x*5.-TIME*.21,uv.y*3.+TIME*.28));
  ALPHA=aperture*fade*weight*filtered*(.56+.61*veil);
 }
}
