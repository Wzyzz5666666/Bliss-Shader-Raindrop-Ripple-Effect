// A wind-driven range in absolute world space. The reduced cameraPosition
// used by Iris can jump by 30 km, including on teleports.
uniform int worldDay;
// Signed sun altitude, before the lighting vector switches to the moon.
uniform float blissRangeElevation;
#ifdef IS_IRIS
uniform ivec3 cameraPositionInt;
uniform vec3 cameraPositionFract;
#endif

const float blissPeakSpan = RANGE_SPACING;
const float blissPeakRange = RANGE_SPACING * 1.04;
const vec2 blissOrigin = vec2(16384.0,-98304.0);
struct BlissPeak {
    vec2 center;
    vec2 axis;
    vec3 size;
    vec3 seed;
    float growth;
    float reach;
};
vec2 blissWorldXZ(vec2 shifted) {
    #ifdef IS_IRIS
        vec2 offset=(vec2(cameraPositionInt.xz)+cameraPositionFract.xz)-cameraPosition.xz;
        return shifted + offset;
    #else
        return shifted;
    #endif
}
float blissPeakPhase() {
    return (mod(float(worldDay),20.0)+float(worldTime)/24000.0)*(3.14159265*Cloud_Speed);
}
vec2 blissPeakWind() {
    #ifdef PEAK_FIXED
        return vec2(0.0);
    #else
        float t=blissPeakPhase();
        return blissOrigin + vec2(490.0*sin(t),320.0*cos(t));
    #endif
}
// The traversal and the shadow lookup share an orthonormal lattice.
// The original range stays near due north. Adjacent systems are oblique.
const mat2 blissRangeAxes=mat2(0.8,-0.6,0.6,0.8);
vec2 blissGridPos(vec2 xz) { return (xz-blissPeakWind())*blissRangeAxes; }
vec2 blissPeakCell(vec2 xz) {
    return floor(blissGridPos(xz)/blissPeakSpan+0.5);
}
BlissPeak blissGetPeak(vec2 cell) {
    BlissPeak g;
    vec3 h=fract((cell.xyx+vec3(7.1,3.1,0.3))*vec3(0.1031,0.1030,0.0973));
    h+=dot(h,h.yxz+33.33);
    float origin=1.0-step(0.5,dot(cell,cell));
    g.seed=mix(fract((h.xxy+h.yzz)*h.zyx),vec3(0.68,0.73,0.36),origin);
    g.center=blissRangeAxes*(cell+(g.seed.xy-0.5)*0.112*(1.0-origin))*blissPeakSpan+blissPeakWind();
    float angle=6.2831853*g.seed.z*(1.0-origin);
    g.axis=vec2(cos(angle),sin(angle));
    g.growth=0.5+0.5*sin(blissPeakPhase()*1.0+19.0*g.seed.y);
    #ifdef PEAK_FIXED
        g.growth=0.65;
    #endif
    float lengthScale=min(blissPeakSpan*0.34,RANGE_LENGTH*(0.44+0.09*g.seed.x));
    g.size=vec3(lengthScale,RANGE_HEIGHT*(0.815+0.16*g.seed.y+0.10*g.growth+0.045*rainStrength),
                lengthScale*(0.226+0.064*g.seed.z));
    // Even a rotated corner must fit in its cell. Max centre drift
    // is 0.056 cells and the largest diagonal is below 0.430 cells.
    g.reach=min(2.50,0.410*blissPeakSpan/lengthScale);
    return g;
}
float blissPeakPower() {
    return smoothstep(0.0,0.08,LAYER1_DENSITY)*
           smoothstep(0.0,0.45,DailyWeather_Cumulus(dailyWeatherParams0.xy).y);
}
vec3 blissRangeDirection(BlissPeak g, vec3 v) {
    return vec3(dot(v.xz,g.axis),v.y,dot(v.xz,g.axis.yx*vec2(-1.,1.)))/g.size;
}
vec3 blissPeakLocal(BlissPeak g,vec3 w) {
    return blissRangeDirection(g,w-vec3(g.center.x,LAYER1_minHEIGHT,g.center.y));
}
float blissLobe(vec3 p, vec3 center, vec3 inverseRadius) {
    vec3 d=(p-center)*inverseRadius;
    return 1.0-dot(d,d);
}
// A tapering spine joins the two flanks to the summit. Preserve the
// thickness of the neck even when a large erosion cell crosses it.
float blissPeakCore(BlissPeak g,vec3 p) {
    float u=p.x;
    p.z-=0.14*sin(8.0*u+g.seed.z*6.0)+0.072*sin(17.0*u+g.seed.x*7.0);
    p.x-=(0.077*g.seed.x-0.042)*p.y*p.y;
    p.z-=0.21*p.y;
    p.x*=1.0+0.18*smoothstep(0.46,0.90,p.y);
    float y=clamp(p.y,0.,1.);
    float taper=1.0-y;
    vec2 spine=p.xz/vec2(0.057+0.461*taper+0.13*taper*taper,0.258+0.48*taper);
    float mass=1.06-dot(spine,spine)-1.52*smoothstep(0.941,1.073,p.y);
    mass=max(mass,blissLobe(p,vec3(0.0,0.034,0.0),vec3(0.96,7.45,1.24))*0.80);
    mass=max(mass,blissLobe(p,vec3(-0.025,0.16,0.00),vec3(1.53,4.28,1.36)));
    // Connected shoulders. The outer high points have their own saddles.
    mass=max(mass,blissLobe(p,vec3(-0.058,0.747,0.05),vec3(9.9,5.26,3.17)));
    mass=max(mass,blissLobe(p,vec3( 0.112,0.623,0.035),vec3(8.55,4.80,3.04)));
    mass=max(mass,blissLobe(p,vec3(-0.183,0.537+0.042*g.growth,-0.03),vec3(7.6,4.34,2.81)));
    mass=max(mass,blissLobe(p,vec3( 0.203,0.503,0.109),vec3(7.47,4.86,2.80)));
    mass=max(mass,blissLobe(p,vec3(-0.297,0.334,0.02),vec3(6.24,5.65,2.88)));
    mass=max(mass,blissLobe(p,vec3( 0.353,0.300,-0.045),vec3(6.28,5.16,2.85)));
    // Offset the runs in depth too, so the profile holds when approached.
    mass=max(mass,blissLobe(p,vec3(-0.399,0.466+0.082*g.seed.x,-0.10),vec3(10.80,4.56,3.25)));
    mass=max(mass,blissLobe(p,vec3(-0.466,0.329,0.09),vec3(10.93,4.43,3.40)));
    mass=max(mass,blissLobe(p,vec3(-0.553,0.191,0.025),vec3(7.44,6.65,2.7)));
    mass=max(mass,blissLobe(p,vec3(-0.637,0.394+0.086*g.seed.z,-0.09),vec3(12.1,5.28,3.28)));
    mass=max(mass,blissLobe(p,vec3(-0.707,0.238,0.09),vec3(11.9,7.08,3.28)));
    mass=max(mass,blissLobe(p,vec3(-0.787,0.127,0.10),vec3(8.4,8.8,3.2)));
    mass=max(mass,blissLobe(p,vec3(-0.848,0.155,-0.045),vec3(15.3,8.25,3.34)));
    mass=max(mass,blissLobe(p,vec3( 0.338,0.505+0.079*g.seed.y,-0.22),vec3(10.5,5.04,3.2)));
    mass=max(mass,blissLobe(p,vec3( 0.480,0.264,0.0),vec3(10.2,6.31,2.86)));
    mass=max(mass,blissLobe(p,vec3( 0.573,0.342+0.047*g.growth,-0.065),vec3(11.90,4.8,3.34)));
    mass=max(mass,blissLobe(p,vec3( 0.674,0.304,-0.185),vec3(13.3,6.53,3.72)));
    mass=max(mass,blissLobe(p,vec3( 0.685,0.155,0.04),vec3(8.22,9.1,3.01)));
    mass=max(mass,blissLobe(p,vec3( 0.788,0.244+0.055*g.seed.x,0.061),vec3(14.2,6.17,4.18)));
    mass=max(mass,blissLobe(p,vec3( 0.873,0.109,-0.03),vec3(13.5,7.9,2.85)));
    // Short sunlit ridges run across the face, in front of the taller banks.
    mass=max(mass,blissLobe(p,vec3(-0.098,0.451,0.39),vec3(9.2,5.28,3.93)));
    mass=max(mass,blissLobe(p,vec3( 0.120,0.381,0.438),vec3(7.83,5.67,3.91)));
    mass=max(mass,blissLobe(p,vec3(-0.354,0.232,0.395),vec3(8.6,5.08,3.58)));
    mass=max(mass,blissLobe(p,vec3( 0.442,0.195,0.402),vec3(9.3,6.19,3.38)));
    mass=max(mass,blissLobe(p,vec3(-0.552,0.128,0.431),vec3(9.3,7.12,4.06)));
    return mass;
}
// A meandering low cloud bank carries a procession of overlapping
// convective cells. Only the adjacent pair is needed at each point.
float blissWingBody(BlissPeak g,vec3 p) {
    float u=abs(p.x);
    float f=clamp((u-0.74)/(g.reach-0.74),0.,1.);
    float seed=dot(g.seed,vec3(3.1,5.7,1.9))+(p.x<0.?13.6:2.8);
    float w=(u-0.74)*5.6;
    float h=mix(0.255,0.051,smoothstep(0.0,1.12,f));
    float z=p.z-0.14*sin(4.1*p.x+seed)-0.087*sin(10.8*p.x+3.0*seed);
    float width=mix(0.55,0.23,f);
    vec2 base=vec2((p.y-0.14*h)/(0.42*h),z/width);
    float mass=0.83-dot(base,base);
    for(int i=0;i<2;i++){
        float cell=floor(w)+float(i);
        float a=cell*2.48+seed;
        float tall=h*(0.90+0.24*cos(a)+0.15*sin(1.43*a));
        vec3 d=vec3((w-cell+0.09*sin(a))*(1.02+0.12*cos(4.2*a)),
                    (p.y-0.49*tall)/(0.63*tall),
                    (z-0.19*sin(1.18*a)-0.08*p.y)/(width*0.86));
        mass=max(mass,1.0-dot(d,d)-1.5*smoothstep(0.78,1.0,abs(w-cell)));
    }
    return mass-0.49*smoothstep(0.35,1.0,f);
}
float blissPeakBody(BlissPeak g,vec3 p) {
    float u=abs(p.x);
    float core=u<1.14 ? blissPeakCore(g,p) : -2.;
    if(u<=0.72)return core;
    float bank=blissWingBody(g,p);
    return max(core,bank-1.9*(1.-smoothstep(0.72,0.86,u)));
}
float blissWingFade(BlissPeak g,vec3 p) {
    float f=smoothstep(0.84,g.reach,abs(p.x));
    return (1.-smoothstep(g.reach-0.19,g.reach,abs(p.x)))*(1.-0.67*f);
}
vec3 blissPeakNoisePos(BlissPeak g, vec3 p) {
    vec3 q=p*vec3(3140.,1540.,850.)+g.seed*3300.;
    q.xz+=vec2(78.*p.y*p.y,-72.*g.growth);
    q.y+=0.21*q.x-0.15*q.z;
    return q;
}
// Bliss stores adjacent vertical slices in two channels. Reconstruct
// the same field with a continuous first derivative at slice boundaries.
float blissBankNoise(vec3 q) {
    vec3 v=q*vec3(0.5,0.035,0.5)/18.0;
    float layer=floor(v.y);
    float h=fract(v.y);
    vec2 uv=(v.xz+vec2(0.,mod(layer*193.,512.)))/512.;
    // Four-slice cubic B-spline. Each tap supplies one adjacent pair.
    vec2 stepUV=vec2(0.,193./512.);
    vec4 tap=vec4(textureLod(noisetex,uv-stepUV,0.).yx,textureLod(noisetex,uv+stepUV,0.).yx);
    float k=1.-h;
    vec4 weights=vec4(k*k*k,4.+h*h*(3.*h-6.),4.+k*k*(3.*k-6.),h*h*h);
    return max(0.,(dot(tap,weights)/6.-0.236)*1.35+0.236);
}
// Rotate the slice axis in 3D between octaves, before anisotropic packing.
vec3 blissBankTurn(vec3 p) {
    return vec3(dot(p,vec3(0.8,0.,-0.6)),dot(p,vec3(0.36,0.8,0.48)),
                dot(p,vec3(0.48,-0.6,0.64)));
}
float blissPeakDensity(BlissPeak g,vec3 p,bool fine) {
    if(p.y<=0.0||p.y>=1.07||abs(p.x)>=g.reach||abs(p.z)>=1.28) return 0.0;
    float mass=blissPeakBody(g,p);
    if(mass < -0.70) return 0.0;
    vec3 q=blissPeakNoisePos(g,p);
    vec3 q2=blissBankTurn(q);
    float field=mass-0.16+(blissBankNoise(q*3.1)-0.23)*1.77+(blissBankNoise(q2*7.4)-0.23)*1.22;
    if(fine && field<0.8){
        vec3 q3=blissBankTurn(q2);
        float fineNoise=(blissBankNoise(q3*17.)-0.24)*0.76+(blissBankNoise(blissBankTurn(q3.zxy)*43.)-0.24)*0.44;
        field+=fineNoise*(1.0-smoothstep(0.35,0.80,field));
    }
    // A second band of billows seals arches in the low deck without
    // flattening its underside or filling the saddles high on the ridge.
    if(p.y<0.31){
        float bank=blissLobe(p,vec3(0.0,0.070,0.01),vec3(1.02,6.64,1.66));
        field=max(field,bank*0.84+(blissBankNoise(q2*4.9)-0.18)*0.58);
    }
    float feather=1.0-smoothstep(0.978,1.07,p.y);
    if(p.y<0.18) {
        // Erode the underside in three dimensions. The lowest wisps
        // remain near the deck while neighbouring pockets rise above it.
        float hollow=blissBankNoise(q*2.1)*0.72+blissBankNoise(q2*6.4)*0.28;
        float base=0.023*smoothstep(0.13,0.55,hollow);
        feather*=smoothstep(base,base+0.040,p.y);
    }
    feather*=(blissWingFade(g,p))*(1.0-smoothstep(1.05,1.28,abs(p.z)));
    return feather*smoothstep(0.055,0.57,field);
}
float blissPeakExtinction() {
    return (0.00048+0.00025*clamp(LAYER1_DENSITY,0.,1.))*blissPeakPower();
}

#ifdef CLOUDS_SHADOWS
float blissPeakProjection(vec3 receiver,vec2 slope,float h) {
    float y=max(LAYER1_minHEIGHT+h*RANGE_HEIGHT,receiver.y);
    vec2 xz=receiver.xz+slope*(y-receiver.y);
    vec2 cell=blissPeakCell(xz);
    #ifdef PEAK_FIXED
        if(dot(cell,cell)>0.5) return 0.0;
    #endif
    BlissPeak g=blissGetPeak(cell);
    vec3 p=blissPeakLocal(g,vec3(xz.x,y,xz.y));
    if(abs(p.x)>=g.reach||abs(p.z)>=1.22||p.y>=1.07)return 0.0;
    float mass=blissPeakBody(g,p);
    float detail=blissBankNoise(blissPeakNoisePos(g,p)*3.1);
    return smoothstep(-0.26,0.71,mass+0.85*(detail-0.23))*(blissWingFade(g,p))*
           (1.0-smoothstep(0.96,1.22,abs(p.z)))*(1.0-smoothstep(0.92,1.07,p.y));
}
float blissPeakShadow(vec3 receiver,vec3 lightDir,float base,float strength) {
    if(strength<=0.0||base<=0.002||lightDir.y<=0.055||receiver.y>=LAYER1_minHEIGHT+1.22*RANGE_HEIGHT)return base;
    receiver.xz=blissWorldXZ(receiver.xz);
    vec2 slope=lightDir.xz/max(lightDir.y,0.09);
    float mask=blissPeakProjection(receiver,slope,0.12);
    if(mask<0.99) mask=max(mask,blissPeakProjection(receiver,slope,0.36)*0.91);
    if(lightDir.y<0.77 && mask<0.76)
        mask=max(mask,blissPeakProjection(receiver,slope,0.68)*(1.0-smoothstep(0.35,0.77,lightDir.y))*0.76);
    float weight=blissPeakPower()*smoothstep(0.055,0.17,lightDir.y)*mix(1.0,0.25,rainStrength);
    return base*(1.0-base*strength*weight*mask);
}
#endif

