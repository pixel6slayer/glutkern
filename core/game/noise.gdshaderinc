float hash2(vec2 a) {
 vec3 p=fract(vec3(a.xyx)*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float cells(vec2 p){
 vec2 a=floor(p),u=fract(p);
 u=u*u*(3.0-2.0*u);
 return mix(mix(hash2(a),hash2(a+vec2(1.,0.)),u.x),mix(hash2(a+vec2(0.,1.)),hash2(a+vec2(1.)),u.x),u.y);
}
float turbulence(vec2 p){
 float v=0.;
 for(int i=0;i<5;i++){
 v+=cells(p)*(.51/exp2(float(i)));
 p=mat2(vec2(1.61,1.22),vec2(-1.22,1.61))*p+vec2(3.1,-.72);
 }
 return v;
}
