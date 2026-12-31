shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint:source_color;
uniform int district;
void vertex(){
 float i=float(INSTANCE_ID);
 vec3 pos=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 float t=TIME;
 float fall=district==0?-12.0:(district==1?2.45:(district==2?0.04:(district==3?-1.31:0.61)));
 float shift=mod(pos.y+t*fall,12.)-mod(pos.y,12.);
 VERTEX.y+=shift;
 VERTEX.x+=sin(t*0.81+i*2.7)*(district==0?0.34:1.13);
}
void fragment(){
 ALBEDO=tint.rgb*(district==0?0.74:2.04);
}
