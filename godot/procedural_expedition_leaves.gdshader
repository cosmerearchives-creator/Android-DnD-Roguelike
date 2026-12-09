shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
varying vec4 original_color;
varying float leaf_height;
void vertex(){
    original_color=COLOR;
    leaf_height=VERTEX.y;
    float sway=sin(TIME*0.82+MODEL_MATRIX[3].x*0.091+MODEL_MATRIX[3].z*0.078+VERTEX.y*0.84);
    VERTEX.x+=sway*0.046*clamp(VERTEX.y*0.14,0.0,1.0);
    VERTEX.z+=cos(TIME*1.10+MODEL_MATRIX[3].x*0.086+VERTEX.y*0.51)*0.032*clamp(VERTEX.y*0.12,0.0,1.0);
}
void fragment(){
    vec3 color=original_color.rgb;
    vec3 diffuse=color*mix(0.81,1.12,clamp(NORMAL.y*0.5+0.5,0.0,1.0));
    ALBEDO=diffuse;
    ROUGHNESS=0.82;
    SPECULAR=0.10;
    AO=0.88;
}
