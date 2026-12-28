# Bliss Shader · Raindrop Ripple Effect

This edit of [Bliss Shader](https://github.com/X0nk/Bliss-Shader) keeps the early Bliss palette and adds animated rain ripples on exposed ground, with support for Voxy.

**1228d** keeps ripples in place as you move across a puddle or cross from plains to beach. It fixes dark rings under SSAO and other lighting modes, stops cave fog from blacking out the sky through openings, and stabilizes torch emission. Splash reflections are off by default. The splashes themselves and reflections of nearby buildings remain visible.

Under **Lab PBR → Porosity / Puddles**, adjust **Limit Rain Effects by Biome**, **Splash Reflections** and **Relief Under Puddles**. Both switches default to off. Dry biomes can show puddles during global rain unless the biome limit is on. Both modes exclude snowfall areas. Relief defaults to 0.25 and the preset uses 0.75. **Torch Flicker** is under **Lab PBR → Emissives** and defaults to off.

When packaging the source, place the shader files and resource directories inside `shaders/` so Iris can find `shaders/shaders.properties`. Copy [Settings.txt](Settings.txt) next to the pack in `shaderpacks/` and rename it to match the pack name, including the extension, followed by `.txt`. Keep the terrain render distance at least as long as the shadow distance. The preset uses 512 blocks for shadows.

Fast camera turns can still cause brief highlights near the screen edges on wet ground.

[Changelog](CHANGELOG.md) · [Credits](CREDITS.txt) · [License](LICENSE.md)
