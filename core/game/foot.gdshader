shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
void fragment(){
 vec2 a=(UV-.5)*2.;
 float d=dot(a,a);
 ALBEDO=vec3(.001,.001,.004);
 ALPHA=.77*exp(-d*3.35)*(1.-smoothstep(.59,1.,d));
}
