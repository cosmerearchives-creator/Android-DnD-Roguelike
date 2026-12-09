shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
varying float tip_factor;
varying float tint_variation;
void vertex(){
    tip_factor=UV.y;
    tint_variation=COLOR.r;
    VERTEX.x+=pow(max(UV.y,0.0),1.5)*(sin(TIME*1.55+INSTANCE_CUSTOM.x*6.28+INSTANCE_CUSTOM.y*4.0)*0.080);
}
void fragment(){
    vec3 root=vec3(0.075,0.175,0.100);
    vec3 tip=vec3(0.40,0.49,0.26);
    ALBEDO=mix(root,tip,tip_factor)*mix(0.76,1.23,tint_variation);
    ROUGHNESS=0.96;
}
