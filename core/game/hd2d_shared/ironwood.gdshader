// Glutkern P11 grain and lumber, retained in isolation until importer convergence.
// World-locked dock skids. Grain runs along X or Z according to the face.
shader_type spatial;
uniform float pixel_pitch : hint_range(.02,.08)=.035;
uniform vec3 stain : source_color=vec3(.69,.78,.85);
varying vec3 world_pos;
float grain(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
vec3 lumber(vec2 p){
	// Scorched ironwood. One unit in this function equals one pixel.
	float course=floor(p.y/9.);
	float shift=floor(grain(vec2(course,9.))*68.);
	vec2 s=mod(p+vec2(shift,0.),vec2(70.,9.));
	float board=grain(floor((p+vec2(shift,0.))/vec2(70.,9.)));
	float fibre=grain(floor(p*vec2(.12,1.)));
	vec3 c=vec3(.445,.284,.19)*(.62+board*.44+fibre*.35);
	if(s.y==0. || s.x==0.)c*=.25;
	else if(s.y==1. || s.x==1.)c*=1.21;
	if(min(s.x,70.-s.x)==3. && abs(s.y-4.)==2.)c=vec3(.16,.117,.12);
	return c;
}
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 n=abs(mat3(INV_VIEW_MATRIX)*NORMAL);
    vec2 p=(n.y>max(n.x,n.z)?world_pos.xz:vec2(n.x>n.z?world_pos.z:world_pos.x,-world_pos.y))/pixel_pitch;
    float lod=1.-smoothstep(.85,3.8,max(length(dFdx(p)),length(dFdy(p))));
    vec3 beam=mix(vec3(.30,.19,.124),lumber(floor(p)),lod)*stain;
    ALBEDO=beam;
    METALLIC=.09;
    ROUGHNESS=.72;
    EMISSION=beam*.13;
}
