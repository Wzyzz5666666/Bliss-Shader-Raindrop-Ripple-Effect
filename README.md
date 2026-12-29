# Bliss Shader · Raindrop Ripple Effect

This fork of [X0nk's Bliss Shader](https://github.com/X0nk/Bliss-Shader) keeps the outdoor colors, soft volumetric clouds and long shafts of sunlight of the early Bliss build. It adds rain ripples, support for Voxy and mountain-sized banks of cumulus that you can fly up to and through.

**Build 1229f** · [Recommended settings](Settings.txt) · [Changelog](CHANGELOG.md) · [Credits](CREDITS.txt) · [License](LICENSE.md)

## Try it in game

1. Put the shader files and resource directories from the repository root inside a folder called `shaders`. If you zip the pack, check that `shaders/shaders.properties` is directly inside the archive. The GitHub source ZIP has an extra directory around the files.
2. Place the pack in `shaderpacks`. Copy [Settings.txt](Settings.txt) alongside it and rename the file to match the pack name plus `.txt`. For example, use `Bliss-Shader-DH-R-1229f.zip.txt` with `Bliss-Shader-DH-R-1229f.zip`. Back up any existing preset first.
3. Select the pack in Iris. The preset uses a 512-block shadow distance. Keep the terrain render distance at least that long or lower the shadow distance.

**To find the first cloud range**, look north and a little east from near the world origin at X 0, Z 0. Look up about 10–15° to start. At sunset, watch the lower clouds cross the sunlit ridge. A second range lies far to the southeast. From the ground you may see only its tip.

For a repeatable view, enable **Fixed Origin Preview** under **Cloud Settings → Cloud Mountains** and look north from X 0, Z 60000. Turn it off to restore the natural distribution.

## What changed from the original Bliss build

### Cloud mountains and weather

- **World-scale cloud ranges.** A broad base rises into a tapered summit, with offset secondary peaks, saddles and long banks of smaller clouds at both ends. The ranges use the Bliss noise texture and lighting model, so their edges soften into the surrounding haze.
- **Distance and motion.** Each system has a world position, orientation and growth cycle. Adjacent ranges are staggered. Their visibility extends beyond loaded terrain, and their positions stay consistent when Iris shifts the camera origin or you teleport.
- **Natural occlusion.** Ordinary clouds can hide part or all of a distant mountain. The renderer inserts the small cumulus, large cumulus and high cloud layers at their respective depths along the view ray. Flying above the lower layers reveals the cloud tops.
- **Sunlight and shadows.** Upper slopes catch more skylight and turn gold near sunset. The extra scattered light fades at night. Cloud mountains shade the ground and affect light shafts, with a separate control for shadow strength.
- **Rain coverage.** Small and large cumulus now respond to rain even with daily weather disabled. The upper deck fills more of the gaps at high coverage settings, while the lower deck keeps its relief. Cloud shadows and in-cloud fog use the same weather signal.
- **High-altitude views.** Smoother interpolation across four noise slices and different sampling directions at each scale reduce streaks on cloud faces. Shallow rays sample the foreground more densely. Filtering the high cloud layer reduces fine horizontal lines.
- **Horizon blending.** Distant water and land blend toward the same sky. When flying above partially loaded distant terrain, the outer edge of the available data fades more gradually.

### Rain, puddles and water

- **Animated impacts.** Rain produces expanding rings on exposed wet ground and water. The ripple animation draws on the approach used by ITT Next. Ground coverage depends on surface slope, exposure to the sky, rain and lingering wetness.
- **Less repetition.** Three staggered animation layers vary the location, direction and timing of impacts. The transitions overlap so ripples do not all restart together. Turning off **Randomize Ground Ripples** restores the earlier loop on land without changing open water.
- **Material detail.** Puddles affect reflections and thin-film refraction. You can control their size, coverage and how much of the underlying surface relief remains visible. Parallax occlusion mapping now keeps ripples anchored as the camera moves.
- **Water from both sides.** Ripple normals affect the view across the surface and the refracted view from underwater. Rain and snow particle opacity can be adjusted independently of ground wetness.
- **Biome boundaries.** Ripples no longer fade away when you stand on a beach during rain. The optional biome limit uses local precipitation. With it off, global rain can wet exposed surfaces in dry biomes. Both modes exclude snowfall areas. End portals stay dry.
- **Splash reflections.** The default particle order keeps nearby splashes from stretching into long reflections. Splashes themselves and reflected buildings remain visible.

### Distant terrain, reflections and lighting

- **Voxy integration.** Opaque and translucent distant terrain use the Bliss rendering pipeline. Distant water and glass support sky, sunlight and screen-space reflections. Foliage and other soft materials retain their subsurface scattering masks. Water ripples also work on distant surfaces.
- **Distant Horizons and Voxy fog.** Volumetric fog stops at the visible terrain range. This reduces noise and flickering in distant light shafts. Voxy's render distance is read in blocks.
- **Reflections and ambient occlusion.** Wet surfaces use the rippled normal for highlights, reflections and refraction while ambient occlusion and indirect lighting use a stable surface normal. This removes dark rings under SSAO. Reflection history and SSGI check screen boundaries to reduce bright streaks during camera turns. GTAO responds correctly to block light.
- **Sky and moon.** Cave fog no longer blacks out the sky through openings. The vanilla moon can appear alongside procedural stars, with the moon texture kept clear of the sky's dithering pattern.
- **Torches.** Regular torches, wall torches and soul torches have steadier emission at a distance. Flame flicker is optional.
- **Menus.** The new controls include English, Simplified Chinese, Brazilian Portuguese and Russian labels and descriptions.

## Controls and tuning

Cloud mountains require **Volumetric Clouds** and **Large Cumulus Clouds**. Turn **Cloud Mountains** off to return to the regular cloud layers.

| Cloud Mountains setting | Default | What it controls |
| --- | ---: | --- |
| Summit Height | 64,000 blocks | Height above the large cumulus base, with variation from growth and weather |
| Main ridge length | 262,144 blocks | The main group of peaks. Low cloud banks extend beyond both ends |
| Spacing | 786,432 blocks | Region size and room for the outer banks |
| Ray Steps | 128 | Maximum samples per range. Try 88 to reduce GPU load |
| Range Shadows | 0.30 | Additional shading from cloud mountains. Set to zero to disable it |
| Range reflectance | 1.0 | Extra daylight scattered by the range. Set to zero for the original lighting response |

The recommended preset uses **Coverage When Raining** at 2.0 and places the small and large cumulus bases at Y 150 and Y 520. Set the small cumulus base to Y 260 for the higher foreground layer in the original 1229f pack preset. **Render Clouds As Fog** is optional.

| Menu | Controls |
| --- | --- |
| Lab PBR → Porosity / Puddles | Puddle size, coverage and relief, biome limits, splash reflections, ripple intensity, speed, diffuse contribution, smoothing and randomization |
| Lab PBR → Emissives | Torch Flicker |
| Voxy settings | Water and glass reflections, reflection quality and subsurface scattering |

**Relief Under Puddles** defaults to 0.25 and the preset uses 0.75. **Limit Rain Effects by Biome**, **Splash Reflections** and **Torch Flicker** default to off. Setting **Voxy reflection quality** to zero skips the screen-space trace while retaining sky reflections.

**Known limitation.** Fast turns can still produce brief highlights near the screen edges on wet ground.

---

Developed with help from GPT-6.3astra.
