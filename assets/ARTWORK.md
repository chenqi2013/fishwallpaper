# 池塘美术来源

- 工具：Codex 内置 imagegen（未使用 API / CLI 回退）
- 输出：`assets/pond.png`（原图）；运行时使用压缩后的 `assets/pond.jpg` 及其内嵌版本 `assets/pond-data.js`
- 用途：锦鲤池塘的静态水底、荷叶与荷花背景；锦鲤、乌龟、蝴蝶等贴图由 `art.js` 程序化绘制，水波、焦散与天气由 WebGL 着色器生成。
- 未使用视频截图或原作者的素材作为生成输入。

## 最终生成提示词

Use case: stylized-concept. Asset type: full-screen landscape 16:9 background for an interactive top-down koi pond desktop wallpaper. Create an exquisite tranquil shallow Chinese garden pond seen from PERFECTLY VERTICAL OVERHEAD, orthographic view. Wide 16:9 image. Soft pale jade-green translucent water, beautiful natural fine mottled sand and blue-grey stones visible underwater, subtle caustic sun patterns and organic moss textures. A few natural clusters of olive green lily pads and delicate pale pink lotus blossoms hugging the far left lower corner and right edges, small submerged rocks around perimeter. Center 75% is open pale green water with understated underwater texture to clearly show animated fish added later. Quiet, painterly naturalistic game art with rich detail, restrained muted jade and sage palette, soft warm afternoon light, refined East Asian atmosphere. No fish, no turtles, no butterflies, no animals, no text, no UI, no borders, no people, no perspective horizon, no large foreground objects. Fill every pixel with pond, no dry land. 2560x1440 landscape composition.


## Aqualume 应用图标

应用图标使用内置 image_gen 全新生成，原图、完整提示词和工具说明见 `branding/`。平台尺寸由 `scripts/prepare-icons.swift` 导出；不再使用荷塘照片作为启动图标。

## 水景背景

`backgrounds/` 提供 19 套独立的水下底图（加原版荷塘共 20 套）及 `thumbs/` 缩略图。本次新增荷兰花园、莫斯树庭、龙石峡谷、红树浅湾、蓝洞秘潭、潮汐岩湾、火山黑沙、失落古城、樱影浅池和秋色溪湾，均使用内置 image_gen 按独立提示词生成，再导出 JPEG 和缩略图；完整提示词保存在 `backgrounds/PROMPTS.json`。构图保持俯视水底、外围布景、中央留白，底图不含静态鱼或动物。

21 种鱼的身体与鳍尾由 `art.js` 在项目内程序化绘制；新增鱼的剑形尾、虎纹、楔斑、熊猫眼斑、珍珠星点、蓝金双色和紫金渐变均为实际贴图细节。

## Watch 鱼体纹理

`watch-fish/` 的 8 套透明鱼体和胸鳍由 `scripts/export-watch-fish.swift` 直接调用 App 的 `core.js` / `art.js` 导出，未替换为另画的插图。`manifest.json` 保存花色、种子、鱼体宽度与源文件哈希，供 SpriteKit 连续网格和独立胸鳍使用。PNG 保留透明边缘，身体和尾部使用同一张连续纹理。

手表水面与投喂还复用同一 `art.js` 导出的 `pellet.png`、`glow.png` 和 `ring.png`。水色及焦散强度来自 `themes.js` 的 20 套背景参数；这些原生贴图与鱼体一起由 `scripts/export-watch-fish.swift` 校验来源并刷新。
