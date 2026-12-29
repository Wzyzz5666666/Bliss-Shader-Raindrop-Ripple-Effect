# 更新记录 · Changelog

## 1229f · 2026-12-29

- Added world-space cloud mountains with adjustable scale, lighting, shadows and sampling. The main ridge extends into lower banks of cumulus on both sides.
- Staggered neighboring ranges and restored full foreground cloud cover. Improved the view above the clouds and the transition between distant terrain, water and sky.
- Reduced banding on the mountains and in high, thin clouds. Increased sampling along shallow views through the ordinary cumulus layers.
- Updated the recommended preset to use the small cumulus base at Y 150. Render Clouds As Fog follows the pack default.

## 1229a–1229b · 2026-12-29

- Staggered the three ground ripple layers and varied the impact locations. Added Randomize Ground Ripples to switch back to the earlier animation.
- Restored rain-driven cumulus coverage when daily weather is off. Balanced the upper and lower layers at high coverage settings.

## 1228d · 2026-12-28

本次合并 1228 至 1228d 的修复。开关位置和推荐值见 [README](README.md#controls-and-tuning)。

### 1228d · 雨水与群系

- 修复从平原走到沙滩，站定后整片地面的涟漪逐渐消失的问题。旧逻辑按玩家所在的群系编号平滑衰减积水，沙滩和河流也在过滤名单内。现在地形和涟漪合成共用同一套降水判断。
- 新增 `BIOME_RAIN_LIMIT`，默认关闭。开启时，Iris 使用当地降水类型判断能否下雨。关闭时，干燥群系也能在全局降雨时形成积水。两档都会在进入降雪区后逐渐收起地表雨水效果。
- 保留天空遮挡、雨后湿度、雾和季节的原有处理。切换此选项不会改变游戏天气。

### 1228c · 移动中的涟漪

- 在地形阶段记录积水覆盖量和视差造成的深度偏移，在光照阶段还原原始表面位置。开启 POM 后，移动镜头时水纹在地面上的位置更稳定。
- 改善倒影对比度较低时薄层积水的波纹可见度。

### 1228b · 水花与火把

- 新增 `RAIN_SPLASH_REFLECTIONS`，默认关闭。避免把靠近镜头的水花深度当成反射命中位置，减少被拉长的粒子倒影。
- 新增 `PUDDLE_RELIEF`，控制积水下保留的凹凸和视差深度。光影默认 0.25，[Settings.txt](Settings.txt) 采用 0.75。
- 新增 `TORCH_FLICKER`，默认关闭。分开处理火把顶部发光和火焰粒子高亮，改善普通火把、墙上火把和灵魂火把的远近亮度一致性。

### 1228 · 天空、光照与反射

- 修复洞穴雾覆盖天空像素导致洞口和半开放房间外的天空局部发黑。
- 将积水涟漪法线用于镜面反射和薄水层折射。环境光遮蔽与间接光继续使用稳定的材质法线，消除 SSAO 等模式里的黑圈。
- 修正 GTAO 的方块光响应及 SSGI 历史采样边界判断，减少转动镜头时湿地反射的亮度突变。快速转向时画面两侧仍可能短暂泛白。

### English summary

| Build | Changes |
| --- | --- |
| 1228d | Replaced the ground wetness biome ID list with a local precipitation check. The optional biome limit defaults to off. Snowfall areas remain excluded. |
| 1228c | Tracked the original surface through parallax displacement to keep ripples aligned as the camera moves. |
| 1228b | Added splash reflection, surface relief and torch flicker controls. Stabilized torch emission at a distance. |
| 1228 | Fixed sky darkening at cave openings, ripple rings in ambient occlusion and block light response under GTAO. Reduced edge highlights during camera turns. |
