shader_type canvas_item;
uniform vec3 hot:source_color=vec3(1.,.5,.18);
uniform vec3 cold:source_color=vec3(.33,.74,1.);
uniform float pulse=0.;
void fragment(){
 vec4 t=COLOR;
 vec2 dx=vec2(TEXTURE_PIXEL_SIZE.x,0.);
 vec2 dy=vec2(0.,TEXTURE_PIXEL_SIZE.y);
 vec4 l=texture(TEXTURE,UV-dx);
 vec4 r=texture(TEXTURE,UV+dx);
 vec4 u=texture(TEXTURE,UV-dy);
 float left=1.-l.a*step(dx.x,UV.x);
 float right=1.-r.a*step(dx.x,1.-UV.x);
 float upper=1.-u.a*step(dy.y,UV.y);
 vec3 c=t.rgb;
 float val=dot(c,vec3(.3,.6,.1));
 float bevel=max(0.,val-dot(u.rgb,vec3(.3,.6,.1)));
 vec3 warm=hot*(.42+.4*pulse);
 vec3 cool=cold*.58;
 vec3 rim=warm*left+cool*right+(.5*warm+.5*cool)*upper;
 c*=vec3(.88,.9,.97)+mix(hot,cold,UV.x)*.24;
 c+=(mix(warm,cool,UV.x)*bevel+.62*rim)*clamp(1.2-UV.y,.27,1.);
 c+=vec3(.7,.32,.04)*pulse*max(.0,.85-UV.y);
 c*=1.-smoothstep(.7,1.,SCREEN_UV.y)*.22;
 COLOR=vec4(c,t.a);
}
