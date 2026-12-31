shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
#include "res://noise.gdshaderinc"
uniform sampler2D view_color:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D depth_tex:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 glint:source_color=vec3(.2,.65,.92);
uniform float power=1.;
uniform float coverage=.4;
uniform float ripple=.0;
varying vec3 world_point;
void vertex(){
 world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 // Evaluate irregular films of water on the grid of the pavement.
 vec2 p=floor(world_point.xz*44.)/44.;
 float grit=hash2(p);
 float wet=cells(p*vec2(.76,1.08))*.49+cells(p*vec2(1.7,5.5))*.28+cells(p*vec2(4.,14.))*.14+grit*.09;
 float pool=smoothstep(coverage-.08,coverage+.06,wet);
 if(pool<.014)discard;
 vec2 bump=vec2(cells(p*vec2(9.,24.)),cells(p*vec2(4.,17.)))-.5;
 bump+=vec2(.1,.24)*sin(11.*p.y+TIME*2.7+12.*p.x)*ripple;
 vec3 normal=normalize(vec3(bump.x*.043,1.,bump.y*.037));
 vec3 ray=world_point-CAMERA_POSITION_WORLD;
 vec3 r=reflect(ray*inversesqrt(max(1e-10,dot(ray,ray))),normal);
 vec3 rv=mat3(VIEW_MATRIX)*r;
 float near_d=-VERTEX.z;
 vec3 reflected=vec3(0.);
 float step_size=.11+.06*near_d;
 float len=.24+step_size*grit;
 // Depth-tested reflection of the opaque world, including animated actors.
 for(int i=0;i<15;i++){
  len+=step_size;
  step_size*=1.195;
  vec3 hit=VERTEX+rv*len;
  vec4 q=PROJECTION_MATRIX*vec4(hit,1.);
  if(q.w<.04)break;
  vec2 uv=q.xy/q.w*.5+.5;
  if(uv.x<.002||uv.x>.998||uv.y<.006||uv.y>.995)break;
  float z=textureLod(depth_tex,uv,0.).x;
  vec4 vs=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
  if(abs(vs.w)<1e-6)continue;
  float gap=vs.z/vs.w-hit.z;
  if(gap>0.0 && gap<.19+step_size*1.72){
   vec3 read=textureLod(view_color,uv,0.).rgb;
   float border=smoothstep(.0,.068,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
   reflected=read*border;
   break;
  }
 }
 float fac=.14+.74*pow(1.-clamp(r.y,0.,1.),2.6);
 float flow=.48+.68*grit;
 ALBEDO=(min(reflected,vec3(2.4))+.024*glint)*power;
 ALPHA=clamp(fac*pool*flow,0.,.78);
}
