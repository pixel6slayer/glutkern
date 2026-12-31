shader_type canvas_item;
// Same light directions as bluedsteel. Quantize to the weapon sprite grid
// before lighting, so the photographic-size source never filters the teeth.
uniform vec3 hot:source_color=vec3(1.,.51,.19);
uniform vec3 cold:source_color=vec3(.39,.73,1.);
uniform vec3 response=vec3(0.);
uniform float glint=0.;
void fragment(){
 vec2 d=vec2(1./192.);
 vec2 p=(floor(UV/d)+.5)*d;
 vec4 a=texture(TEXTURE,p);
 if(a.a<.39)discard;
 vec4 above=texture(TEXTURE,p-vec2(0.,d.y));
 float left=1.-texture(TEXTURE,p-vec2(d.x,0.)).a;
 float right=1.-texture(TEXTURE,p+vec2(d.x,0.)).a;
 float edge=clamp(left+right+1.-above.a,0.,1.);
 float shine=clamp(dot(a.rgb-above.rgb,vec3(.29,.57,.14)),0.,1.);
 vec3 metal=a.rgb*(vec3(.87,.91,.98)+mix(hot,cold,p.x)*.22);
 metal+=.37*(hot*left+cold*right)+(.41*hot+.37*cold)*(shine+1.-above.a);
 metal+=response*(.17+.57*edge+.7*shine);
 metal+=glint*vec3(.92,.49,.21)*max(.0,.83-p.y);
 metal*=1.-smoothstep(.72,1.,SCREEN_UV.y)*.19;
 COLOR=vec4(metal,a.a);
}
