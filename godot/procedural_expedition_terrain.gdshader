shader_type spatial;
render_mode cull_back,depth_draw_opaque;
uniform vec3 moss_color : source_color = vec3(0.105,0.207,0.150);
uniform vec3 fern_color : source_color = vec3(0.230,0.365,0.247);
uniform vec3 gravel_color : source_color = vec3(0.290,0.287,0.299);
uniform vec3 ochre_color : source_color = vec3(0.435,0.352,0.254);
varying vec3 world_position;
varying vec3 world_normal;
varying vec3 biome_params;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453123);}
float noise2(vec2 p){
    vec2 a=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(a),hash21(a+vec2(1,0)),f.x),
        mix(hash21(a+vec2(0,1)),hash21(a+vec2(1,1)),f.x),f.y);
}
void vertex(){
    world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    biome_params=COLOR.rgb;
}
void fragment(){
    vec2 p=world_position.xz;
    float small=noise2(p*0.16)*0.65+noise2(p*0.51)*0.35;
    float broad=noise2(p*0.025);
    float moisture=biome_params.r;
    float steep=biome_params.g;
    float high=biome_params.b;
    vec3 ground=mix(moss_color,fern_color,clamp(moisture*0.88+broad*0.22,0.0,1.0));
    ground=mix(ground,ochre_color,(1.0-smoothstep(0.04,0.30,moisture))*0.50);
    float rocky=smoothstep(0.23,0.65,steep)*0.80+smoothstep(0.78,1.0,high)*0.22;
    ground=mix(ground,gravel_color,clamp(rocky,0.0,0.94));
    // A naturally curved earth trail guides explorers from the starting
    // portal to the nearby ruined arch, made solely from world coordinates.
    vec2 destination=vec2(66.0,-86.0);
    float factor=clamp(dot(p,destination)/dot(destination,destination),0.0,1.0);
    float trail_distance=distance(p,destination*factor+vec2(sin(p.y*0.075)*1.8,0.0));
    float trail=(1.0-smoothstep(2.3,4.8,trail_distance))*(1.0-smoothstep(0.12,0.35,steep));
    float dark_earth=noise2(p*0.085)*0.22+0.78;
    ground=mix(ground,ochre_color*dark_earth,trail*0.75);
    float grain=mix(0.67,1.24,small);
    float tiny_noise=noise2(p*1.18);
    ground*=grain*(0.92+tiny_noise*0.16);
    ALBEDO=ground;
    AO=mix(0.82,1.0,small);
    ROUGHNESS=0.97;
    METALLIC=0.0;
}
