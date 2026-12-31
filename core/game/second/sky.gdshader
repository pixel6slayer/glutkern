shader_type sky;
uniform sampler2D panorama : source_color, filter_nearest, repeat_enable;
uniform vec3 air : source_color;
uniform vec3 glint : source_color;
uniform float location=1.0;
float grain(float x){
 return fract(sin(x*53.41+location*8.01)*1524.127);
}
void sky() {
 vec2 uv=vec2(SKY_COORDS.x*4.,clamp((SKY_COORDS.y-.25)*2.,.004,.995));
 vec3 base=texture(panorama,uv).rgb*1.28;
 vec2 p=floor(vec2(SKY_COORDS.x*1536.,EYEDIR.y*212.));
 float haze=exp(-abs(p.y-8.)*.021);
 vec3 c=mix(base,air,haze*.31)+glint*haze*.076;
 if(location<21. && p.y> -8.){
   float col=floor(p.x/19.);
   float top=floor((grain(col)*.8+.2)*(location==13.?63.:(location>=12.?32.:18.)));
   if(mod(p.x,19.)==4. && grain(col)>.72)top+=8.;
   if(p.y<top && mod(p.x,19.)<17.){
     float lit=step(.73,grain(floor(p.x*.25)+floor(p.y*.25)*51.));
     float window=step(mod(p.y,4.),1.)*step(mod(p.x,4.),1.);
     c=mix(c,air*.28,.83)+glint*lit*window*.59;
   }
 }
 COLOR=c;
}
