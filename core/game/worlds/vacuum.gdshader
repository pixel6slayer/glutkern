shader_type sky;
#include "res://noise.gdshaderinc"
uniform vec3 sun_axis=vec3(0.3,0.28,-1.0);
uniform vec3 ember=vec3(0.46,0.67,1.);
uniform vec3 ash=vec3(.11,.028,.245);
uniform float radius=.33;
void sky(){
	vec3 dir=normalize(EYEDIR);
	vec3 pole=normalize(sun_axis);
	vec2 uv=vec2(atan(dir.x,-dir.z),asin(clamp(dir.y,-1.,1.)));
	vec2 q=floor(uv*525.)/525.;
	float star=hash2(floor(q*331.));
	float band=exp(-abs(q.y+.21*cos(q.x*2.)-.08)*6.);
	vec3 deep=vec3(.002,.003,.014);
	vec3 cloud=mix(deep,ash,band*(.2+.67*cells(q*vec2(5.,17.))));
	cloud+=pow(star,260.)*mix(vec3(.39,.55,1.),vec3(1.,.73,.4),hash2(floor(q*331.)+.42))*2.2;
	float dist=length(dir-pole);
	float rim=dist-radius;
	vec3 light_dir=normalize(vec3(-.72,.47,-.6));
	vec3 normal=normalize((dir-pole)/radius-pole*sqrt(max(.0,1.-pow(dist/radius,2.))));
	float diffuse=clamp(dot(normal,light_dir),0.,1.);
	float atm=exp(-abs(rim)*69.);
	float continent=cells(22.*q)+.43*cells(q*44.);
	vec3 basalt=mix(vec3(.105,.026,.067),vec3(.83,.245,.09),smoothstep(.41,.78,continent));
	float stripe=cells(q*vec2(12.,94.)+continent);
	vec3 planet=basalt*(.025+diffuse*1.74)+stripe*stripe*vec3(.62,.54,.73)*diffuse;
	planet+=vec3(.93,.22,.038)*pow(hash2(floor(q*283.)),19.)*smoothstep(.73,.79,continent)*(1.-diffuse);
	vec3 c=mix(planet,cloud,smoothstep(-.0014,.0014,rim));
	c+=ember*(atm*1.63+exp(-abs(rim)*19.)*.34)*(.34+.99*diffuse);
	vec2 v=vec2(dot(dir-pole,normalize(cross(pole,vec3(0.,1.,0.)))),dir.y-pole.y);
	float r=length(vec2(v.x,v.y*6.+1.47*v.x));
	float arc=smoothstep(radius*1.28,radius*1.34,r)*(1.-smoothstep(radius*1.69,radius*1.74,r));
	if (rim>0. || v.y*6.+1.47*v.x<.0) c+=mix(ash,ember,.54)*arc*(.55+.45*sin(floor(r*577.)));
	COLOR=c;
}
