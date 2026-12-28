# Bliss Shader · Raindrop Ripple Effect

基于 [X0nk 的 Bliss Shader](https://github.com/X0nk/Bliss-Shader) 早期版本开发，保留原有色调，为露天积水加入动态雨滴涟漪，并适配 Voxy。这个版本里，站在平原和沙滩的交界处看同一片水坑，雨还在下，水纹就会继续扩散。

[1228d 更新记录](CHANGELOG.md) · [推荐配置](Settings.txt) · [English](#english)

> 🤣 作者留言「我自豪地宣称使用了gpt6.3astra！」

## 1228d 有哪些变化

- **雨天看地面**　修复 SSAO 等模式下的黑圈，以及走过群系边界后水纹逐渐消失的问题。开启视差贴图（POM）时，涟漪也能跟住同一块地面。
- **看水坑里的倒影**　默认过滤被错误拉长的水花倒影，保留水花本体和周围建筑的倒影。
- **从暗处看天空**　修复从洞口或半开放房间向外看时，部分天空突然变黑的问题。
- **远近看火把**　普通火把和灵魂火把的发光更稳定，喜欢火焰明暗变化时仍可开启闪烁。

## 设置

光影设置中，前三项在 **Lab PBR → 孔隙率/水坑**，最后一项在 **Lab PBR → 发光效果**。

| 选项 | 光影默认 | [推荐配置](Settings.txt) | 调整效果 |
| --- | --- | --- | --- |
| 按群系限制雨水效果 | 关 | 关 | 关闭时，全局下雨也能在干燥群系形成积水。开启时，只在当地可降雨的位置生效。两档都排除降雪区。 |
| 水花倒影 | 关 | 关 | 开启后恢复原有粒子绘制顺序，可能再次出现拉长的倒影。 |
| 水坑下的地面起伏 | 0.25 | **0.75** | 调低让积水表面更平整，调高保留更多材质凹凸。干地不受影响。 |
| 火把闪烁 | 关 | 关 | 开启后恢复火焰粒子带来的亮度变化。 |

群系开关只控制地表雨水效果。屋顶遮挡、天气本身、雨雪粒子和季节仍由原有逻辑处理。

**使用推荐配置**　仓库根目录存放着色器源码。使用 Iris 时，光影包内应有 `shaders/shaders.properties`。若从源码组装光影包，请将根目录的着色器文件和资源目录放入 `shaders/`。把 [Settings.txt](Settings.txt) 复制到游戏的 `shaderpacks` 目录，与光影包并排放置。比如光影包叫 `Bliss-Shader-DH-R-1228d.zip`，配置就叫 `Bliss-Shader-DH-R-1228d.zip.txt`。已有自定义配置时请先备份。

推荐配置使用 SSAO，阴影距离为 512 格。请让区块渲染距离覆盖阴影距离，或按实际视距调低阴影距离。

**已知问题**　快速转动视角时，屏幕两侧的湿地偶尔仍会泛白。

## English

This edit of [Bliss Shader](https://github.com/X0nk/Bliss-Shader) keeps the early Bliss palette and adds animated rain ripples on exposed ground, with support for Voxy.

**1228d** keeps ripples in place as you move across a puddle or cross from plains to beach. It fixes dark rings under SSAO and other lighting modes, stops cave fog from blacking out the sky through openings, and stabilizes torch emission. Splash reflections are off by default. The splashes themselves and reflections of nearby buildings remain visible.

Under **Lab PBR → Porosity / Puddles**, adjust **Limit Rain Effects by Biome**, **Splash Reflections** and **Relief Under Puddles**. Both switches default to off. Dry biomes can show puddles during global rain unless the biome limit is on. Both modes exclude snowfall areas. Relief defaults to 0.25 and the preset uses 0.75. **Torch Flicker** is under **Lab PBR → Emissives** and defaults to off.

When packaging the source, place the shader files and resource directories inside `shaders/` so Iris can find `shaders/shaders.properties`. Copy [Settings.txt](Settings.txt) next to the pack in `shaderpacks/` and rename it to match the pack name, including the extension, followed by `.txt`. Keep the terrain render distance at least as long as the shadow distance. The preset uses 512 blocks for shadows.

Fast camera turns can still cause brief highlights near the screen edges on wet ground.

[Changelog](CHANGELOG.md) · [Credits](CREDITS.txt) · [License](LICENSE.md)
