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

`backgrounds/` 提供 59 套独立的水景底图（加原版荷塘共 60 套）及 `thumbs/` 缩略图。本次新增荷兰花园、莫斯树庭、龙石峡谷、红树浅湾、蓝洞秘潭、潮汐岩湾、火山黑沙、失落古城、樱影浅池和秋色溪湾，均使用内置 image_gen 按独立提示词生成，再导出 JPEG 和缩略图；完整提示词保存在 `backgrounds/PROMPTS.json`。构图保持俯视水底、外围布景、中央留白，底图不含静态鱼或动物。

21 种鱼的身体与鳍尾由 `art.js` 在项目内程序化绘制；新增鱼的剑形尾、虎纹、楔斑、熊猫眼斑、珍珠星点、蓝金双色和紫金渐变均为实际贴图细节。

## Watch 鱼体纹理

`watch-fish/` 的 8 套透明鱼体和胸鳍由 `scripts/export-watch-fish.swift` 直接调用 App 的 `core.js` / `art.js` 导出，未替换为另画的插图。`manifest.json` 保存花色、种子、鱼体宽度与源文件哈希，供 SpriteKit 连续网格和独立胸鳍使用。PNG 保留透明边缘，身体和尾部使用同一张连续纹理。

手表水面与投喂还复用同一 `art.js` 导出的 `pellet.png`、`glow.png` 和 `ring.png`。水色及焦散强度来自 `themes.js` 的 60 套背景参数；这些原生贴图与鱼体一起由 `scripts/export-watch-fish.swift` 校验来源并刷新。

## 新增鱼缸背景（2026-11-27）

珍珠白沙缸（pearl）、沉船探秘缸（shipwreck）、琉璃蓝晶缸（crystal）、陶罐古韵缸（pottery）、贝壳海景缸（seashell）使用 Codex 内置 image_gen 分别生成，最终 JPEG 位于 `backgrounds/<id>.jpg`，缩略图位于 `backgrounds/thumbs/<id>.jpg`。完整生成提示词见 `backgrounds/AQUARIUM-PROMPTS.json`。统一采用俯视水底、外围造景、中央留白，不含静态鱼或其他动物。

## 完整鱼缸正面背景（2026-11-27）

全景水草缸（glassgarden）、海洋珊瑚缸（reefroom）、沉木生态缸（foresttank）、霓虹观赏缸（neontank）、极简岩景缸（rocktank）由内置 image_gen 独立生成。采用平视完整玻璃鱼缸，呈现上沿水线、左右缸壁、水体空间及底部造景，不使用俯视构图。最终 JPEG 保存为 `backgrounds/<id>.jpg`，缩略图位于 `backgrounds/thumbs/<id>.jpg`，完整提示词见 `backgrounds/FULL-TANK-PROMPTS.json`。


## 三个水景系列（2026-11-27）

背景现按池塘、海底、鱼缸分为三个系列，各 20 幅。新增 30 幅使用内置 image_gen 分别独立生成，完整场景、构图及限制提示词保存在 `backgrounds/SERIES-PROMPTS.json`。新增池塘 14 幅、海底 11 幅均为俯视清水构图，鱼缸 5 幅采用完整玻璃鱼缸正面构图。所有新素材不含静态鱼、文字或界面，中央留出游鱼空间；JPEG 保存于 `backgrounds/<id>.jpg`，缩略图位于 `backgrounds/thumbs/<id>.jpg`。


## 旧鱼缸背景补齐缸体（2026-11-27）

鱼缸系列中的雨林沉木、青山草缸、荷兰花园、莫斯树庭、龙石峡谷、珍珠白沙缸、沉船探秘缸、琉璃蓝晶缸、陶罐古韵缸、贝壳海景缸，共 10 张早期俯视底图，使用内置 image_gen 逐张参考原图改为完整鱼缸正面图。保留各主题原有材质、配色及主要装饰，补齐玻璃缸壁、顶部水线、底沿和水体空间，中央留白供游鱼使用。最终 JPEG 沿用 `backgrounds/<id>.jpg` 及 `backgrounds/thumbs/<id>.jpg`，原 ID 不变。完整提示词见 `backgrounds/TANK-REVISIONS-PROMPTS.json`。此后鱼缸系列 20 张均采用完整正面构图与保留四角的显示方式。


## 新增 20 种鱼体绘制

宝莲灯、红鼻剪刀、黑裙鱼、火焰灯、白云金丝、樱桃灯、一眉道人、丽丽鱼、蜜蜂丽丽、地图鱼、银龙鱼、胡子异型、三间鼠、玻璃猫、皇帝神仙、铜带蝶、泗水玫瑰、青蛙鱼、蓝绿雀鲷、雷达鱼。全部沿用 `art.js` 的程序化鱼体与连续脊柱贴图绘制，没有使用图片代替游动模型。每种有独立轮廓参数、鳍尾形状、底色与特征花纹；新增叠鳞边缘、反光、半透明鱼体、触须、骨甲及鳍膜射线。缩略图与实际水景使用同一鱼体函数。品种资料参考链接见 README 的新增鱼种条目。
