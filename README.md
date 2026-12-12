<p align="center"><img src="assets/app-icon-macos.png" width="128" alt="Aqualume图标"></p>

<h1 align="center">Aqualume</h1>

<p align="center">随身水族馆：11 种观赏鱼、10 套水景，调整数量、大小和颜色，轻点投喂，静享水下光影。<br>
macOS · Windows · Android 动态壁纸，也能在浏览器和 Wallpaper Engine 里运行。</p>

<p align="center"><a href="https://github.com/moli-xia/fishwallpaper/releases/latest"><b>⬇ 下载最新版本</b></a></p>

![macOS 桌面上的晴日池塘](docs/screenshots/macos-sunny.jpg)

| 多云：云影移过，遮住处变暗、移走后阳光和焦散回来 | 雨天：荷叶积水、水珠、雨雾与涟漪 |
| --- | --- |
| ![多云](docs/screenshots/macos-cloudy.jpg) | ![下雨](docs/screenshots/macos-rain.jpg) |
| ![雨中荷叶特写](docs/screenshots/rain-lotus.jpg) | ![鱼影](docs/screenshots/fish-shadows.jpg) |
| 雨中荷叶：叶心积起的一汪雨水、珠状水滴 | 晴天：鱼和乌龟在池底投下青绿色的影子 |

| 41 种可管理观赏鱼（逐片鳞片、圆钝的头部） | 池边石头上的小螃蟹 |
| --- | --- |
| ![锦鲤花色](docs/screenshots/koi-varieties.jpg) | ![小螃蟹](docs/screenshots/crabs.jpg) |

| 安卓桌面：轻点空白处投喂 | 安卓桌面：雨天 | 设为动态壁纸 | 应用内天气面板 |
| --- | --- | --- | --- |
| ![安卓投喂](docs/screenshots/android-home-feeding.jpg) | ![安卓雨天](docs/screenshots/android-home-rain.jpg) | ![壁纸预览](docs/screenshots/android-wallpaper-preview.jpg) | ![天气面板](docs/screenshots/android-weather-panel.jpg) |

## 下载

当前开发名称为 Aqualume，下表为本地构建及后续发布的文件名；[历史版本](https://github.com/moli-xia/fishwallpaper/releases/latest) 的安装包仍沿用原文件名。

| 平台 | 文件 | 说明 |
| --- | --- | --- |
| macOS 13+ | `LivingFish-<版本>-macOS.dmg` | 拖进「应用程序」，打开后在更多菜单或设置中启用动态桌面；也支持静态桌面壁纸。当前构建架构见构建输出，尚未公证。 |
| Windows 10 / 11 | `Aqualume-<版本>-Windows.zip` | 解压整个文件夹，运行 `Aqualume.exe`；通知区域锦鲤图标控制。若提示“已保护你的电脑”，点“更多信息 → 仍要运行” |
| Android 7.0+ | `Aqualume-<版本>-Android.apk` | 安装后第一次打开即进入动态壁纸预览，点「设置壁纸」 |
| 浏览器 / Wallpaper Engine | `Aqualume-<版本>-Web.zip` | 解压后打开 `index.html`，或在 Wallpaper Engine 中导入该文件夹 |

iPhone：iOS 不允许第三方应用提供动态壁纸，因此没有 iPhone 版本；可以在 Safari 中打开网页版全屏观赏。

> 本项目根据一段[抖音视频](https://www.douyin.com/video/7688973095907232741)独立实现，非原作者官方作品；画面、代码与声音均为独立制作（见文末「素材与服务」）。

## 本地运行与开发

纯 HTML、CSS、WebGL2 和原生 JavaScript，无运行时依赖，不需要安装 npm 包；不支持 WebGL2 的环境自动退回 Canvas 2D。直接双击 `index.html` 可体验池塘；推荐通过本地服务运行，以获得稳定的本地存档和城市天气查询体验：

```sh
npm run dev
# 或
node scripts/serve.mjs
```

打开 <http://localhost:5173>。默认仅监听本机，`PORT=8080 npm run dev` 可更改端口。

## 已实现

- 水面：GPU 波动方程模拟涟漪（点击、投喂、雨点、鱼吻水面、乌龟换气、蜻蜓点水都会激起水波并互相干涉），折射水底与游鱼，动态焦散光网，细碎的太阳波光，天空反光。
- 云影：成团的云影随风飘过池面并缓慢变形。云影遮住之处水色转暗、偏冷偏灰，焦散、波光、鱼身高光随之消失，鱼影变淡变柔；云影移走，阳光、焦散与清晰的鱼影随即回来。多云时约半池云影、明暗交替；晴天偶有小片云影；雨天满天阴云。荷叶、石头、蝴蝶的影子同样受云影明暗影响。
- 鱼影：锦鲤、青鲢、鳍与乌龟在池底投下清晰的影子，水吸收红光使影子呈青绿色；贴底的鱼影子深而锐利、靠得近，浮在水面的鱼影子偏远、更柔和。
- 浮于水面的荷叶、荷花、花苞、铜钱草和出水的石头：按底图逐个标注并自动贴合边缘，从底图中切出单独绘制，不参与折射、焦散和波光，向水底投下阴影。荷叶随水漂动，铜钱草、花苞和荷花在茎上摇曳，风雨时摆得更明显，涟漪经过时会被推动；雨天被雨点打中时溅起水花并颤动，荷叶湿润后颜色更深，叶面挂满会反光的水珠，大荷叶中央积起一汪随叶倾斜晃动、不时泛起小圈涟漪的雨水，石头湿润发暗、雨水沿石面流下并映出天光；下雪时荷叶和石头上渐渐积起斑驳的雪，雪停后慢慢化去；涟漪遇到它们会被挡回，锦鲤可以从荷叶下游过。
- 锦鲤：程序化绘制的俯视贴图，含红白、大正三色、黄金、白写、丹顶、墨鲤、纯红七种花色。体形按真鱼俯视轮廓：圆钝的吻部明显窄于身体，最宽处在胸鳍与背鳍前端（约身长五分之二处），再收向粗壮的尾柄。每片鳞都有被前一片压住的暗色鳞袋、靠近游离缘的亮带和一道细细的鳞缘线，位置略有错落、色调各不相同，纯红、黄金、墨鲤这类纯色鱼也能看出一片片鳞；纯红背脊深红、两侧转为朱红，墨鲤是黑色鳞袋上罩着浅色鳞网。鳞片随身体弧度排布，花纹后缘沿鳞片呈扇贝状（kiwa）、前缘柔和（sashi），红斑中心深边缘浅；黄金锦鲤为温润的山吹黄金，墨鲤近乎哑光。身体按圆柱体实时受光，向阳一侧更亮，高光随转身移动。
- 游动：身体沿"头部带动的脊柱"弯曲，加速—滑行的节奏、平滑转向、结伴同游、互相避让、上浮下沉（越深越模糊、影子越近）、胸鳍随速度收放并在转弯时内侧张开；追食时减速对准，食物落在身下会先游开再绕回。
- 鱼群数量：画面只渲染鱼群页面中管理的鱼；不再自动附加常驻青鲢。全部数量设为 0 并保存后可保留空水景。
- 24 尾初始锦鲤，点击投喂，一次 9 粒；鱼食漂浮、有上限和过期时间，入水溅起涟漪。「投喂」关闭时轻点水面会惊走附近的鱼。
- 创建锦鲤、调整大小与花色、随机花纹、手绘花纹、命名与改名、放生（二次确认，至少保留一尾）；最多 60 尾。
- 累计食量排行榜；名字、手绘花纹、进食数据、每日投喂次数、设置自动保存在浏览器。
- 小螃蟹：红褐色的溪蟹和橄榄色的相手蟹，住在露出水面的石头和池边苔岸上。横着走、歇脚时举着螯、偶尔挥一挥；轻点附近时会飞快跑向水边钻进水里，过一会儿从别处冒出来。下雪时躲着不出来，可在设置中关闭。
- 小乌龟：四肢交替划水、歇息时探头张望、定时浮上水面换气；晴天蝴蝶（粉蝶、黄蝶、凤蝶）会停在荷花和荷叶上歇脚；红蜻蜓或碧伟蜓在晴天和多云时疾飞、悬停、停在荷花苞上、点水；夜晚换成萤火虫；荷花瓣在水面漂浮。
- 晴、多云、雨、雪，雨量与雪量可调（跟随城市天气时按实际降水、降雪量调整），切换时平滑过渡。雨丝分远近层次，雨点落水溅起小水花，池面飘过低低的雨雾；大雨时偶有闪电照亮池塘，雷声随后滚来（开启声音时；系统“减弱动态效果”时不闪电）。雪花分远近层次，随风飘移，落水后融化并泛起细纹。
- 月下观鱼：池中倒映今夜真实月相的月亮，随水波碎开摇曳；月光照亮整池波纹，碎光粼粼，偶见星影。
- 查询并明确选择城市后使用 Open-Meteo 实时天气，每 15 分钟更新。失败时保留原天气并提示，不伪造温度。
- 声音（全部由 Web Audio 实时合成，无音频文件，默认静音），总音量与各项音量分别可调：
  - 水声：溪流潺潺、山泉叮咚、叠水瀑声、池水轻漾、竹筒惊鹿，或关闭。
  - 天气环境音（不含水声、风声）：晴天鸟鸣与斑鸠；多云稀疏鸟鸣与布谷；雨天为雨声与雨滴落入池塘的叮咚声，随雨量变密，大雨时闪电过后传来雷声；雪天偶闻寒鸦；夜里虫鸣与蛙声。
  - 禅意音乐：古琴（拨弦模型、五声音阶、带滑音与泛音）、颂钵、风铃或关闭。
  - 互动水声：投喂、吞食、轻点水面。
- 30 / 60 帧模式、后台停止动画、移动端布局、键盘和沉浸模式。

## 操作

| 操作 | 效果 |
| --- | --- |
| 点击水面 | 投喂，或泛起涟漪并惊走附近的鱼（切换「投喂」按钮） |
| 我的锦鲤 | 选择花色、手绘花纹、命名后放入池塘；在列表中改名 |
| 食量榜 | 查看真实累计吃到的鱼食数量 |
| 天气 | 手动切换天气、月色，或查询并选择城市 |
| H | 隐藏 / 显示界面 |
| Esc | 关闭面板 / 退出沉浸 |
| 空格 | 水面获得焦点时，在中央投喂 |

手绘时开启「手绘花纹」，选择画笔颜色，直接在预览鱼身上涂画；「清除」仅清除手绘笔触。存档按浏览器与来源隔离，`file://`、`localhost`、不同端口和 Wallpaper Engine 的存档互不共享。

## Wallpaper Engine

```sh
npm run build
```

构建结果位于 `dist/`，包含静态文件和 `project.json`。在 Windows 的 Wallpaper Engine 壁纸编辑器中选择「创建壁纸」，打开 `dist/index.html` 并保持其余文件的相对路径；如需直接打开项目，使用包含 `project.json` 的构建目录。

已经接入 `wallpaperPropertyListener`，支持宿主暂停与天气、雨量、雪量、速度、界面显隐、声音开关、水声开关与种类、天气环境音、禅意音乐和总音量属性。自定义属性定义在 `project.json`；若导入向导新建了项目配置，可在编辑器「更改项目设置」中重新添加 `weather`、`rainamount`、`snowamount`、`speed`、`showui`、`sound`、`water`、`watertype`、`weathersound`、`music`、`volume` 属性。

Wallpaper Engine 版本未在 Windows 宿主内运行验证。macOS 请使用下方的原生桌面壁纸应用，它不会改动系统壁纸设置，退出后桌面即恢复原样。

## 检查与构建

```sh
npm test
npm run build
```

测试覆盖：追食和单次记账、食物落在身下也能吃到、长时间边界稳定性、游动姿态与体长、受惊逃离、避开荷叶、鱼食上限与过期、天气映射、异常存档清洗、手绘花纹持久化、纯红花色存档与像素颜色、青鲢混游与体形、各天气画面参数一致与云量、雨打荷叶的水花与颤动回稳、大雨闪电与雷声事件。

`npm run build` 只替换 `dist/` 中的网页文件，不会删除其中的 macOS 应用、磁盘映像和 APK。

主要文件：

| 文件 | 内容 |
| --- | --- |
| `core.js` | 游动仿真（转向、加速滑行、避让、追食、脊柱）与存档逻辑，可在 Node 中测试 |
| `art.js` | 锦鲤、鳍、乌龟、蝴蝶、花瓣等贴图的程序化绘制 |
| `gl.js` | WebGL2 渲染：涟漪模拟、焦散、阴影、折射合成、精灵批量绘制；Canvas 2D 退回方案 |
| `scene.js` | 乌龟、蝴蝶、蜻蜓、萤火虫、花瓣、雨雪与天气光照，锦鲤的鳍和阴影；底图中浮于水面之物的标注与遮罩 |
| `audio.js` | 环境声、禅意音乐与互动水声的合成与调度 |
| `app.js` | 界面、面板、天气服务、主循环 |
| `assets/pond.jpg` | 池塘底图；`assets/pond-data.js` 是同一张图的内嵌版本，由 `scripts/embed.mjs` 生成，让直接双击打开时 WebGL 也能读取 |

更换底图后运行 `npm run build`（或 `node scripts/embed.mjs`）重新生成内嵌版本。

发布到 GitHub（创建公开仓库、推送代码，并把 `dist/` 中的各平台安装包发布为 Release）：

```sh
gh auth login              # 首次使用时登录
./scripts/publish-github.sh
```

## 素材与服务

池塘底图使用内置 imagegen 生成（`assets/pond.png` 为原图，`pond.jpg` 为压缩后的运行版本）；锦鲤、小乌龟、蝴蝶、蜻蜓、水波、焦散与雨雪均由代码绘制，所有声音由代码合成。更换底图时需同步修改 `scene.js` 中 `FLOATERS` 的荷叶与荷花标注。没有提取原视频的图片、代码或音频。生成提示词见 [assets/ARTWORK.md](assets/ARTWORK.md)。本项目为独立复刻，非原作者官方版本，画面素材与部分布局存在差异。

天气服务：[Open-Meteo](https://open-meteo.com/)，[地理编码文档](https://open-meteo.com/en/docs/geocoding-api)。公共免费接口主要面向非商业使用，商业发布前请按其现行条款配置服务。

壁纸宿主接入参考：[Wallpaper Engine 官方文档](https://docs.wallpaperengine.io/en/web/api/propertylistener.html)。

## macOS 动态壁纸应用

```sh
./scripts/build-macos.sh
```

生成 `dist/LivingFish.app` 与 `dist/LivingFish-1.3.0-macOS.dmg`，支持 macOS 13 及以上。构建会尝试 Apple 芯片和 Intel 两种架构；工具链无法链接 Intel Swift 运行库时，仅生成 Apple 芯片版本。应用使用本地 ad-hoc 签名，尚未进行 Developer ID 公证。

打开后进入水族馆窗口，右上角原生三点菜单提供「鱼群」「设置」和桌面功能。鱼群与设置直接复用 iOS 的 SwiftUI 页面和 JavaScript 数据桥：三列品种网格、选中后编辑数量/50%–500% 大小/颜色，改色同时更新网格与右侧预览，保存鱼群后生效；设置自动保存。默认六条鱼、琉璃蓝晶缸、水族气泡，菜单和设置支持简体中文、繁体中文、英文，其余系统语言使用英文。

- **启用动态桌面**：在每块屏幕的系统壁纸上、桌面图标下绘制水景和游鱼，支持多个桌面空间。使用公开窗口层级 API，不修改系统壁纸设置，不拦截桌面图标点击。关闭窗口后仍从菜单栏管理；退出应用后动态桌面消失，露出原来的系统壁纸。
- **将当前画面设为桌面壁纸**：先等待设置写入，再截取包含当前鱼群的水景画面，保存到 Application Support 并通过 NSWorkspace 设置各屏幕的静态壁纸。退出应用后该静态画面仍保留；此操作会关闭动态桌面，避免遮住新壁纸。
- **桌面投喂**：只读监听左键事件，并用窗口层级和坐标过滤其他应用、访达普通窗口、Dock、右键、修饰键、长按和拖选。桌面窗口仍穿透鼠标，正常打开图标和拖放不被拦截。单击沿用 App 的投喂开关（关闭时逗鱼）、双击鱼跃开关与点击位置；桌面图标所在的 Finder 桌面层也属于桌面点击区域。暂停或休眠时不接受投喂。
- **鱼群动态屏保**：设置中点击「安装鱼群动态屏保…」，使用 macOS 标准安装器安装后，在系统设置的屏幕保护程序列表中选择 LivingFish。屏保是独立的 `LivingFish.saver`，复用 Watch 的原生 SpriteKit 鱼体变形、游动与水面效果，不依赖 App 或 WebKit运行。默认前六个品种；在 App 中「导出屏保鱼群配置…」，然后在屏保选项中导入 JSON，即可使用同一鱼群、大小、颜色、速度和背景（最多 90 条，空鱼群也支持）。后续修改需要重新导入，不宣称自动同步。
- **屏保设置指引**：App 设置的安装按钮下方显示操作步骤：系统设置 → 墙纸 → 屏幕保护程序 → 自定义 → 其他 → 全部显示 → LivingFish → 完成；已有独立屏幕保护程序页面的系统可直接进入该页面选择。
- **锁屏边界**：系统在锁屏空闲时显示选中的屏保，具体时机由锁屏/屏保/显示器休眠设置决定。屏保不是密码输入页的实时壁纸，也不在锁屏时投喂；鼠标或键盘输入会进入解锁流程。应用不会修改系统锁屏认证方式或私有墙纸配置。
- **暂停壁纸动画**：只暂停桌面，交互窗口继续观鱼和编辑。显示器休眠或切换到其他用户时暂停全部画面，唤醒后恢复。多个屏幕与窗口只由一处播放声音，避免回声。
- **登录时启动**：使用系统登录项服务，必要时打开系统设置完成授权。

macOS 主应用的 bundle identifier 为 `com.anyukang.fishpet`，与 iOS 一致，可用于同一 App Store Connect 记录的 macOS 平台。首次启动时，会在新应用尚无对应数据时，从旧 `com.bichi.koipond` 偏好中读取有效的完整水族馆备份及桌面启用/暂停设置；不覆盖新应用已有数据，也不修改旧存档。该迁移针对当前非沙盒本地构建，未来商店沙盒版本需另行验证迁移权限。独立屏保继续使用原有标识，保留系统屏保选择与导入配置。所有窗口共享 WebKit 数据存储，保存时同步背景、鱼群及声音设置，同时维护原生备份。关闭交互窗口会保留未保存的鱼群草稿，重新打开可继续编辑。`scripts/build-macos.sh` 仍生成本地 ad-hoc 签名 DMG，不是 Mac App Store 上传归档。

集成自检：`BICHI_SELFTEST=<绝对输出目录> dist/LivingFish.app/Contents/MacOS/BichiPond`。自检使用独立临时 WebKit 存储和测试偏好，检查原生数据桥、默认鱼群、改色/大小/数量、桌面同步、动画暂停、桌面投喂及关闭投喂、静态截图导出与关闭桌面，输出截图和 `results.json`；不会更改系统壁纸或真实用户存档。

### macOS Xcode 工程与调试

使用 Xcode 打开 `native/macos/LivingFish.xcodeproj`，选择 **LivingFish → My Mac**，按 **⌘R** 运行，支持在 Swift 文件中设置断点。Run 使用 Debug 配置（关闭优化、本地签名、允许调试），Archive 使用 Release 配置。工程默认运行与商店版一致的沙盒功能；完整屏保安装功能仍由非沙盒 DMG 构建提供。

网页、SwiftUI 界面与数据桥直接引用仓库源文件；Xcode 构建阶段自动复制最新背景素材并生成 macOS 图标，不依赖 `dist/`、之前的 DMG 或商店归档。修改工程配置后运行 `./scripts/prepare-macos.sh`，会刷新共享翻译/离线素材并根据 `native/macos/project.yml` 重新生成工程；普通 Swift/网页改动可直接在 Xcode 中重新运行。

### Mac App Store 构建

运行 `./scripts/build-macos-store.sh`，通过独立工程 `native/macos/LivingFish.xcodeproj` 生成 `dist/LivingFish-MacAppStore.xcarchive`，再使用 Xcode 当前登录团队自动签名，导出 `dist/mac-app-store/LivingFish.pkg`，供 Transporter 上传。需要有效的 Apple Developer 账号及分发权限；支持 Xcode 云端签名。`--archive-only` 只生成供后续分发签名的归档，该归档的本地签名不能直接用于商店上传。

商店版使用 `com.anyukang.fishpet`，版本和构建号配置在 `native/macos/project.yml`。启用 App Sandbox、出站网络及用户选择文件读写权限；导出后检查这些权限仍然存在，且不包含调试权限。商店版保留原生水族馆、动态桌面和设置，不嵌入独立 `.saver` 安装模块及其安装入口；DMG 版继续提供屏保。商店沙盒不自动读取旧非沙盒应用偏好，使用自己的容器存档。归档与本地 DMG 构建分开，不影响原有独立分发流程。

Xcode 资源复制后、签名前会清理构建产物中的 `com.apple.quarantine` 属性，归档脚本也会再次检查；不会更改系统 Gatekeeper 设置。商店导出后，`scripts/verify-macos-store-package.py` 会解包真实 PKG、检查恢复的扩展属性及应用签名/沙盒权限，存在隔离属性时构建失败，避免 ITMS-91109。可对现有包运行 `python3 scripts/verify-macos-store-package.py <包路径>` 单独验证。

## Windows 桌面动态壁纸

```sh
./scripts/build-windows.sh
```

生成 `dist/Aqualume-Windows-<版本>.zip`（约 2MB，当前 1.2.1）。需要 .NET SDK 8 或更高版本（可在 macOS / Linux 上构建；本机装在 `~/.dotnet`，或用 `DOTNET` 指定路径）。程序基于 .NET Framework 4.8 与 WebView2（Edge 内核），二者都是 Windows 10 / 11 自带，用户无需另外安装任何东西；若 Windows 10 缺少 WebView2，程序会提示并打开下载页。

使用：解压整个文件夹，双击 `Aqualume.exe`。池塘铺满每块屏幕的桌面背景，位于桌面图标之下（兼容 Windows 11 24H2 起改变的桌面层结构），不影响正常使用桌面。

- 在桌面空白处轻点：锦鲤游过来抢食（程序只“旁听”鼠标，不拦截任何点击）。壁纸上不显示按钮。
- 通知区域的锦鲤图标（右键）：打开交互窗口（投喂、起名、天气、声音、设置）、切换天气与月下观鱼、暂停壁纸动画、重载、开机时启动、退出；双击图标打开交互窗口。交互窗口里的改动即时同步到桌面壁纸。
- 某块屏幕被最大化或全屏的窗口挡住、或锁屏时，这块屏幕的池塘停止绘制。
- 资源管理器重启或显示器变化后自动重建壁纸；退出后桌面恢复为原来的系统壁纸。
- 数据和出错日志保存在 `%LOCALAPPDATA%\BichiPond`。

验证范围：可执行文件、清单（按显示器 DPI 感知）、图标、WebView2 加载器（x86 / x64 / ARM64）均已检查，编译时警告视为错误且零警告；这台 Mac 上没有 Windows 环境，尚未在 Windows 上实际运行。首次运行时 Windows 可能提示“已保护你的电脑”（未签名程序），点“更多信息 → 仍要运行”。

## 安卓动态壁纸（APK / Google Play AAB）

```sh
./scripts/build-android.sh
# Google Play 上传包：
./scripts/build-android.sh --aab
# 同时生成 APK 和 AAB：
./scripts/build-android.sh --all
```

默认生成 `android/build/LivingFish.apk`，并复制到 `dist/LivingFish.apk`；`--aab` 生成已签名的 `android/build/LivingFish.aab` 和 `dist/LivingFish.aab`，供上传 Google Play。Android 包名为 `com.anyukang.fishpet`，版本 `1.3.2`（versionCode `132`），版本和最低/目标 API 配置在 `android/AndroidManifest.xml`。最低支持 Android 7.0（API 24），目标为 Android 16（API 36）。构建需要 JDK 17+、Android SDK Platform 36 和 Android Build Tools；优先读取 `ANDROID_SDK_ROOT` / `ANDROID_HOME`，默认使用 `~/Library/Android/sdk`。显式使用 `ANDROID_BUILD` 时，旧工具目录也必须提供 `plat/android-36/android.jar`。

AAB 构建会按固定版本下载官方 Maven AAPT2 和 Google bundletool 到 `build/android-tools/`，校验下载摘要，使用 protobuf 格式打包资源并用 `jarsigner` 签名，最后运行 bundletool 结构验证。脚本每次刷新离线网页资源并沿用 `android/build/bichi.keystore`，清理编译中间文件时保留密钥和上一次成功产物。AAB 不能直接安装到手机；本地安装使用 APK，或使用 bundletool 从 AAB 生成 APK。Android 13+ 使用原生返回回调，兼容 Android 16 在目标 API 36 时不再调用 `onBackPressed()` 的行为。

这是**手机桌面的动态壁纸**：池塘就在主屏幕（及系统允许时的锁屏）背景里游动，应用图标和小部件浮在水面上。

- 安装后第一次点开图标，会直接进入系统的动态壁纸预览，点「设置壁纸」即可；以后也可以在应用设置里点「设为壁纸」，或在系统「壁纸」设置里选择动态壁纸「Aqualume」。
- 轻点桌面空白处投喂，锦鲤聚过来抢食；左右滑动翻页不会投喂。
- 壁纸上不显示任何按钮；点应用图标（或壁纸预览里的「设置」）打开完整的池塘，可投喂、给锦鲤起名、切换天气与声音。改动会立即同步到桌面壁纸。
- 桌面被应用挡住或熄屏时完全停止绘制，不耗电；显示时以 60 帧、按屏幕原生分辨率绘制（最高 3 倍像素密度）。设备跟不上时分两级自动降低精度（不低于 1 倍），页面每分钟在日志里记一行帧率与分辨率（`adb logcat | grep "\[pond\]"`）。
- 竖屏时池塘底图转四分之一，整方池塘（包括两侧的荷花丛与石头）铺满屏幕。

实现：系统只给动态壁纸一块绘图表面（Surface），WebView 不能直接画进去。池塘网页运行在私有虚拟显示器上的 Presentation 窗口里，由 GPU（含 WebGL）渲染；Android 10 起，虚拟显示器先渲染到 ImageReader，再由壁纸引擎用 `lockHardwareCanvas` 把每一帧画到壁纸上——这是所有手机都支持的常规壁纸绘制方式（1.2.0 让虚拟显示器直接写入壁纸表面，在部分厂商系统上会黑屏）。若 10 秒内没有任何画面，或系统不允许显示该窗口，壁纸改为显示池塘静态画面而不是黑屏，原因写在应用「设置 › 手机动态壁纸」的状态里。

验证：已在 Android 14 / 15 / 16 模拟器（Pixel 6，WebView 113 / 133，主机 GPU）上安装并设为桌面与锁屏壁纸，确认池塘在主屏幕上以 60 帧、1082×2402 原生分辨率实时渲染，轻点空白处投喂、滑动不投喂，应用里切换下雨后桌面随之下雨，被应用遮挡时 CPU 占用降为零。

安装：把 APK 传到手机（隔空投送不可用于安卓，可用网盘/USB/局域网），点开安装并允许「安装未知来源应用」。

Android 应用使用原生三点菜单、居中鱼群与设置弹窗，交互与 iOS 对齐：鱼群三列网格，选中后编辑数量、50%–500% 相对大小和颜色，网格与右侧预览实时更新，保存后应用；返回或点弹窗外关闭，未保存时提示。设置自动保存且无额外分组底色，默认鱼缸「琉璃蓝晶缸」、开启双击鱼跃与声音、水声为「水族气泡」、前 6 个品种各 1 条。已有存档继续保留，Android 动态壁纸设置入口位于原生设置页，不在首次启动时自动跳转。构建时从 SwiftUI 源码提取同一份 JavaScript 数据桥，统一存档、颜色预览和鱼群校验。 小米/HyperOS 会查询本应用的动态壁纸服务授权；未开启时显示引导，跳转系统其他权限页面，由用户开启后返回继续预览。厂商接口不可用时显示手动权限入口，不把未知状态当成已授权。系统预览失败会显示原因并记录日志，不再静默退出。

## iOS 与 Apple Watch

新增工程位于 `native/apple/BichiPond.xcodeproj`，需要 Xcode 和 XcodeGen（`brew install xcodegen`）。首次打开工程前运行：

```sh
./scripts/prepare-apple.sh
open native/apple/BichiPond.xcodeproj
```

- **BichiPond**：iOS 16+，支持 iPhone 和 iPad。通过 WKWebView 离线加载原有完整池塘，保留投喂、养鱼、手绘花纹、天气、声音与本地存档；进入后台暂停，回到前台恢复。网页存档另有原生备份。
- **BichiPondWatch**：watchOS 10+，使用 SpriteKit 绘制 8 尾锦鲤，复用 App 真实鱼体纹理，采用 16 段连续网格、头部带动的脊线和鳍尾联动。首页仅轻点水面交互：跟随手机投喂开关，开启时投喂，关闭时逗鱼。投喂模式、月色、速度和水景背景由手机同步并在手表缓存；投喂次数保存在手表上，后台和屏幕暗下时暂停场景。

手表是轻量原生版本，提供与手机同步的交互和场景设置；鱼群和投喂记录独立保存，暂不包含网页端的天气查询、声音合成或鱼只编辑。iOS 版本作为应用运行；不提供系统桌面动态壁纸，手表版本也不是系统表盘。

命令行编译（无需签名的模拟器版本）：

```sh
./scripts/build-apple.sh ios
./scripts/build-apple.sh watch
```

产物分别位于 `build/apple/Build/Products/Debug-iphonesimulator/BichiPond.app` 与 `build/apple/Build/Products/Debug-watchsimulator/BichiPondWatch.app`。安装到已启动的对应模拟器：

```sh
xcrun simctl list devices booted
xcrun simctl install <iPhone模拟器UUID> build/apple/Build/Products/Debug-iphonesimulator/BichiPond.app
xcrun simctl launch <iPhone模拟器UUID> com.anyukang.fishpet
xcrun simctl install <Watch模拟器UUID> build/apple/Build/Products/Debug-watchsimulator/BichiPondWatch.app
xcrun simctl launch <Watch模拟器UUID> com.anyukang.fishpet.watchkitapp
```

网页源文件修改后重新运行 `prepare-apple.sh`，再从 Xcode 编译；生成的 `Web/` 和图标目录不纳入版本控制。真机安装需在两个 target 的 Signing & Capabilities 中选择自己的开发团队，并使用配对的 iPhone / Apple Watch。当前验证范围为模拟器，尚未验证真机耗电和长时间运行。

Debug 构建可在 `simctl launch` 前加 `SIMCTL_CHILD_BICHI_SELFTEST=1`，在应用 Documents 下输出 `apple-smoke.json`。iOS 检查渲染器、投喂、面板、天气、暂停和存档；手表检查投喂、追食、边界和计数保存。

Apple 包名统一配置在 `native/apple/project.yml` 的 `POND_BUNDLE_ID`（当前 `com.anyukang.fishpet`）。手表包名和 `WKCompanionAppBundleIdentifier` 从它派生；修改后运行 `./scripts/prepare-apple.sh` 重新生成工程。开发团队配置也保存在该文件的 `DEVELOPMENT_TEAM` 中。

### iOS / Android 多语言

iOS、Apple Watch、小组件和 Android 原生界面跟随系统首选语言：简体中文、繁体中文（含台湾、香港、澳门）和英文；其他语言统一使用英文。菜单、鱼群编辑、设置、确认弹窗、辅助功能说明，以及品种、水景、水声和音乐名称均已翻译。显示语言不修改鱼群标识、自定义名字或存档。

翻译维护于 `localization/messages.json`，运行 `node scripts/generate-localizations.mjs` 同步生成 Swift、Java、WebView 文案和 App Intents 字符串表。构建准备阶段会自动执行；`bash scripts/test-localizations.sh` 检查三端语言选择、英文回退、占位符和目录完整性。iOS、Apple Watch、小组件和 Android 显示名均为 **LivingFish**，包名 `com.anyukang.fishpet`，Android 版本 `1.3.2`（versionCode 132），安装包为 `dist/LivingFish.apk`。

### iPhone / iPad 桌面小组件

`BichiPondWidget` 扩展提供小、中两种尺寸，均铺满当前水景，只显示背景和游鱼，不再显示标题、鱼数、天气、投喂或逗鱼按钮。轻点整个组件仍可打开完整池塘。小尺寸最多展示前 6 条，中尺寸最多展示前 9 条；品种、花色和大小跟随应用存档，使用与手表相同的鱼体贴图、鳍尾和花纹，并保留适合组件的安全尺寸上限。

游动参考 [Bryce Bostwick 的 WidgetAnimation](https://github.com/brycebostwick/WidgetAnimation)，由系统的 `Text(date, style: .timer)` 和字体字形播放 60 秒循环，每秒 8 帧。16 路错开的计时文字按示例的两组完整画面依次覆盖显示，底帧始终可见，避免动画遮罩把全部鱼隐藏。字体使用 required ligatures 编码帧，普通数字连字被系统关闭时仍可绘制；字体预先打包在扩展中，采用与示例一致的 16 路字体帧，覆盖 41 个品种、7 种锦鲤花色及两种组件比例；使用手表的 16 段鱼身波动、胸鳍收放与平滑转向预制动作；各品种采用不同的平滑曲线路线，整体游速放缓、游动范围向四周扩大，穿行、左右转向、减速过弯与加速滑行，循环首尾的位置及朝向连续，改色采用与手表相同的 65% 叠色强度。组件不运行自建计时器、后台仿真或频繁时间线刷新。减弱动态效果、降低亮度时显示静态姿态；播放仍受系统可见性和资源调度影响。

手机与扩展通过 `group.$(POND_BUNDLE_ID)` 的 App Group 共享存储，当前为 `group.com.anyukang.fishpet`。两个 target 使用相同团队和 App Groups 权限；手机保存鱼群、水景后请求刷新组件。旧版桌面投喂的独立计数、收据与进程间文件锁继续保留，已有存档和投喂记录兼容。

```sh
./scripts/test-apple-widget.sh  # 存储、字体资源、960 组帧选择、贴图绘制及循环验证
./scripts/build-apple.sh ios   # 编译并嵌入小组件
```

`BICHI_WIDGET_PREVIEW=1` 可在 Debug 应用中查看两种实际共用视图，不使用应用计时器驱动动画。字体资源已入库，普通构建无需 Python 依赖；修改轨迹后先用同一 Python 运行 `scripts/test-widget-motion.py`，验证边界、左右转向、缓急及循环衔接；修改造型或轨迹后用安装了 `fonttools` 和 `Pillow` 的 Python 运行 `scripts/make-widget-fonts.py`，同时更新字体、清单与组件 target 的 `UIAppFonts`。示例的 MIT 声明随字体打包在 `WidgetAnimation/WidgetAnimation-LICENSE.txt`。

Debug 日志会输出组件读取的鱼数、品种和字体加载结果。`BICHI_WIDGET_STATIC=1` 可检查静态绘制；`BICHI_WIDGET_FONT_PROBE=1` 可对比实际 WidgetKit 中的字体布局，必须与预览开关一起使用。正常预览启动会关闭这两个诊断开关。计时文字使用示例的弹性布局，不能添加 `fixedSize`，否则应用内预览正常而实际桌面可能裁掉整条鱼。

### iOS 横屏与极简主页面

iOS 首页的更多按钮、弹出菜单、鱼群和设置页面使用 SwiftUI 原生控件。鱼群和设置以居中原生弹窗显示，四周保留池塘。鱼群按三列网格展示，选中品种后显示数量、大小和颜色编辑，点击保存后生效；未保存退出时会提示。首次安装仅放入前 6 个品种各 1 条，已有存档不受影响。修改颜色会同时更新网格和右侧预览，恢复原色也即时生效。大小以各品种原始体型为 100%，可调 50%–500%，恢复默认回到 100%。设置页支持投喂、双击鱼跃、声音、水景分类与背景、速度、画质和声音细项，自动保存。池塘继续使用现有 WKWebView 渲染，原生操作通过串行数据桥调用同一套鱼群和存档逻辑，沿用旧存档、小组件与手表同步。

原生界面代码位于 `native/apple/iOS/PondNativeUI.swift`，桥接位于 `PondNativeBridge.swift`。Debug 下可用 `BICHI_NATIVE_PANEL=fish` 或 `settings` 自动打开对应原生页；`BICHI_NATIVE_SELFTEST=1` 会验证真实 WebView 中的目录、鱼群编辑、设置保存与交互恢复，在 Documents 输出 `native-ui-smoke.json`。隔离检查时同时使用 `BICHI_STARTUP_CASE=fresh`，避免修改正式存档。

手机和 iPad 应用仅支持左右横屏。主页面默认隐藏标题、时间天气卡片、诗句、统计和底部工具栏，只在安全区域内的右上角显示三点按钮。菜单仅有「鱼群」「设置」；投喂与声音总开关位于设置页顶部，投喂开关随存档保存。食量榜、天气和全屏入口暂不显示。投喂开启后轻点池面即可喂鱼。点击池面空白处关闭菜单时不会顺带投喂；Esc 也可关闭菜单。

原有存档、鱼只编辑、声音细项和画面设置继续使用。这个布局仅在 iOS 原生外壳启用，其他宿主使用已有界面。运行 `./scripts/prepare-apple.sh` 后重新编译即可同步网页资源。`BICHI_SELFTEST=1` 的 Debug 自检会验证横屏、旧界面隐藏、两项菜单、设置内的投喂与声音开关、开关保存及关闭菜单不误投喂，结束时展开菜单供截图核对。

### 10 套可切换的水景背景

在「更多 → 设置 → 水景背景」点击缩略图选择，选择会随存档保存，重启后恢复；锦鲤、手绘花纹和投喂记录保持不变。

| 风格 | 场景 |
| --- | --- |
| 碧荷清池 | 原版荷塘与荷叶 |
| 珊瑚浅海 | 碧蓝水色与彩色珊瑚 |
| 玻璃海湾 | 通透海水与白沙细纹 |
| 海藻森林 | 翡翠水色与海藻林 |
| 山涧卵石 | 清溪、卵石与苔岸 |
| 雨林沉木 | 琥珀水色、沉木与水草 |
| 青山草缸 | 岩石、水草与白沙小径 |
| 禅意岩池 | 玄石、浅砂与极简留白 |
| 深蓝海沟 | 深蓝岩床与水下幽光 |
| 星砂秘境 | 幽光水草与幻想水境 |

新增 9 张背景使用内置 image_gen 生成，最终 JPG 与缩略图保存在 `assets/backgrounds/`；完整生成提示词见 `assets/backgrounds/PROMPTS.json`。原版继续使用 `assets/pond.jpg`。全部为俯视水底素材，图中不包含固定鱼只，游鱼和水波由应用实时绘制。

原图的荷叶坐标和碰撞只用于原版荷塘。新水下场景停用这些旧遮罩、岸上动物、花瓣及雨雪，保留用户的原始开关设置，切回荷塘后恢复。切换直接更新已有渲染器的底图和遮罩纹理，避免重建鱼群与堆积 GPU 对象；载入失败保留当前画面，连续快速选择以最后一次为准。Canvas 2D 回退也同步切换底图。

iOS 桌面小组件会读取同一背景选择，并使用压缩后的原生图片。Apple、macOS、Android、Windows 与静态网页的打包脚本均包含新素材；`scripts/embed.mjs` 同时生成 `assets/themes-data.js`，直接打开 HTML 也可离线切换。当前已验证网页逻辑、iOS 模拟器和真机架构编译，未重新运行其余平台的原生应用。

Debug 环境 `BICHI_BACKDROP_SELFTEST=1` 会逐套加载并检查同一渲染器、同一鱼群、投喂记录、持久化、荷叶遮罩，以及失败回退和快速切换；报告写入 Documents/background-smoke.json，结束时选中珊瑚浅海并打开设置页。

### 多品种鱼群、数量与大小

「更多 → 我的鱼群」保留原有锦鲤，再提供 10 种观赏鱼：金鱼、孔雀鱼、斗鱼、红绿灯鱼、斑马鱼、神仙鱼、七彩神仙鱼、玛丽鱼、月光鱼、小丑鱼。每个品种有独立的俯视轮廓、尾鳍、配色或条纹，游速与摆尾节奏也有所区别。常见品种参考 [Petco 观赏鱼分类](https://www.petco.com/category/fish/aquatic-life/freshwater-fish)和 [Florida Aquarium 小丑鱼资料](https://www.flaquarium.org/explore/habitats/heart-of-the-sea/clownfish/)，并非销量排名。

鱼群页改为列表，每行只显示品种预览、数量、大小和颜色。新池塘默认前 6 个品种各 1 条，共 6 条；已有存档的数量不覆盖。「恢复默认」设置为前 6 个品种各 1 条、其余 0 条、标准大小及原色，再点「保存」应用。数量设为 0 可移出该品种，自选鱼总量现为 0–90 条；不再附加独立的青鲢住客。

每个品种可统一调整 45%–150% 的大小，颜色选择器可调整鱼身主色，旁边的还原按钮恢复原色。颜色保留花纹、鳞片与明暗，随存档和桌面小组件保存。未触碰的大小、颜色不改动，保留下来的鱼继续保留原有名字、手绘花纹和吃食记录。「我的小伙伴」「单独添加与命名」及手绘工具暂时不显示，相关数据和高级工具代码保留。
品种、数量、大小和颜色随原有存档保存，旧存档自动按锦鲤读取；未知品种安全回退锦鲤。iOS 桌面小组件同步读取品种与尺寸，使用手表鱼体贴图生成的动画帧。Apple Watch 的鱼群同步与设置见下文手表部分。

`npm test` 覆盖数量上限、输入校验、原有鱼保留、品种尺寸存档、多品种追食与游动稳定性、轮廓及纹理。Debug 的 `BICHI_FISH_SELFTEST=1` 会通过真实页面控件验证列表展示、隐藏高级工具、默认每种 3 条、数量限制、尺寸和颜色调整、恢复原色与跨页面保存同步，输出 Documents/fish-smoke.json；随后使用 `BICHI_FISH_REOPEN=1` 验证重启读取，输出 Documents/fish-reopen.json。自检会修改模拟器测试鱼群，仅在显式启用的 Debug 环境运行。


### 精简设置与横向背景选择

设置页的 10 套水景背景改为单行横向滚动，点击缩略图切换；打开设置会让当前选中的背景出现在横向可视范围内。小乌龟、小螃蟹、青鲢鱼、蝴蝶与蜻蜓、名字显示、天气环境音的设置入口以及底部操作提示暂不展示，原有偏好仍保存在存档。投喂、声音总开关、速度、画质、总音量、水声、音乐和互动水声继续保留。


鱼群和设置面板禁止页面缩放：面板打开时锁定 viewport 比例，阻止双指、双击、缩放滚轮及缩放快捷键；关闭后恢复原 viewport。iOS 原生 WebView 显式尊重 viewport 比例限制，并将数字输入和下拉框字号设为 16px，避免输入时自动放大。单指纵向滚动、背景横向滚动和大小滑杆继续使用。

WebKit 的比例限制配置参考：[官方说明](https://webkit.org/blog/7367/new-interaction-behaviors-in-ios-10/)。验证以实际缩放上下限均为 1 为准，手势识别器的启用状态不代表页面能够缩放。


### 深海蓝界面

三点按钮、两项菜单、鱼群和设置面板统一改为深海蓝玻璃界面：无衬线标题、冰蓝色控件、自绘双色 SVG 图标、开关和横向背景卡片。鱼群仍为数量、大小、颜色列表，设置中已隐藏的选项不恢复显示。页面缩放限制继续保留。


新安装默认只显示鱼：小乌龟、小螃蟹、蝴蝶与蜻蜓均默认关闭，夜间萤火虫也随飞行生物开关关闭。此调整只修改初始默认值，不迁移或覆盖开发阶段的旧存档。


### Aqualume 名称与图标

iOS、Apple Watch、小组件、Android 和 macOS 的显示名称为 **LivingFish**；Windows 和网页名称为 **Aqualume**，对应多品种鱼群、可切换的水族景观和水下光影。新图标采用深海蓝底、冰蓝与珍珠白双鱼环游造型；生成原图、提示词及工具记录位于 `assets/branding/`。`scripts/prepare-icons.swift` 用同一原图导出 iOS/watchOS 的 1024px 无透明通道图标、macOS 带留白图标、Android 的各密度及自适应图标、Windows ICO 和 Web favicon。构建脚本会自动同步。

显示名称更新覆盖 iOS、Apple Watch、小组件、macOS、Windows、Android 及网页标题。包标识、App Group、URL scheme 和工程 target 保持既有技术标识，避免影响伴侣 App 安装关系。未发布到商店或 GitHub。


### 扩展水声与禅意音乐

水声现在提供 10 种：溪流潺潺、山泉叮咚、叠水瀑声、池水轻漾、竹筒惊鹿、海浪轻涌、水族气泡、庭院喷泉、岩洞滴水、深水回响。音乐提供 8 种：古琴、颂钵、风铃、空灵钢琴、拇指琴、手碟、竹笛、氛围长音。

水声保留柔和的低中频水流主体，并按音色分别调节起伏、水滴与回声；多级低通压低高频沙声，响度平衡避免少量尖峰把整条音轨压得过轻。岩洞滴水保留安静间隙。

两个下拉菜单不再提供「关闭」。顶部声音开关统一控制声音，水声和音乐也可分别把音量调至 0。切换音乐会淡出旧音符，再开始新音色，避免旧音符长时间叠加。所有音色由 Web Audio 本地程序化合成，属于乐器氛围音色而非录制的曲目，无需下载音频。

### 鱼种与水景第二批扩展

鱼群现有 21 种（原有 11 种加新增 10 种）。本次新增红剑鱼、虎皮鱼、三角灯鱼、熊猫鼠鱼、珍珠马甲鱼、荷兰凤凰鱼、彩虹鱼、蓝吊鱼、黄吊鱼、皇家草莓鱼。每种有独立的俯视体形、鳍尾、花纹与游动参数，支持数量、45%–150% 大小及颜色调整。新池塘或点击「恢复默认」时每种 3 条，共 63 条；鱼群上限扩至 90 条，存档与 WebGL 贴图槽位同步扩容，不再自动添加常驻青鲢。

新增 10 套背景：荷兰花园、莫斯树庭、龙石峡谷、红树浅湾、蓝洞秘潭、潮汐岩湾、火山黑沙、失落古城、樱影浅池、秋色溪湾，共 20 套。每套有独立底图和缩略图，接入设置页横向选择、离线素材和 Apple 桌面小组件。新增素材使用内置 image_gen 制作，保存于 `assets/backgrounds/`；完整提示词及来源记录见 `assets/backgrounds/PROMPTS.json`。

选型参考常见水族品种与造景风格，未宣称销量排名：[Aqueon 鱼种资料](https://www.aqueon.com/resources/care-guides)、[LiveAquaria 海水鱼目录](https://www.liveaquaria.com/collections/best-selling-marine-fish)、[UKAPS 水草造景指南](https://www.ukaps.org/documents/A%20Guide%20To%20Aquascaping.pdf)。这是自由搭配的虚拟水景。

### Apple Watch 跟随手机设置

Watch 首页显示水景和游鱼，右下角提供鱼群设置按钮，保留轻点水面的交互。设置页支持 41 个品种的数量、50%–500% 相对大小及颜色，包含常用色板、色相、饱和度、明度和恢复原色；预览随修改更新，保存后应用。手表鱼群最多 24 条，初次仍沿用原有 8 条锦鲤，已有鱼群及投喂计数保留。手表鱼群在本地独立保存，不由手机设置覆盖；背景、速度、日夜和投喂开关继续同步。打开鱼群设置时暂停池塘渲染，关闭后恢复。手机设置中投喂开启时，手表轻点会散落鱼食并记录一次投喂；关闭时，轻点只产生涟漪并让附近鱼儿转向游开，不增加鱼食和投喂次数。

投喂模式、游动速度、日夜状态及全部 60 套水景背景由手机单向同步到手表。使用 [WatchConnectivity](https://developer.apple.com/documentation/WatchConnectivity/WCSession) 的最新应用上下文传递状态，在可达时附加即时消息；手表启动、回到前台或恢复连接时请求最新状态，离线继续使用本地缓存。版本顺序检查避免延迟上下文覆盖较新的设置，手机周期性保存相同设置不会重复发送。

`bash scripts/test-apple-watch.sh` 检查设置解析、离线恢复、同步乱序、投喂、非投喂逗鱼和游动边界。原有 Watch 鱼群和本地投喂计数继续保留。

### 启动背景与默认场景

新用户默认选中鱼缸系列的「琉璃蓝晶缸」（`crystal`），默认开启双击鱼跃与声音，水声使用「水族气泡」，网页、Watch 和小组件采用相同默认值。已有有效背景选择保持不变。页面在载入样式和游戏脚本前读取背景配置，直接设置首屏底图；CSS 不再固定引用荷塘图片，避免先显示「碧荷清池」再跳到已选背景。加载失败时回退到琉璃蓝晶缸。Android 动态壁纸的静态回退图也使用最近保存的背景。

`tests/startup.test.cjs` 覆盖首次启动、60 套已保存背景、损坏或受限存储和加载失败回退。iOS Debug 可用 `BICHI_STARTUP_CASE=fresh` 或背景 ID 检查无存档、存档启动，使用临时 WebView 存储且不写入正式备份。

### Watch 真实鱼体与游动

`scripts/export-watch-fish.swift` 直接执行 `core.js` / `art.js`，把 App 的鳞片、花纹、眼睛、鳍尾透明纹理导出到 `assets/watch-fish/`，通过源文件哈希检查是否需要刷新。`prepare-apple.sh` 自动导出并把原图目录打入 Watch 包。

手表使用 SpriteKit 的连续网格变形表现鱼身弯曲；原生运动模型实现平滑转向、同伴避让、边缘预判、摆尾加速与滑行、鱼嘴追食，以及受惊后的转身游开。前后台和暗屏暂停场景，正常目标 30 帧，减少动态效果时目标 20 帧。水面增加随时间变化的焦散光影、波纹折射与鱼体轻微折射位移；触摸、投喂、落水、吞食及游动尾迹使用独立的瞬时特效。模拟器检查不代表真机功耗测试。


### Watch 水波与投喂反馈

手表复用 App 的圆形高光鱼食、水光和小水纹贴图，每次投喂 9 颗，表现抛散、落水涟漪、浮动阴影和缓慢漂动；吞食时在鱼嘴产生小水纹、气泡和碎屑。关闭投喂时，轻点水面只产生多层扩散水纹和水花并逗鱼，不增加鱼食或投喂次数。靠近水面的鱼儿留下轻微尾迹。

`WatchWaterShader` 使用最多 8 个波源计算水底折射，按 60 套背景各自的参数控制流动焦散；`WatchSurfaceEffects` 限制最多 24 组水纹、72 个粒子，过期后清理。减少动态效果时停用持续折射，减少水纹层数并关闭飞溅和尾迹。背景、游动和已有的手机投喂开关同步方式保留。`BICHI_EFFECTS_SELFTEST=1` 可在 Debug 模拟器中验证投喂、漂动、逗鱼和资源上限。

### 新增 5 套鱼缸造景

现有 20 套背景基础上新增珍珠白沙缸、沉船探秘缸、琉璃蓝晶缸、陶罐古韵缸和贝壳海景缸，共 25 套。设置页横向滚动选择；离线素材、Watch 同步白名单和小组件背景均同步扩展。新增图像由内置 image_gen 生成，提示词见 `assets/backgrounds/AQUARIUM-PROMPTS.json`。

### 完整鱼缸正面背景

再增加全景水草缸、海洋珊瑚缸、沉木生态缸、霓虹观赏缸、极简岩景缸，共 30 套。新增五套使用完整玻璃鱼缸的正面视角，展示水线、缸壁、水体及底部造景，区别于已有的俯视水底；设置页备注标明“正面全景”。素材和提示词见 `assets/backgrounds/FULL-TANK-PROMPTS.json`。


## 水景系列分组（2026-11-27）

设置中的水景背景分为「池塘」「海底」「鱼缸」三个系列，每个系列 20 种，共 60 种。切换系列仅浏览背景，点击缩略图才应用；重新打开设置自动展开当前背景所属系列，保留原有背景 ID 与存档。系列按钮支持方向键及 Home / End 切换。

新增 30 幅独立背景由内置 image_gen 生成，最终 JPEG 和缩略图位于 `assets/backgrounds/`、`assets/backgrounds/thumbs/`，完整提示词见 `assets/backgrounds/SERIES-PROMPTS.json`。池塘、海底使用俯视构图，新增鱼缸使用完整正面构图。分类与原版荷塘的荷叶标注独立，只有原版荷塘启用与底图对应的浮叶遮挡和池岸生物。离线素材、Apple 小组件及 Watch 背景白名单同步扩展。


鱼缸系列原有 10 张俯视背景现已补齐玻璃缸体，统一采用完整正面视角，展示两侧缸壁、上沿水线及底部造景。全部 20 张鱼缸背景使用完整显示方式，手机、小组件、手表同步更新；背景 ID 与已有存档兼容。修改提示词见 `assets/backgrounds/TANK-REVISIONS-PROMPTS.json`。


## 清空鱼群与实际数量一致（2026-11-27）

取消网页/App 自动附加且不在鱼群页面列出的 4 条常驻青鲢；旧存档的 `silverCarp` 开关不再自动添加鱼。鱼群数量可全部设为 0 并保存，空数组是有效存档，重启和多窗口同步时均保留空水景，不自动恢复默认鱼群；单独放生也可移除最后一尾。新安装默认前 6 个品种各 1 尾，可用“恢复默认”重新填入。


## 双击鱼跃（2026-11-27）

设置新增“双击鱼跃”开关（默认关闭），开启后双击水面让附近的一条鱼沿弧线跃出水面、摆尾翻身并落水，带出水花与扩散波纹。双击不投喂；单击等待 320 毫秒识别后执行原有投喂/逗鱼动作，关闭开关时点击立即生效。动作复用鱼体贴图和花色，不增加鱼或改变进食记录；每条鱼落水后冷却 1.5 秒，最多同时 3 条鱼跃起。减少动态效果时降低高度、缩短动作并减少水花。开关随存档恢复，Android 应用和动态壁纸共用手势处理。


### 鱼跃动作优化

鱼跃改为蓄力、弹道腾空、头部入水和下潜恢复四段动作；跃高随鱼体尺寸变化，三维脊柱保持各段体长，头尾沿水线依次出入水。胸鳍在起跳时收拢，空中尾摆减弱，入水减速与腾空速度连续衔接。落水水花从头部接触水面时触发，尾部没入后补充小波纹；恢复游动沿用动作结束时的脊柱，减少姿态跳变。

鱼跃航向固定为触发时的游动朝向，双击位置只用于选择附近的鱼；腾空与入水不朝点击位置转弯。靠近边缘时沿原方向缩短距离，前方没有安全空间时保留水面反馈，不横移或强行拉回缸内。


## 新增 20 种观赏鱼（共 41 种）

宝莲灯、红鼻剪刀、黑裙鱼、火焰灯、白云金丝、樱桃灯、一眉道人、丽丽鱼、蜜蜂丽丽、地图鱼、银龙鱼、胡子异型、三间鼠、玻璃猫、皇帝神仙、铜带蝶、泗水玫瑰、青蛙鱼、蓝绿雀鲷、雷达鱼。

新增鱼种逐种定义体形、尾形、鳍大小和游动参数，并绘制鳞片高光、鳍条、透明鳍膜、特征色带与斑点；玻璃猫使用半透明皮肤和内部银骨，银龙和胡子异型带触须，铜带蝶采用细长吻部。沿用原鱼种 ID、名称、数量和投喂记录；已有存档中新增品种初始为 0。新建鱼群及“恢复默认”统一为全部 41 种各 1 尾，合计 41 尾，低于 90 尾上限。支持数量、大小、颜色、投喂、顺航向鱼跃、保存恢复和小组件品种识别。

鱼种选择参考水族商家的常见观赏鱼目录与资料，例如 [Aquarium Co-Op 群游鱼推荐](https://www.aquariumcoop.com/blogs/aquarium/schooling-fish-for-beginners)、[LiveAquaria 皇帝神仙特征](https://www.liveaquaria.com/products/emperor-angelfish)。这是虚拟观赏鱼目录。


### Android 国内会员版与 Google Play 免费版

- `scripts/build-android.sh --apk domestic`：生成 `dist/domestic/LivingFish.apk`。设置动态壁纸前提示 ¥8 永久会员，先微信登录再由用户确认支付。使用独立 LivingFish AppID；服务端确认该账号的已付款订单后开通，微信客户端的成功回调本身不解锁。支持登录后恢复会员、退出登录、支付未确认后重查。系统选择器中的非预览动态壁纸也检查会员，未开通时显示静态提示。登录凭据不参与系统云备份或设备迁移。
- `scripts/build-android.sh --all play`：生成 `dist/play/LivingFish.apk` 和 `dist/play/LivingFish.aab`。所有壁纸功能免费，不显示会员入口，不包含微信 SDK 与微信回调 Activity。AAB 构建仅允许 play 渠道。默认 `--apk` 为 domestic，`--aab`/`--all` 为 play。

国内设置页顶部提供微信登录/账号卡片：未开通时显示「特惠 · 仅需 ¥8」及「无限制使用所有功能及后续更新」说明，已开通时显示金色永久会员标识。卡片跟随服务端确认后的会员状态和登录/退出事件更新；顶部单独登录不会自动购买。Google Play 免费版不包含这些入口。

未登录卡片左侧使用微信图标，仅保留右侧「微信登录」按钮，去掉重复的登录标题。已登录的卡片左侧使用微信头像（HTTPS 异步加载、内存缓存，失败时显示昵称首字），不再显示「账号」按钮；点击头像/昵称区域仍可打开账户操作。会员昵称下方仅显示「无限制使用所有功能及后续更新」，去掉「会员权益已解锁」及重复说明。旧版未保存头像地址的登录状态，需要重新微信登录一次。

国内未开通会员时，只能选目录前 6 个鱼种，鱼群总数最多 6 条；池塘、海底、鱼缸各开放本分类前 3 个水景。其余内容显示会员标识，点击或尝试增加第 7 条鱼时提示开通 ¥8 永久会员。免费首次背景为鱼缸分类第 1 项「雨林沉木」。旧存档超出免费额度时按额度显示，原鱼群和背景保存在本地，开通/恢复会员后还原；退出会员账号会重新应用额度。原生选择、保存和场景数据均校验限制。仅 domestic 打包访问策略，Play 保持全部免费，Apple 平台不使用此策略。

国内包使用微信 OpenSDK 6.8.0，构建时从现有 Gradle 缓存或 Maven Central 获取并校验 SHA-256。AppSecret 和商户支付密钥不进入客户端；APK 只携带公开 AppID 和固定 HTTPS API 地址。

服务端改动位于 `/Users/Zhuanz/Documents/GitHub/bingliguanjia/server/livingfishPayments.js`，接口前缀 `/api/livingfish/wxpay`，商品 `com.anyukang.fishpet.lifetime.wechat`，服务端金额固定 800 分。LivingFish 使用单独会话签名命名空间和 `livingfish_orders` 数据表，不读取病历管家的商品、订单或会员。上线前必须部署服务端代码并执行数据库迁移，配置 LivingFish 的 AppID/AppSecret，确认该 AppID 已绑定同一微信支付商户，并完成微信真机支付/取消/恢复购买验收；本地编译与模拟接口测试不代表真实支付已联调通过。
