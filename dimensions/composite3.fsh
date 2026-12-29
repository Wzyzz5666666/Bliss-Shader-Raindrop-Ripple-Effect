#include "/lib/settings.glsl"

flat varying vec3 zMults;

flat varying vec2 TAA_Offset;
flat varying vec3 skyGroundColor;

uniform sampler2D noisetex;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D dhDepthTex;
uniform sampler2D dhDepthTex1;


uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D colortex5;
uniform sampler2D colortex6;
uniform sampler2D colortex7;
uniform sampler2D colortex8;
uniform sampler2D colortex9;
uniform sampler2D colortex10;
uniform sampler2D colortex11;
uniform sampler2D colortex12;
uniform sampler2D colortex13;
uniform sampler2D colortex15;
uniform sampler2D colortex18;
uniform vec2 texelSize;

#if defined NETHER_SHADER || defined END_SHADER
  uniform sampler2D colortex4;
#endif

flat varying vec4 lightCol; //main light source color (rgb),used light source(1=sun,-1=moon)
flat varying vec3 WsunVec;

uniform vec3 sunVec;
uniform float frameTimeCounter;
uniform int frameCounter;
uniform float far;
uniform float near;
uniform float farPlane;
uniform float dhNearPlane;
uniform float dhFarPlane;

uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferModelView;
uniform mat4 gbufferPreviousModelView;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferPreviousProjection;
uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;

uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
uniform ivec2 eyeBrightness;
uniform float rainStrength;
uniform float wetness;
uniform float blindness;
uniform float darknessFactor;
uniform float darknessLightFactor;


#include "/lib/waterBump.glsl"
#include "/lib/res_params.glsl"

#ifdef OVERWORLD_SHADER
  #include "/lib/sky_gradient.glsl"
  #include "/lib/lightning_stuff.glsl"
  #include "/lib/volumetricClouds.glsl"
#endif
#ifndef OVERWORLD_SHADER
  #include "/lib/climate_settings.glsl"
#endif


#define diagonal3(m) vec3((m)[0].x, (m)[1].y, m[2].z)
#define  projMAD(m, v) (diagonal3(m) * (v) + (m)[3].xyz)

float ld(float depth) {
    return 1.0 / (zMults.y - depth * zMults.z);		// (-depth * (far - near)) = (2.0 * near)/ld - far - near
}
float luma(vec3 color) {
	return dot(color,vec3(0.21, 0.72, 0.07));
}
vec3 toLinear(vec3 sRGB){
	return sRGB * (sRGB * (sRGB * 0.305306011 + 0.682171111) + 0.012522878);
}
vec3 toScreenSpace(vec3 p) {
	vec4 iProjDiag = vec4(gbufferProjectionInverse[0].x, gbufferProjectionInverse[1].y, gbufferProjectionInverse[2].zw);
    vec3 p3 = p * 2. - 1.;
    vec4 fragposition = iProjDiag * p3.xyzz + gbufferProjectionInverse[3];
    return fragposition.xyz / fragposition.w;
}

#include "/lib/DistantHorizons_projections.glsl"

float DH_ld(float dist) {
    return (2.0 * dhNearPlane) / (dhFarPlane + dhNearPlane - dist * (dhFarPlane - dhNearPlane));
}
float DH_inv_ld (float lindepth){
	return -((2.0*dhNearPlane/lindepth)-dhFarPlane-dhNearPlane)/(dhFarPlane-dhNearPlane);
}
float linearizeDepthFast(const in float depth, const in float near, const in float far) {
    return (near * far) / (depth * (near - far) + far);
}

vec4 BilateralUpscale(sampler2D tex, sampler2D depth, vec2 coord, float referenceDepth){
	// Match composite2's sample at floor(fragCoord)/resolution + 0.5.
	vec2 lowPosition = (coord - 0.5) * VL_RENDER_RESOLUTION;
	ivec2 maxColor = max(ivec2(RENDER_SCALE * VL_RENDER_RESOLUTION / texelSize), ivec2(1)) - 1;
	ivec2 maxDepth = max(ivec2(RENDER_SCALE / texelSize), ivec2(1)) - 1;
	ivec2 center = clamp(ivec2(floor(lowPosition + 0.5)), ivec2(0), maxColor);

	#ifdef DISTANT_HORIZONS
		float diffThreshold = 0.01;
	#else
		float diffThreshold = zMults.x;
	#endif


	vec4 RESULT = vec4(0.0);
	float SUM = 0.0;

	for (int y = -1; y <= 1; ++y) {
		for (int x = -1; x <= 1; ++x) {
			ivec2 sampleColor = center + ivec2(x, y);
			if (any(lessThan(sampleColor, ivec2(0))) || any(greaterThan(sampleColor, maxColor))) continue;
			ivec2 sampleDepth = clamp(ivec2(vec2(sampleColor) / VL_RENDER_RESOLUTION), ivec2(0), maxDepth);
			#ifdef DISTANT_HORIZONS
				float offsetDepth = sqrt(texelFetch2D(depth, sampleDepth, 0).a/65000.0);
			#else
				float offsetDepth = ld(texelFetch2D(depth, sampleDepth, 0).r);
			#endif
			// Reject other surfaces completely, including leaves over open sky.
			if (abs(offsetDepth - referenceDepth) >= diffThreshold) continue;
			vec2 delta = vec2(sampleColor) - lowPosition;
			float weight = exp2(-2.0 * dot(delta, delta));
			RESULT += texelFetch2D(tex, sampleColor, 0) * weight;
			SUM += weight;
		}
	}
	return SUM > 0.0 ? RESULT / SUM : texelFetch2D(tex, center, 0);

}

vec3 decode (vec2 encn){
    vec3 n = vec3(0.0);
    encn = encn * 2.0 - 1.0;
    n.xy = abs(encn);
    n.z = 1.0 - n.x - n.y;
    n.xy = n.z <= 0.0 ? (1.0 - n.yx) * sign(encn) : encn;
    return clamp(normalize(n.xyz),-1.0,1.0);
}
vec2 decodeVec2(float a){
    const vec2 constant1 = 65535. / vec2( 256., 65536.);
    const float constant2 = 256. / 255.;
    return fract( a * constant1 ) * constant2 ;
}

vec3 worldToView(vec3 worldPos) {
    vec4 pos = vec4(worldPos, 0.0);
    pos = gbufferModelView * pos;
    return pos.xyz;
}
float blueNoise(){
  return fract(texelFetch2D(noisetex, ivec2(gl_FragCoord.xy)%512, 0).a + 1.0/1.6180339887 * frameCounter);
}
vec4 blueNoise(vec2 coord){
  return texelFetch2D(colortex6, ivec2(coord )%512  , 0);
}
vec3 normVec (vec3 vec){
	return vec*inversesqrt(dot(vec,vec));
}

float interleaved_gradientNoise(){
	vec2 coord = gl_FragCoord.xy;
	float noise = fract(52.9829189*fract(0.06711056*coord.x + 0.00583715*coord.y));
	return noise;
}
vec3 viewToWorld(vec3 viewPosition) {
    vec4 pos;
    pos.xyz = viewPosition;
    pos.w = 0.0;
    pos = gbufferModelViewInverse * pos;
    return pos.xyz;
}

/// thanks stackoverflow https://stackoverflow.com/questions/944713/help-with-pixel-shader-effect-for-brightness-and-contrast#3027595
void applyContrast(inout vec3 color, float contrast){
  color = ((color - 0.5) * max(contrast, 0.0)) + 0.5;
}

void ApplyDistortion(inout vec2 Texcoord, vec2 TangentNormals, float lineardistance, bool isEntity){

  vec2 UnalteredTexcoord = Texcoord;
  
  float refractionStrength = isEntity ? 0.5 : 1.0;

  // Texcoord = abs(Texcoord + (TangentNormals * clamp((ld(depths.x) - ld(depths.y)) * 0.5,0.0,0.15)) * RENDER_SCALE * refractionStrength );
  Texcoord = abs(Texcoord + (TangentNormals * mix(0.01, 0.1, pow(clamp(1.0-lineardistance/(32*4),0.0,1.0),2))) * RENDER_SCALE * refractionStrength );

  float DistortedAlpha = decodeVec2(texture2D(colortex11,Texcoord).b).g;
  
  if(DistortedAlpha < 0.1) Texcoord = UnalteredTexcoord; // remove distortion on non-translucents
}

#if defined OVERWORLD_SHADER && defined Puddles && DEBUG_VIEW == debug_OFF
// colortex13 holds fog behind transparencies until composite2 reads it.
// The new side of that buffer then holds an opaque hit and a film offset.
vec3 BlissResolvePuddle(vec3 surface, vec2 uv, float depth, vec4 hit) {
	vec2 border = texelSize * 0.5;
	#ifdef Refraction
	if (hit.w > 0.0) {
		vec2 shift = (vec2(mod(hit.w, 32.0), floor(hit.w / 32.0)) - 16.0) * 0.125;
		vec2 target = uv + shift * texelSize;
		if (all(greaterThanEqual(target, border)) && all(lessThanEqual(target, RENDER_SCALE - border))) {
			// Even a subpixel offset can pull sky or foreground into a dark edge.
			// Check the complete bilinear footprint against the opaque surface.
			vec2 center = floor(gl_FragCoord.xy) + shift;
			ivec2 lo = ivec2(floor(center));
			ivec2 hi = ivec2(ceil(center));
			vec4 depths = vec4(texelFetch2D(depthtex1, lo, 0).r, texelFetch2D(depthtex1, hi, 0).r,
				texelFetch2D(depthtex1, ivec2(lo.x, hi.y), 0).r, texelFetch2D(depthtex1, ivec2(hi.x, lo.y), 0).r);
			float distanceZ = linearizeDepthFast(depth, near, far);
			vec4 sampleZ = (near * far) / (depths * (near - far) + far);
			vec4 dz = abs(sampleZ - distanceZ);
			float gap = max(max(dz.x, dz.y), max(dz.z, dz.w)) / max(distanceZ, 0.1);
			float sameSurface = 1.0 - smoothstep(0.012, 0.04, gap);
			if (all(lessThan(depths, vec4(1.0))) && sameSurface > 0.0 && texelFetch2D(colortex7, ivec2(target / texelSize), 0).a == 0.0) {
				surface = mix(surface, texture2D(colortex3, target).rgb, sameSurface);
			}
		}
	}
	#endif
	if (hit.z > 0.0) {
		vec2 reflectedUV = clamp(hit.xy * 0.5 + 0.5, border, RENDER_SCALE - border);
		surface = mix(surface, texture2D(colortex3, reflectedUV).rgb, hit.z);
	}
	return surface;
}
#endif

uniform float eyeAltitude;

#ifdef BLISS_RANGE_EDGE
    uniform sampler2D colortex16;
    #include "/lib/cloud_range_edge.glsl"
    #define BLISS_VL_TEXTURE colortex16
#else
    #define BLISS_VL_TEXTURE colortex0
#endif

void main() {
  /* RENDERTARGETS:7,3,17 */

	////// --------------- SETUP STUFF --------------- //////
  vec2 texcoord = gl_FragCoord.xy*texelSize;

  float z = texture2D(depthtex0,texcoord).x;
  float z2 = texture2D(depthtex1,texcoord).x;
  float frDepth = ld(z);

	float swappedDepth = z;

	#ifdef DISTANT_HORIZONS
    float DH_depth0 = texture2D(dhDepthTex,texcoord).x;
		float depthOpaque = z;
		float depthOpaqueL = linearizeDepthFast(depthOpaque, near, farPlane);
		
		float dhDepthOpaque = DH_depth0;
		float dhDepthOpaqueL = linearizeDepthFast(dhDepthOpaque, dhNearPlane, dhFarPlane);
	  if (depthOpaque >= 1.0 || (dhDepthOpaqueL < depthOpaqueL && dhDepthOpaque > 0.0)){
		  depthOpaque = dhDepthOpaque;
		  depthOpaqueL = dhDepthOpaqueL;
		}

		swappedDepth = depthOpaque;

	#else
		float DH_depth0 = 0.0;
	#endif

	vec3 fragpos = toScreenSpace_DH(texcoord/RENDER_SCALE-vec2(TAA_Offset)*texelSize*0.5, z, DH_depth0);
  
	// vec3 fragpos = toScreenSpace(vec3(texcoord/RENDER_SCALE-vec2(TAA_Offset)*texelSize*0.5,z));
	vec3 p3 = mat3(gbufferModelViewInverse) * fragpos;
	vec3 np3 = normVec(p3);

  float linearDistance = length(p3);
  float linearDistance_cylinder = length(p3.xz);

	float lightleakfix = clamp(pow(eyeBrightnessSmooth.y/240.,2) ,0.0,1.0);
	float lightleakfixfast = clamp(eyeBrightness.y/240.,0.0,1.0);

	////// --------------- UNPACK TRANSLUCENT GBUFFERS --------------- //////
	vec3 data = texture2D(colortex11,texcoord).rgb;
	vec4 unpack0 =  vec4(decodeVec2(data.r),decodeVec2(data.g)) ;
	vec4 unpack1 = vec4(decodeVec2(data.b),0,0) ;
	
	vec4 albedo = vec4(unpack0.ba,unpack1.rg);
	vec2 tangentNormals = unpack0.xy*2.0-1.0;

  if(albedo.a < 0.01) tangentNormals = vec2(0.0);

  vec4 TranslucentShader = texture2D(colortex2, texcoord);

	////// --------------- UNPACK MISC --------------- //////
  float trpData = texture2D(colortex7,texcoord).a;

	////// --------------- MASKS/BOOLEANS --------------- //////
  bool iswater = trpData > 0.99;
  bool isTranslucentEntity = abs(trpData-0.1) < 0.01;	
  float translucentAlpha = trpData;



  ////// --------------- get volumetrics
  #ifdef TOGGLE_VL_FOG
    #ifdef DISTANT_HORIZONS
      vec4 vl = BilateralUpscale(BLISS_VL_TEXTURE, colortex12, gl_FragCoord.xy, sqrt(texture2D(colortex12,texcoord).a/65000.0));
    #else
      vec4 vl = BilateralUpscale(BLISS_VL_TEXTURE, depthtex0, gl_FragCoord.xy, frDepth);
    #endif
  #else
    vec4 vl = vec4(0,0,0,1);
  #endif

  float bloomyFogMult = 1.0;

  ////// --------------- distort texcoords as a refraction effect
  vec2 refractedCoord = texcoord;
  #ifdef Refraction
    ApplyDistortion(refractedCoord, tangentNormals, linearDistance, isTranslucentEntity);
  #endif
  
  ////// --------------- MAIN COLOR BUFFER
  vec3 color = texture2D(colortex3, refractedCoord).rgb;
  #if defined OVERWORLD_SHADER && defined Puddles && DEBUG_VIEW == debug_OFF
    if (trpData == 0.0 && z2 < 1.0 && max(rainStrength, wetness) > 0.001) {
      vec4 hit = texelFetch2D(colortex13, ivec2(gl_FragCoord.xy), 0);
      color = BlissResolvePuddle(color, texcoord, z2, hit);
    }
  #endif


  ////// --------------- BLEND TRANSLUCENT GBUFFERS 
  //////////// and do border fog on opaque and translucents

  #if defined BorderFog && !defined BLISS_RANGE_EDGE

    #ifdef DISTANT_HORIZONS
      float fog = 1.0 - pow(1.0-pow(1.0-min(max(1.0 - linearDistance_cylinder / dhFarPlane,0.0)*3.0,1.0),2.0),2.0);
    #else
    	float fog =  1.0 - pow(1.0-pow(1.0-min(max(1.0 - linearDistance_cylinder / far,0.0)*5.0,1.0),2.0),2.0);
    #endif

    fog *= exp(-10.0 * pow(clamp(np3.y,0.0,1.0)*4.0,2.0));
    if(swappedDepth >= 1.0 || isEyeInWater != 0) fog = 0.0;
    
    if(lightleakfixfast < 1.0) fog *= lightleakfix;
  
    #ifdef SKY_GROUND
      vec3 borderFogColor = skyGroundColor;
    #else
     vec3 borderFogColor = skyFromTex(np3, colortex4)/30.0;
    #endif

    color.rgb = mix(color.rgb, borderFogColor, fog);
  #endif

	vec3 particleMask = texelFetch2D(colortex18, ivec2(gl_FragCoord.xy), 0).rgb;
	bool particlePixel = particleMask.r > 0.5;
	#ifdef BLOOMY_PARTICLES
		bloomyFogMult *= 1.0 - 0.25 * particleMask.b;
	#endif
	vec3 reflectionColor = color;

  if (TranslucentShader.a > 0.0){
		vec3 colorBeforeTranslucents = color;
		#ifdef Glass_Tint
      if(!iswater) color *= normalize(albedo.rgb+0.0001)*0.9+0.1;
    #endif

    color = color*(1.0-TranslucentShader.a) + TranslucentShader.rgb; 

    #if defined BorderFog && !defined BLISS_RANGE_EDGE
      color.rgb = mix(color.rgb, borderFogColor, fog);
    #endif

	// Keep particle color out of the history used by block reflections.
	// Their current-frame color remains in `color` for the normal image.
	if (particlePixel) {
		reflectionColor = colorBeforeTranslucents;
	} else {
		reflectionColor = color;
	}
  }

  #ifdef BLISS_RANGE_EDGE
    if(swappedDepth<1.0 && isEyeInWater==0){
        color=blissResolveTerrainClouds(color,texcoord,p3,lightleakfixfast<1.0?lightleakfix:1.);
    }
  #endif

////// --------------- VARIOUS FOG EFFECTS (behind volumetric fog)
//////////// blindness, nightvision, liquid fogs and misc fogs

#if defined OVERWORLD_SHADER && defined CAVE_FOG
    // A clear depth in both terrain layers is open sky, even from a dark room.
    if (swappedDepth < 1.0 && isEyeInWater == 0 && eyeAltitude < 1500 && lightleakfix < 1.0){

      float cavefog = clamp( pow(linearDistance / far, CaveFogFallOff) ,0.0,1.0);
      cavefog = cavefog*0.95 + clamp( pow(1.0 - exp((linearDistance / far) * -5), 2.0) ,0.0,1.0)*0.05;

  	  cavefog *= exp(-30.0*(pow(clamp(np3.y-0.5,0.0,1.0),2.0))); // Thin the fog on high terrain.

      vec3 cavefogCol = vec3(CaveFogColor_R, CaveFogColor_G, CaveFogColor_B);
      cavefogCol *= clamp( exp(clamp(np3.y * 0.5 + 0.5,0,1) * -3.0)  ,0.0,1.0); // apply a vertical gradient to the fog color

      #ifdef PER_BIOME_ENVIRONMENT
        BiomeFogColor(cavefogCol);
      #endif

      color.rgb = mix(color.rgb,  cavefogCol,  cavefog * (1-lightleakfix));
    }
#endif

////// --------------- Distance fog for the end shader
#ifdef END_SHADER
    if (isEyeInWater == 0){
      vec3 hazeColor = vec3(0.3,0.75,1.0) * 0.3;

      float hazeDensity = clamp(1.0 - linearDistance / max(far, 32.0 * 24.0),0.0,1.0);
      color.rgb = mix(hazeColor,  color.rgb,  hazeDensity) ; 
    }
#endif

////// --------------- underwater fog
  if (isEyeInWater == 1){
    float dirtAmount = Dirt_Amount + 0.01;
    vec3 waterEpsilon = vec3(Water_Absorb_R, Water_Absorb_G, Water_Absorb_B);
    vec3 dirtEpsilon = vec3(Dirt_Absorb_R, Dirt_Absorb_G, Dirt_Absorb_B);
    vec3 totEpsilon = dirtEpsilon*dirtAmount + waterEpsilon;

    vec3 absorbColor = exp(-totEpsilon*linearDistance);
    vec3 maxAbsorb = exp(-8.0 * totEpsilon);

    #ifdef OVERWORLD_SHADER
    
      linearDistance = length(vec3(p3.x,max(-p3.y,0.0),p3.z));
      float fogfade =  exp(-0.001*(linearDistance*linearDistance));
      vec3 thresholdAbsorbedColor = mix(maxAbsorb, absorbColor, clamp(dot(absorbColor,vec3(0.33333)),0.0,1.0));
      color.rgb = mix(vec3(1.0) * clamp(WsunVec.y,0,1) * pow(normalize(np3).y*0.3+0.7,1.5) * maxAbsorb, color.rgb * thresholdAbsorbedColor, clamp(fogfade,0.0,1.0));
    
    #else
   
      color.rgb *= absorbColor;
      
    #endif
    
    bloomyFogMult *= 0.4;
  }

////// --------------- BLEND FOG INTO SCENE
//////////// apply VL fog over opaque and translucents
  color *= vl.a;
  color += vl.rgb;
  bloomyFogMult *= vl.a;
  
////// --------------- VARIOUS FOG EFFECTS (in front of volumetric fog)
//////////// blindness, nightvision, liquid fogs and misc fogs

  ////// --------------- bloomy rain effect
  #ifdef OVERWORLD_SHADER
    // Weather is rendered without depth testing, so consume the exact pixel
    // written by gbuffers_weather instead of filtering the rain mask between
    // neighboring pixels. This avoids Voxy/TAA turning dense drops into moire.
    vec4 rainDrops = texelFetch2D(colortex9, ivec2(gl_FragCoord.xy), 0);
    float rainDropAlpha = clamp(rainDrops.a, 0.0, 1.0);
    float rainDropOpacity = clamp(RAIN_DROP_OPACITY, 0.0, 1.0);
    float visibleRainAlpha = rainDropAlpha * rainDropOpacity;
    if (visibleRainAlpha > 0.001) {
      float rainDropVisibility = clamp(1.0 - pow(visibleRainAlpha * 5.0, 2.0), 0.0, 1.0);
      // Blend the final precipitation mask instead of scaling its source alpha.
      // This keeps the slider perceptually useful even for fully opaque drops.
      bloomyFogMult *= mix(1.0, rainDropVisibility, rainDropOpacity);
      // Match Eclipse's subtle particle-albedo contribution while keeping the
      // existing Bliss slider as the single rain-visibility control.
      color.rgb += rainDrops.rgb * visibleRainAlpha * 0.25;
    }
  #endif
  
////// --------------- lava.
  if (isEyeInWater == 2){
    color.rgb = vec3(4.0,0.5,0.1);
  }

///////// --------------- powdered snow
  if (isEyeInWater == 3){
    color.rgb = mix(color.rgb,vec3(10,15,20),clamp(linearDistance*0.5,0.,1.));
    bloomyFogMult = 0.0;
  }

////// --------------- blidnesss
  color.rgb *= mix(1.0,clamp( exp(pow(linearDistance*(blindness*0.2),2) * -5),0.,1.)   ,    blindness);

//////// --------------- darkness effect
  color.rgb *= mix(1.0, (1.0-darknessLightFactor*2.0) * clamp(1.0-pow(length(fragpos)*(darknessFactor*0.07),2.0),0.0,1.0), darknessFactor);
  
////// --------------- FINALIZE
  #ifdef display_LUT
    vec3 thingy = texelFetch2D(colortex4,ivec2(gl_FragCoord.xy),0).rgb / 30;

    if(luma(thingy) > 0.0){
      color.rgb =  thingy;
      vl.a = 1.0;
    }
  #endif
// color.rgb = vec3(1) * sqrt(texture2D(colortex12,texcoord).a/65000.0);

	if (!particlePixel) reflectionColor = color;

  gl_FragData[0].r = bloomyFogMult; // pass fog alpha so bloom can do bloomy fog
  gl_FragData[1].rgb = clamp(color.rgb, 0.0,68000.0);
  gl_FragData[2] = vec4(clamp(reflectionColor, 0.0, 68000.0), 1.0);

  // gl_FragData[1].rgb = vec3(1) * sqrt(texelFetch2D(colortex12,ivec2(gl_FragCoord.xy),0).a/65000.0);

  // gl_FragData[1].rgb = vl.rgb;
}
