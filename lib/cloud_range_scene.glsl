// Each layer keeps its own lateral visibility, independent of any mountain.
// The sampling interval is clipped to the scene before computing its depth.
BlissDeck blissDeck(int layer,float low,float high,float density,vec3 rd,float limit,
                    vec2 jitter,vec3 sunDir,vec3 sky,vec3 sun,vec3 multi,int quality) {
    float y=cameraPosition.y;
    float entry=0.,exitT=limit;
    if(abs(rd.y)>1.e-7){
        float a=(low-y)/rd.y,b=(high-y)/rd.y;
        entry=max(min(a,b),0.);
        exitT=min(max(a,b),limit);
    } else if(y<low||y>high)return blissEmptyDeck();
    float lateral=entry*length(rd.xz);
    float above=max(0.,y-high);
    float fade=1.-smoothstep(3000.+above*0.5,12800.+above*2.6,lateral);
    if(layer==2)fade=1.-smoothstep(12000.+above*0.5,46000.+above*2.6,lateral);
    if(exitT<=entry||fade<=0.)return blissEmptyDeck();
    float span=min(exitT-entry,layer==2?1200.:3100.);
    vec4 cloud;
    if(layer==2){
        // Filter the native high veil over the footprint of a thin cloud
        // bank. A grazing ray otherwise compresses the 2D field into lines.
        float mid=entry+0.5*span;
        float radius=min(86./max(abs(rd.y),0.025),min(0.12*mid,0.48*(limit-mid)));
        float count=clamp(radius*length(rd.xz)/78.,1.,16.);
        int n=int(ceil(count));
        cloud=vec4(0.);
        float sum=0.;
        // New taps enter with zero weight as the angle changes.
        for(int i=1-n;i<n;i++){
            float t=float(i)/count;
            float w=1.-t*t;
            vec3 at=cameraPosition+rd*mid;
            at.xz+=rd.xz*(radius*t);
            cloud+=w*renderLayer(2,at,rd,min(105.,6.66/max(abs(rd.y),0.025)),jitter.x,
                                 1,low,high,sunDir,density,sky,sun,multi,sun,1.,false);
            sum+=w;
        }
        cloud/=sum;
    }else{
        // A shallow ray can spend kilometres in a 100-block layer. Keep
        // the sample spacing fine enough to resolve its individual banks.
        quality+=int(10.*smoothstep(120.,400.,span)+span/28.);
        float ds=span/float(quality);
        vec3 at=cameraPosition+rd*(entry+jitter.y*ds);
        cloud=renderLayer(layer,at,rd*ds,ds,jitter.x,quality,low,high,sunDir,
                          density,sky,sun,multi,sun,1.,false);
    }
    vec4 layerCloud=vec4(cloud.rgb*fade,1.-(1.-cloud.a)*fade);
    return BlissDeck(layerCloud,entry+0.5*span);
}

BlissCloudDecks blissBuildDecks(vec3 rd,float limit,vec2 jitter,vec3 sunDir,
                                vec3 sky,vec3 sun,vec3 multi) {
    int quality=max(4,int(clamp(float(maxIT_clouds)/sqrt(exp2(rd.y)),4.,float(maxIT))));
    BlissCloudDecks decks=blissClearDecks();
    #ifdef CloudLayer0
        decks.first=blissDeck(0,LAYER0_minHEIGHT,LAYER0_maxHEIGHT,LAYER0_DENSITY,
                              rd,limit,jitter,sunDir,sky,sun,multi,quality);
    #endif
    decks.middle=blissDeck(1,LAYER1_minHEIGHT,LAYER1_maxHEIGHT,LAYER1_DENSITY,
                           rd,limit,jitter,sunDir,sky,sun,multi,quality);
    #ifdef CloudLayer2
        decks.last=blissDeck(2,LAYER2_HEIGHT,LAYER2_HEIGHT+12.,LAYER2_DENSITY,
                             rd,limit,jitter,sunDir,sky,sun,multi,quality);
    #endif
    // Layer altitudes can be changed individually, and the eye can be inside one.
    blissOrderPair(decks.first,decks.middle);
    blissOrderPair(decks.middle,decks.last);
    blissOrderPair(decks.first,decks.middle);
    return decks;
}

vec4 blissCloudScene(vec3 rd,float limit,vec2 jitter,vec3 sunDir,vec3 light,vec3 sky) {
    if(limit<=0.)return vec4(0.,0.,0.,1.);
    sunDir.y=max(sunDir.y,0.0001);
    float cosine=clamp(dot(sunDir,rd),-1.,1.);
    vec3 rC=vec3(sky_coefficientRayleighR*1e-6,sky_coefficientRayleighG*1e-5,sky_coefficientRayleighB*1e-5)*3.;
    vec3 scatter=exp(-10000.*rC*exp(-5.*abs(rd.y)));
    vec3 sun=light*(phaseg(cosine,0.75)*3.14)*scatter;
    vec3 multi=light*((phaseg(cosine,0.35)+0.5*phaseg(-cosine,0.35))*3.14)*scatter;
    BlissCloudDecks decks=blissBuildDecks(rd,limit,jitter,sunDir,sky,sun,multi);
    float firstT;
    vec4 accum=blissTracePeaks(rd,jitter.y,sunDir,sky,sun,multi,limit,decks,firstT);
    blissApplyDecks(accum,decks,limit);
    return accum;
}
