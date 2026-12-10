shader_type spatial;
render_mode cull_back,depth_draw_opaque;
// Procedural basalt for the Eclipsed Wilds boulders: no texture files.
// Layered 3D noise gives grain, banding, cracks, moss on upward faces and
// lichen flecks; a screen-space bump turns the same height into lighting
// relief. Fine detail fades out with distance to stay cheap and stable on
// phones (no shimmer on far rocks).
varying vec3 world_pos;
varying vec3 world_normal;

float hash3(vec3 p){
    p=fract(p*0.3183099+0.1);
    p*=17.0;
    return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float noise3(vec3 x){
    vec3 i=floor(x);vec3 f=fract(x);f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),
                   mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
               mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),
                   mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
float fbm3(vec3 p){
    float v=0.0;float a=0.5;
    for(int i=0;i<3;i++){v+=a*noise3(p);p=p*2.07+vec3(1.7,9.2,3.4);a*=0.5;}
    return v/0.875;
}

void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}

void fragment(){
    float near=1.0-smoothstep(22.0,60.0,length(VERTEX));
    float broad=noise3(world_pos*0.21);
    float grain=fbm3(world_pos*2.3);
    float fine=noise3(world_pos*10.5)*near;
    // Ridged noise makes thin, branching fracture lines.
    float ridge=1.0-abs(noise3(world_pos*vec3(1.9,3.4,1.9)+broad*1.5)*2.0-1.0);
    float cracks=smoothstep(0.955,0.995,ridge)*(0.45+0.55*near);
    // Soft sedimentary banding, warped so it never looks striped.
    float strata=sin(world_pos.y*6.5+broad*6.0)*0.5+0.5;

    vec3 dark=vec3(0.085,0.110,0.140);
    vec3 light=vec3(0.300,0.318,0.338);
    vec3 col=mix(dark,light,clamp(broad*0.5+grain*0.5,0.0,1.0));
    col*=0.86+0.24*strata*grain;
    col+=(fine-0.5*near)*0.06;

    // Moss settles on faces that point up.
    float up=clamp(world_normal.y,0.0,1.0);
    float moss=smoothstep(0.55,0.88,up)*smoothstep(0.42,0.68,noise3(world_pos*0.85+vec3(5.0,0.0,2.0)));
    col=mix(col,vec3(0.15,0.24,0.11)*(0.8+0.4*grain),moss*0.78);
    // Pale lichen flecks on the bare stone.
    float lichen=smoothstep(0.80,0.88,noise3(world_pos*4.4+vec3(11.0,3.0,7.0)))*near;
    col=mix(col,vec3(0.47,0.50,0.40),lichen*0.38*(1.0-moss));
    col*=1.0-cracks*0.5;

    ALBEDO=col;
    ROUGHNESS=clamp(mix(0.93,0.82,moss)-fine*0.06,0.0,1.0);

    // Bump from the same height field (surface-gradient method, view space).
    float h=grain*0.55+fine*0.2-cracks*0.55;
    vec3 dpdx=dFdx(VERTEX);
    vec3 dpdy=dFdy(VERTEX);
    vec3 r1=cross(dpdy,NORMAL);
    vec3 r2=cross(NORMAL,dpdx);
    float det=dot(dpdx,r1);
    vec3 surf_grad=sign(det)*(dFdx(h)*r1+dFdy(h)*r2);
    NORMAL=normalize(abs(det)*NORMAL-0.045*near*surf_grad);
}
