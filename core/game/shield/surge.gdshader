shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D disk: source_color, filter_nearest, repeat_disable;
uniform vec3 ink;
uniform bool halo=true;
uniform int form=0;
uniform int tracking=0;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),
 vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),
 vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
 vec4 v=texture(disk,UV);
 float t=dot(v.rgb,vec3(.31,.60,.09));
 vec2 q=(floor(UV*24.)+.5)/24.-.5;
 float r=length(q);
 vec2 p=abs(q);
 float line=0.;
 if(form==1)line=abs(p.x+p.y*.65-.36);
 if(form==2)line=abs(max(p.x,p.y)*.71+r*.29-.36);
 if(form==3)line=abs(p.x+p.y-.41);
 if(form==4)line=abs(p.y-.34+p.x*.72);
 if(form==5)line=abs(r-.34-.065*cos(atan(q.y,q.x)*5.+floor(TIME*13.)*.52));
 float edge=form==0?0.:1.-step(.034,line);
 float rim=halo?1.-smoothstep(.012,.06,abs(r-.38)):0.;
 // One or two white-hot pairs of stepped vanes, same parry palette.
 float fin=0.;
 if(tracking>0){
  float wing=abs(p.x+.54*p.y-.475);
  fin=(1.-step(.032,wing))*step(.09,p.y)*(1.-step(.37,p.y));
  if(tracking==2)fin=max(fin,(1.-step(.03,abs(p.x+.54*p.y-.36)))*step(.09,p.y)*(1.-step(.32,p.y)));
 }
 ALBEDO=fin*(ink+vec3(.85))+ink*(.73+t*1.35+rim*.58+edge*.9)+vec3(t*t*.78);
 ALPHA=max(fin,max(max(v.a,rim*.79),edge*.91));
}
