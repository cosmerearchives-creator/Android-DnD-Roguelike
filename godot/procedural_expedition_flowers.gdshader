shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_opaque;
varying vec3 pigment;
void vertex(){
    pigment=COLOR.rgb;
    float breeze=sin(TIME*1.1+MODEL_MATRIX[3].x*0.06+MODEL_MATRIX[3].z*0.055);
    VERTEX.x+=breeze*0.016*clamp(VERTEX.y*2.0,0.0,1.0);
}
void fragment(){
    ALBEDO=pigment*1.12;
}
