shader_type canvas_item;
render_mode unshaded;
uniform sampler2D capture:hint_screen_texture,filter_linear,repeat_disable;
uniform vec3 lift=vec3(.007,.017,.041);
uniform vec3 blue=vec3(.66,.93,1.16);
uniform float shimmer55=0.;
uniform float chroma=1.05;
uniform float hdr_peak=1.0;
uniform vec3 hdr_curve=vec3(1.);
void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 c=texture(capture,uv).rgb;
 // Restrict thermal displacement to hot, saturated pixels and the air above.
 // A fixed two-pixel grid prevents subpixel swim on the sprite outlines.
 if(shimmer55>.01 && uv.y>.28 && abs(uv.x-.5)+abs(uv.y-.5)>.102){
  vec2 q=floor(FRAGCOORD.xy*.5);
  vec3 heat=texture(capture,uv+vec2(0.,SCREEN_PIXEL_SIZE.y*13.)).rgb;
  float hot=smoothstep(.35,.9,heat.r-max(heat.b,heat.g*.75));
  float wave=floor(1.5*sin(q.y*.31+floor(TIME*24.)*.53+q.x*.077)+.5);
  float mask=hot*shimmer55*step(c.g,c.r);
  vec3 air=texture(capture,uv+vec2(wave,0.)*SCREEN_PIXEL_SIZE*1.6).rgb;
  c=mix(c,air,mask*.73);
 }
 vec2 v=(uv-.5)*vec2(1.08,1.12);
 float shade=smoothstep(.065,.605,dot(v,v));
 if(hdr_peak>1.001){
  // HDR 2D reads linear scene values. Anchor diffuse white, retain hue
  // with a shared RGB scale and roll bright sources toward the real peak.
  vec3 scene=max(c,vec3(0.));
  float l=dot(scene,vec3(.2126,.7152,.0722));
  float mid=smoothstep(.008,.37,l);
  vec3 linear=scene*mix(blue,vec3(1.06,1.01,.966),mid);
  linear*=mix(hdr_curve.x,1.,mid)*(1.-.57*shade);
  float peak=max(linear.r,max(linear.g,linear.b));
  float range_extra=(hdr_peak-1.)*hdr_curve.y;
  if(peak>1.){
   float x=(peak-1.)*hdr_curve.z;
   float mapped=1.+range_extra*x/(range_extra+x);
   linear*=mapped/peak;
  }
  COLOR=vec4(linear,1.);
 }else{
 float luma=dot(c,vec3(.27,.62,.11));
 vec3 hi=c*vec3(1.06,1.01,.966);
 vec3 lo=max(vec3(.0),c-vec3(.040,.029,.027))*blue;
 vec3 image=mix(lo,hi,smoothstep(.08,.58,luma))+lift*(1.-smoothstep(.14,.55,luma));
 float value=dot(image,vec3(.24,.65,.11));
 image=mix(vec3(value),image,chroma);
 float d=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
 image=image*(1.-.57*shade)+vec3(d-.5)*.009;
  COLOR=vec4(clamp(image,vec3(0.),vec3(1.)),1.);
 }
}
