shader_type spatial;
render_mode cull_back,depth_draw_opaque;
varying vec3 world_pos;
float hash2(vec2 p){return fract(sin(dot(p,vec2(128.7,311.1)))*43758.545);}
float noise2(vec2 p){
    vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
               mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    float a=noise2(world_pos.xz*0.21+world_pos.y*0.1);
    float b=noise2(world_pos.xy*1.72+world_pos.z*0.22);
    vec3 basalt=mix(vec3(0.092,0.121,0.154),vec3(0.29,0.31,0.33),a*0.60);
    basalt+=b*0.095;
    float fractures=smoothstep(0.86,0.98,noise2(world_pos.xy*2.6+world_pos.z*0.2));
    ALBEDO=basalt*(1.0-fractures*0.58);
    ROUGHNESS=0.91;
}
