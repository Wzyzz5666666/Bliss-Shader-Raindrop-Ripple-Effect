// The native layers store premultiplied radiance and transmittance.
// Insert each at its own ray depth, even between two mountains.
vec4 blissOver(vec4 a,vec4 b) {
    return vec4(a.rgb+b.rgb*a.a,a.a*b.a);
}
struct BlissDeck {
    vec4 cloud;
    float t;
};
struct BlissCloudDecks {
    BlissDeck first;
    BlissDeck middle;
    BlissDeck last;
};
BlissDeck blissEmptyDeck() {
    return BlissDeck(vec4(0.,0.,0.,1.),1.e20);
}
BlissCloudDecks blissClearDecks() {
    BlissDeck emptyDeck=blissEmptyDeck();
    return BlissCloudDecks(emptyDeck,emptyDeck,emptyDeck);
}
void blissOrderPair(inout BlissDeck a,inout BlissDeck b) {
    if(a.t>b.t){
        BlissDeck tmp=a;
        a=b;
        b=tmp;
    }
}
void blissApplyDecks(inout vec4 accum,inout BlissCloudDecks decks,float toT) {
    if(decks.first.t<=toT){
        accum=blissOver(accum,decks.first.cloud);
        decks.first.t=1.e20;
    }
    if(decks.middle.t<=toT){
        accum=blissOver(accum,decks.middle.cloud);
        decks.middle.t=1.e20;
    }
    if(decks.last.t<=toT){
        accum=blissOver(accum,decks.last.cloud);
        decks.last.t=1.e20;
    }
}
// The broad shadows under anvil-sized lobes use the very same density as
// the primary ray, omitting only the two finest erosion frequencies.
vec3 blissPeakLighting(BlissPeak g,vec3 p,float density,vec3 sunDir,
                       vec3 sky,vec3 sun,vec3 multi) {
    vec3 slope=blissRangeDirection(g,sunDir);
    // Reach across the same fraction of the ridge at each scale.
    slope*=clamp(g.size.y/32000.,0.6,3.0);
    float shade=blissPeakDensity(g,p+slope*650.0,false)*0.32;
    shade+=blissPeakDensity(g,p+slope*2050.0,false)*0.40;
    shade+=blissPeakDensity(g,p+slope*5180.0,false)*0.37;
    shade+=blissPeakDensity(g,p+slope*10400.0,false)*0.28;
    float height=smoothstep(0.025,0.91,p.y);
    float ambient=mix(0.89,1.23,height)*(1.0-0.13*min(shade,1.0));
    vec3 base=DoCloudLighting(density,density,sky*ambient,0.69-0.40*height,
                              shade*0.83,sun,multi,1.0);

    // A broad multiple-scattering lobe catches skylight on both sides.
    // Keep the original directional term and avoid a constant emissive floor.
    float daylight=smoothstep(-0.136,0.014,blissRangeElevation);
    float strength=RANGE_ALBEDO*daylight;
    if(strength<=0.)return base;
    float gold=1.0-smoothstep(0.066,0.37,blissRangeElevation);
    float openSky=exp(-1.74*shade);
    float powder=1.0-exp(-3.8*sqrt(density));
    float skyEnergy=dot(max(sky,vec3(0.)),vec3(0.2126,0.7152,0.0722));
    float fill=mix(2.65,10.8,pow(clamp(p.y,0.,1.),0.82));
    fill*=mix(0.41,1.52,openSky)*mix(0.35,1.,powder);
    vec3 pearl=mix(vec3(0.58,0.82,1.28),vec3(1.065,1.014,0.985),
                   0.10+0.41*height+0.49*openSky);
    vec3 amber=mix(vec3(1.04,0.72,0.56),vec3(1.94,1.16,0.28),
                   0.10+0.42*height+0.48*openSky);
    vec3 bounced=mix(pearl,amber,gold)*skyEnergy*fill;
    // Recover the warm channels of shaded cloud faces at grazing sun.
    vec3 desaturateBlue=vec3(1.045,0.984,0.78);
    base*=mix(vec3(1.),desaturateBlue,gold*min(strength,1.));
    return base+bounced*strength*mix(1.0,0.74,rainStrength);
}
// Clip in the range's own frame. Horizontal and vertical rays use exactly
// the same interval, including when the eye is inside the volume.
void blissPeakMarchCell(inout vec4 accum,inout float firstT,inout BlissCloudDecks decks,
        BlissPeak g,vec3 ro,vec3 rd,
        float nearT,float farT,float jitter,vec3 sunDir,vec3 sky,
        vec3 sun,vec3 multi,float extinction) {
    vec3 start=blissPeakLocal(g,ro);
    vec3 slope=blissRangeDirection(g,rd);
    vec3 inv=(step(vec3(0.0),slope)*2.0-1.0)/max(abs(slope),vec3(1.e-13));
    vec3 a=(vec3(-g.reach,0.0,-1.28)-start)*inv;
    vec3 b=(vec3(g.reach,1.07,1.28)-start)*inv;
    vec3 u=min(a,b),v=max(a,b);
    nearT=max(nearT,max(u.x,max(u.y,u.z)));
    farT=min(farT,min(v.x,min(v.y,v.z)));
    if(farT<=nearT)return;
    blissApplyDecks(accum,decks,nearT);
    if(accum.a<0.005)return;
    float lengthInCloud=farT-nearT;
    float budget=float(RANGE_STEPS);
    float steps=clamp(ceil(lengthInCloud/305.),5.0,budget);
    float ds=lengthInCloud/steps;
    float t=nearT+jitter*ds;
    vec3 p=start+slope*t;
    vec3 dp=slope*ds;
    for(int i=0;i<RANGE_STEPS;i++,p+=dp,t+=ds){
        if(float(i)>=steps || accum.a<0.005)break;
        if(p.y>max(0.43,1.24-0.86*abs(p.x)))continue;
        float density=blissPeakDensity(g,p,true);
        if(density<0.001)continue;
        blissApplyDecks(accum,decks,t);
        if(accum.a<0.005)break;
        float rangeFade=1.0-smoothstep(blissPeakRange*0.69,blissPeakRange,t);
        float trans=exp(-ds*extinction*density*rangeFade);
        vec3 light=blissPeakLighting(g,p,density,sunDir,sky,sun,multi);
        float haze=smoothstep(3000.0,blissPeakRange,t);
        float foot=(1.-smoothstep(0.,0.215,p.y))*smoothstep(18000.,82000.,t);
        float wing=smoothstep(0.84,g.reach,abs(p.x));
        float air=(0.48+0.08*(1.0-smoothstep(0.,0.45,p.y)))*haze+0.28*foot;
        light=mix(light,sky,mix(air,0.84,wing*0.70));
        float weight=(1.0-trans)*accum.a;
        if(firstT==0.)firstT=t;
        accum.rgb+=light*weight;
        accum.a*=trans;
    }
}

vec4 blissTracePeaks(vec3 rd,float jitter,vec3 sunDir,vec3 sky,vec3 sun,
                     vec3 multi,float limit,inout BlissCloudDecks decks,out float firstT) {
    vec4 accum=vec4(0.,0.,0.,1.);
    firstT=0.0;
    float extinction=blissPeakExtinction();
    if(extinction<=0.0)return accum;
    vec3 ro=cameraPosition;
    ro.xz=blissWorldXZ(ro.xz);
    float low=LAYER1_minHEIGHT;
    float high=low+RANGE_HEIGHT*1.22;
    float entry=0.0,finish=min(blissPeakRange,limit);
    if(abs(rd.y)>1.e-7){
        float t0=(low-ro.y)/rd.y,t1=(high-ro.y)/rd.y;
        entry=max(entry,min(t0,t1));
        finish=min(finish,max(t0,t1));
    } else if(ro.y<low||ro.y>high)return accum;
    if(finish<=entry)return accum;
    #ifdef PEAK_FIXED
        blissPeakMarchCell(accum,firstT,decks,blissGetPeak(vec2(0.)),ro,rd,entry,finish,
                           jitter,sunDir,sky,sun,multi,extinction);
    #else
        vec2 startGrid=blissGridPos(ro.xz);
        vec2 rayGrid=rd.xz*blissRangeAxes;
        vec2 cell=floor((startGrid+rayGrid*entry)/blissPeakSpan+0.5);
        vec2 dir=sign(rayGrid);
        vec2 stride=1.0/max(abs(rayGrid),vec2(1.e-8));
        vec2 boundary=(cell+dir*0.5)*blissPeakSpan;
        vec2 cut=abs(boundary-startGrid)*stride;
        if(abs(rayGrid.x)<1.e-8)cut.x=1.e12;
        if(abs(rayGrid.y)<1.e-8)cut.y=1.e12;
        for(int j=0;j<4;j++){
            float segmentEnd=min(finish,min(cut.x,cut.y));
            blissPeakMarchCell(accum,firstT,decks,blissGetPeak(cell),ro,rd,entry,segmentEnd,
                               jitter,sunDir,sky,sun,multi,extinction);
            if(segmentEnd>=finish||accum.a<0.005)break;
            vec2 advance=step(cut,cut.yx);
            cell+=dir*advance;
            cut+=blissPeakSpan*stride*advance;
            entry=segmentEnd;
        }
    #endif
    return accum;
}
