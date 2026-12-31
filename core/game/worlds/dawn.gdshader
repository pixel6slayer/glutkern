shader_type sky;
uniform vec3 sun_axis=vec3(0.,0.4,-1.);
uniform vec3 ember=vec3(1.,.76,.36);
uniform vec3 ash=vec3(.09,.043,.24);
uniform float radius=.13;
float line(float dist,float width){
	return 1.0-smoothstep(width,width+.0018,abs(dist));
}
void sky(){
	vec3 dir=EYEDIR;
	vec3 sun=normalize(sun_axis);
	float d=length(dir-sun);
	float height=abs(dir.y);
	float bearing=atan(dir.x,dir.z);
	float ripples=sin(bearing*19.+sin(bearing*41.))*.009;
	float ledge=floor((dir.y+ripples)*88.)/88.;
	float vapour=(.45+.32*cos(ledge*67.)+.17*sin(ledge*296.))*exp(-abs(ledge+.115)*13.);
	vec3 base=mix(ash*.41,vec3(.69,.42,.29),exp(-height*5.2));
	base+=vec3(.68,.57,.60)*vapour;
	base+=vec3(.15,.26,.45)*max(0.,dir.y);
	base+=ember*(.075/max(.024,d)+line(d-radius*1.41,.0017)*1.6+line(d-radius*2.08,.0006)*.52);
	base=mix(base,ember*2.93,1.-smoothstep(radius-.004,radius+.001,d));
	base=mix(base,ash*.64,1.-smoothstep(radius*.674,radius*.707,length(dir-sun-vec3(.02,.015,0.))));
	float orbit=dot(dir,normalize(vec3(.33,1.,-.12)));
	base+=vec3(.51,.76,.93)*(.54*line(orbit-.39,.0006)+.23*line(orbit-.42,.001));
	COLOR=base;
}
