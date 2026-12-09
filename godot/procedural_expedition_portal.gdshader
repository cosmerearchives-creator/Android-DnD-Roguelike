shader_type spatial;
render_mode blend_mix,cull_disabled,unshaded;
varying vec2 p;
void vertex(){p=UV;}
void fragment(){
    vec2 v=p*2.0-vec2(1.0);
    float r=length(v);
    float a=atan(v.y,v.x);
    float veins=sin(16.0*a+sin(r*21.0-TIME*1.15)*3.0+TIME*1.6);
    float eddy=sin(r*33.0+TIME*2.3+sin(a*7.0)*3.0);
    float alpha=(1.0-smoothstep(0.74,1.0,r))*(0.55+0.18*veins);
    ALBEDO=mix(vec3(0.012,0.09,0.19),vec3(0.33,0.84,0.81),clamp(0.50+0.2*veins+0.18*eddy,0.0,1.0));
    ALPHA=alpha;
}
