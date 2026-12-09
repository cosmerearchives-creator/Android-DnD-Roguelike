shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
varying vec3 world_position;
void vertex(){
    world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    VERTEX.y+=sin(TIME*0.63+VERTEX.x*0.13+VERTEX.z*0.18)*0.055;
}
void fragment(){
    float wave=sin(world_position.x*0.29+TIME*0.78)*sin(world_position.z*0.21-TIME*0.48);
    ALBEDO=mix(vec3(0.018,0.095,0.128),vec3(0.072,0.29,0.33),0.45+wave*0.24);
    EMISSION=vec3(0.016,0.075,0.099)*(1.2+wave*0.25);
    METALLIC=0.23;
    ROUGHNESS=0.18;
    ALPHA=0.82;
}
