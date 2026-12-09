shader_type spatial;
render_mode cull_back,depth_draw_opaque;
varying vec3 bark_pos;
varying vec3 bark_normal;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.545);}
float noise2(vec2 p){
    vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
               mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){
    bark_pos=VERTEX;
    bark_normal=NORMAL;
}
void fragment(){
    vec2 uv=vec2(atan(bark_pos.z,bark_pos.x)*8.0,bark_pos.y*3.0);
    float seams=sin(uv.x*5.3+sin(uv.y*0.74)*1.4);
    float grain=noise2(vec2(uv.x*1.4,uv.y*0.26));
    float deep=smoothstep(0.35,0.83,seams*0.30+grain*0.72);
    vec3 base=mix(vec3(0.125,0.105,0.091),vec3(0.38,0.32,0.28),deep);
    ALBEDO=base*(0.80+0.29*noise2(uv*2.1));
    ROUGHNESS=0.94;
    AO=0.79+deep*0.18;
}
