shader_type canvas_item;
// Sample the teeth of the approved left-hand plate in polar coordinates.
// The handle, arm, fasteners and the overlapping wrist remain stationary.
uniform float phase=0.;
uniform float bite=0.;
uniform vec3 hot:source_color=vec3(1.,.51,.19);
uniform vec3 cold:source_color=vec3(.39,.73,1.);
void fragment(){
 vec2 uv=(floor(UV*192.)+.5)/192.;
 vec2 center=vec2(.489,.489);
 vec2 p=uv-center;
 float radius=length(p);
 float s=sin(phase);
 float c=cos(phase);
 bool cuff=uv.y>.533 && uv.x<.34-(uv.y-.57)*.22;
 vec2 q=uv;
 if(radius>.389 && !cuff)q=center+mat2(vec2(c,s),vec2(-s,c))*p;
 if(!cuff && radius>.389 && q.y>.55 && q.x<.34)q=2.*center-q;
 if(any(lessThan(q,vec2(0.))) || any(greaterThan(q,vec2(1.)))) discard;
 vec4 a=texture(TEXTURE,q);
 if(a.a<.45)discard;
 vec4 up=texture(TEXTURE,q-vec2(0.,.00521));
 float edge=clamp(1.-up.a+dot(a.rgb-up.rgb,vec3(.31,.52,.17)),0.,1.);
 vec3 col=a.rgb*(vec3(.85,.89,.97)+mix(hot,cold,uv.x)*.22)+edge*(cold*.48+hot*.33);
 if(!cuff){
   col+=vec3(.14,.81,.94)*smoothstep(.38,.47,radius)*(.19+.52*edge);
   col+=bite*(vec3(.14,.9,1.)*edge+vec3(.16,.33,.31)*max(.0,uv.x-uv.y));
 }
 COLOR=vec4(col*(1.-smoothstep(.72,1.,SCREEN_UV.y)*.19),a.a);
}
