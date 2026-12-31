// Shade the actual, possibly mirrored or damaged, sprite after lighting.
// Keep the original melee signal as the outermost layer.
uniform float frost = 0.;
vec3 iced(vec3 base, vec2 cell, float rim) {
	float y = dot(base,vec3(.23,.66,.11));
	vec2 facet = fract(vec2(cell.x*.081+cell.y*.043,cell.y*.107-cell.x*.052));
	float ridge = step(.93,facet.x)*step(.42,facet.y)+step(.95,facet.y)*step(.62,facet.x);
	vec3 shell=vec3(.024,.20,.43) + vec3(.54,1.23,1.64)*min(1.25,y*1.6)
		+ vec3(.56,1.05,1.18)*(rim+.31*ridge+.10*step(.47,facet.x));
	return mix(base,shell,.91*frost);
}

// Burning ridges sample the current animation frame. A pixel outside the
// body only lights up if there is solid sprite immediately beneath it.
uniform float burning=0.;
float plume(vec2 uv, vec2 px, float alpha, float t) {
	vec2 p=floor(uv/px);
	float phase=floor(t*16.)*.36;
	float x=p.x*.49+sin(p.y*.28-phase)*.67;
	float tip=sin(x+phase)+.53*sin(x*1.9-phase*.73);
	float hot=.0;
	for(int i=1;i<=3;i++) {
		float dy=float(i)*2.;
		vec2 at=uv+vec2(0.,dy*px.y);
		float solid=texture(frame,at).a*step(at.y,1.);
		if(solid>.5) {
			hot=max(hot,1.05-.155*dy+.32*tip);
			break;
		}
	}
	if(alpha<.5)return hot;
	float edge=1.-texture(frame,uv-vec2(0.,px.y*3.)).a;
	float sheet=sin(p.y*.39-phase*1.85+tip*.7);
	return max(edge*(.89+.22*tip),.58*uv.y+.2*sheet+.23*tip+.04);
}
vec3 firelight(vec3 base,float flame) {
	vec3 c=mix(vec3(.69,.038,.003),vec3(1.85,.32,.012),step(.61,flame));
	c=mix(c,vec3(2.1,1.05,.08),step(.84,flame));
	c=mix(c,vec3(2.4,1.92,.71),step(1.08,flame));
	return base*vec3(1.16,.83,.72)+c*smoothstep(.22,.91,flame);
}
