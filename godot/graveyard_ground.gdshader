shader_type spatial;
render_mode cull_back,depth_draw_opaque;
// The Graveyard ground: dark mossy turf, with the cobbled paths and the plaza
// painted per vertex.
varying vec3 world_pos;
varying vec3 biome;
varying float trail_amount;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n2(vec2 p){
    vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
               mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p){
    float a=0.52*n2(p);
    a+=0.27*n2(p*2.03+vec2(11.5,3.7));
    a+=0.135*n2(p*4.16+vec2(8.3,17.2));
    a+=0.0675*n2(p*8.11);
    return a;
}
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    biome=COLOR.rgb;
    trail_amount=COLOR.a;
}
void fragment(){
    vec2 p=world_pos.xz;
    float large=fbm(p*0.024);
    float med=fbm(p*0.24);
    float fine=fbm(p*1.4);
    float micro=n2(p*4.9);
    float moisture=clamp(biome.r+0.30*(large-0.5),0.0,1.0);
    float slope=biome.g;
    float altitude=biome.b;
    vec3 forest_soil=vec3(0.13,0.12,0.095);
    vec3 fern_green=vec3(0.15,0.21,0.12);
    vec3 moss_green=vec3(0.07,0.15,0.11);
    vec3 olive_grass=vec3(0.21,0.25,0.16);
    vec3 rock_color=vec3(0.17,0.18,0.18);
    vec3 ground=mix(forest_soil,fern_green,smoothstep(0.27,0.76,moisture));
    ground=mix(ground,moss_green,smoothstep(0.53,0.90,moisture)*0.78);
    ground=mix(ground,olive_grass,smoothstep(0.58,0.88,large)*0.48);
    float stone_veins=fbm(p*0.12+vec2(large*4.0,0.0));
    float gravel=smoothstep(0.25,0.64,slope+0.22*stone_veins)
                +smoothstep(0.71,0.92,altitude)*0.40;
    float pebble=step(0.945,n2(p*3.25+vec2(fine*1.9)));
    ground=mix(ground,rock_color*(0.81+0.36*med),clamp(gravel,0.0,0.93));
    // Soil and fallen-leaf deposits under the forest canopy.
    // Small organic leaf ovals, not square cells of brown pixels.
    vec2 leaf_tile=floor(p*1.8);
    vec2 leaf_at=fract(p*1.8);
    vec2 leaf_center=vec2(0.24+0.52*hash2(leaf_tile),
                          0.24+0.52*hash2(leaf_tile+vec2(6.1,4.3)));
    float leaf_shape=length((leaf_at-leaf_center)*vec2(1.7,3.2));
    float leaf_density=step(0.75,hash2(leaf_tile+vec2(23.4,31.9)));
    float specks=(1.0-smoothstep(0.19,0.32,leaf_shape))*leaf_density*
                 smoothstep(0.23,0.65,moisture);
    ground=mix(ground,vec3(0.22,0.17,0.11),specks*0.25*(1.0-gravel));
    ground=mix(ground,vec3(0.54,0.56,0.53),pebble*0.24);
    // Cobbled paths and the plaza are painted into the vertex alpha.
    float trail=clamp(trail_amount,0.0,1.0);
    vec2 cobble_cell=floor(p*2.6+vec2(0.5*floor(p.y*2.6),0.0));
    vec2 cobble_at=fract(p*2.6+vec2(0.5*floor(p.y*2.6),0.0));
    float tone=hash2(cobble_cell);
    float seam=smoothstep(0.0,0.10,min(min(cobble_at.x,1.0-cobble_at.x),min(cobble_at.y,1.0-cobble_at.y)));
    vec3 cobble_color=mix(vec3(0.17,0.16,0.145),vec3(0.31,0.285,0.25),tone)*mix(0.45,1.0,seam);
    ground=mix(ground,cobble_color,smoothstep(0.25,0.7,trail)*0.95);
    float grain=mix(0.80,1.24,med)*mix(0.88,1.11,fine);
    ground*=grain;
    ground*=0.96+0.11*micro;
    ALBEDO=ground;
    ROUGHNESS=mix(0.93,0.995,fine);
    AO=clamp(0.75+0.34*med-0.09*specks,0.70,1.0);
    SPECULAR=0.18;
}
