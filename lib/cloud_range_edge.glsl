// In this pass colortex0 is still the sky-view volume. Resolve the edge
// after translucents so water and the opaque shore converge to the same sky.
#ifdef VOXY
    uniform float dhVoxyRenderDistance;
#elif defined DISTANT_HORIZONS
    uniform int dhRenderDistance;
#endif
float blissEmptyAt(vec2 tc) {
    if(any(lessThanEqual(tc,vec2(0.)))||any(greaterThanEqual(tc,RENDER_SCALE)))return 0.;
    #ifdef DISTANT_HORIZONS
        if(texture2D(dhDepthTex,tc).x<1.)return 0.;
    #endif
    return step(1.0,texture2D(depthtex0,tc).x);
}
float blissHorizonWeight(vec2 tc,vec3 delta) {
    float radius=far;
    #ifdef DISTANT_HORIZONS
        radius=max(radius,float(dhRenderDistance));
    #endif
    float horizontal=length(delta.xz);
    vec3 ray=delta/max(1.e-4,length(delta));
    float fade=smoothstep(0.76,0.987,horizontal/max(radius,1.0));
    #ifdef DISTANT_HORIZONS
        // Some saves have only a fraction of the nominal LOD disk cached.
        // Feather the edge of that data only when looking down from high
        // above. A nearer hill or silhouette at eye level remains solid.
        float flight=smoothstep(240.,505.,cameraPosition.y)*smoothstep(0.018,0.093,-ray.y);
        flight*=smoothstep(640.,1450.,horizontal);
        if(flight>0. && fade<1.) {
            vec2 up=(mat3(gbufferModelView)*vec3(0.,1.,0.)).xy;
            up=up/max(length(up),0.001);
            vec2 across=vec2(up.y,-up.x);
            float edge=0.;
            for(int j=0;j<8;j++){
                float d=(float(j)+0.5)/8.;
                vec2 stepUV=texelSize*(1.0+0.044*d*d/texelSize.y);
                vec2 tap=tc+stepUV*up;
                float outside=max(blissEmptyAt(tap), max(blissEmptyAt(tap+stepUV*across),
                                                        blissEmptyAt(tap-stepUV*across)));
                edge+=outside*0.125;
            }
            fade=max(fade,flight*smoothstep(0.04,0.98,edge));
        }
    #endif
    return fade*(1.-smoothstep(0.02,0.21,ray.y));
}

vec3 blissResolveTerrainClouds(vec3 surface,vec2 tc,vec3 delta,float outdoor) {
    float distanceToSurface=length(delta);
    if(distanceToSurface<1.0)return surface;
    vec3 rd=delta/distanceToSurface;
    float border=blissHorizonWeight(tc,delta)*outdoor;
    float noise=interleaved_gradientNoise();
    vec3 result=surface;
    #if defined RAYMARCH_CLOUDS_WITH_FOG && defined TOGGLE_VL_FOG
        if(border<1.0 && cameraPosition.y+max(delta.y,0.)>LAYER0_minHEIGHT) {
            vec3 sunColor=texelFetch2D(colortex4,ivec2(6,37),0).rgb/80.;
            vec3 skyColor=texelFetch2D(colortex4,ivec2(1,37),0).rgb/30.;
            vec3 lightDir=WsunVec*(WsunVec.y>=0.?1.:-1.);
            #ifdef TAA
                noise=blueNoise();
            #endif
            vec4 front=blissCloudScene(rd,distanceToSurface,vec2(interleaved_gradientNoise(),noise),
                                       lightDir,sunColor,skyColor);
            result=surface*front.a+front.rgb;
        }
    #endif
    if(border>0.) {
        vec4 full=texture2D_bicubic_offset(colortex0,tc*CLOUDS_QUALITY,noise,RENDER_SCALE.x);
        vec3 background=skyFromTex(rd,colortex4).rgb/30.;
        result=mix(result,background*full.a+full.rgb,border);
    }
    return result;
}
