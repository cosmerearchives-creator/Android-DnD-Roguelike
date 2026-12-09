shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
varying vec3 wp;
varying vec2 river_uv;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.545);}
float noise2(vec2 p){
    vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
               mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    river_uv=UV;
    VERTEX.y+=0.09*sin(TIME*1.01+VERTEX.x*0.45+VERTEX.z*0.29)
             +0.05*sin(TIME*0.79+VERTEX.z*0.64);
}
void fragment(){
    vec2 p=wp.xz;
    float swell=sin(p.x*0.71+p.y*0.48+TIME*1.04);
    float crossed=sin(p.x*1.03-p.y*0.25-TIME*1.24);
    float broad=sin(p.y*0.13-TIME*0.77)*sin(p.x*0.17+TIME*0.46);
    float grain=noise2(p*0.35+vec2(TIME*0.19,TIME*0.42));
    float ripples=clamp(swell*0.28+crossed*0.27+broad*0.15+grain*0.33,0.0,1.0);
    float bank=smoothstep(0.70,0.98,abs(river_uv.y));
    float foam=smoothstep(0.70,0.91,ripples)*0.31+bank*(0.24+0.25*grain);
    vec3 deep=vec3(0.013,0.086,0.12);
    vec3 teal=vec3(0.074,0.26,0.285);
    vec3 color=mix(deep,teal,0.24+ripples*0.54);
    color=mix(color,vec3(0.56,0.77,0.72),clamp(foam,0.0,0.65));
    ALBEDO=color;
    METALLIC=0.16;
    SPECULAR=0.80;
    ROUGHNESS=mix(0.18,0.42,foam);
    EMISSION=vec3(0.013,0.09,0.10)*(0.85+ripples);
    ALPHA=0.89;
}
