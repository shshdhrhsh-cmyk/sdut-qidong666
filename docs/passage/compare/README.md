# 风途与图书馆前庭 · 同机位比对

下载并解压工程后，双击本目录的 [index.html](index.html)。无需联网。拖动分隔线比较，或用左右方向键微调。GitHub 上可以直接点下表中的图看原尺寸。

这一页比较美术升级前后。后续针对流畅模式的调整见[最终复测](../performance/README.md)。

## 图书馆前庭

色彩参考山东理工大学新闻网穆冠成、张聪毅的[校园风光图库](https://lgwindow.sdut.edu.cn/info/1022/7639.htm)。参考图中，浅米色外墙与深窗格形成反差，春花接近暖白色，垂柳嫩叶偏黄绿。游戏沿用原建筑轮廓，降低偏蓝的窗面反射，调整浅色饰面，并给窗格上下缘加暗边。花坛补植分层花叶，铺地与石材交界增加接触阴影，木条下增加金属支架。照片没有打包进游戏或用于贴图。

| 相机与画质 | 改进前 | 改进后 |
| --- | --- | --- |
| 外墙 · 精细 | ![旧外墙](court-fine-before.png) | ![新外墙](court-fine-after.png) |
| 外墙 · 流畅 | ![旧外墙](court-smooth-before.png) | ![新外墙](court-smooth-after.png) |
| 花坛 · 精细 | ![旧花坛](garden-fine-before.png) | ![新花坛](garden-fine-after.png) |
| 花坛 · 流畅 | ![旧花坛](garden-smooth-before.png) | ![新花坛](garden-smooth-after.png) |

两档都保留花叶和座板，精细模式在近景多一层叶丛，冬季与雪天隐藏花冠。新花带通过独立的 MultiMesh 绘制，无碰撞，不更改现有树木和可坐长椅。石材上的局部暗边是材质近似，晴天和阴天都存在。

## 展厅与静态展品

| 取景 | 改进前 | 改进后 |
| --- | --- | --- |
| 玻璃门 | ![旧门](door-before.png) | ![新门](door-after.png) |
| 阅读角 | ![旧阅读角](reading-before.png) | ![新阅读角](reading-after.png) |
| 海岸 | ![旧汽车](tourer-before.png) | ![新汽车](tourer-after.png) |
| 云雀 | ![旧观光机](flight-before.png) | ![新观光机](flight-after.png) |

入口和阅读角对比记录在展品细化前。新增木纹沿木条长轴排列，软垫分段，书脊有不同色块，吊灯照亮阅读角。新玻璃门有黄铜铰链和横向标记。装饰画由几何色块组成。

两件展品都增加了胎纹和半透明玻璃。汽车增加仪表、前灯纹路、雨刷、紧固件和座椅滚边。飞机增加座椅、安全带、舱门把手、机身接缝、面板铆钉和翼缘。小件降低圆周分段后，GLB 三角形总数从 154,212 降至 139,840。材质与独立顶点增加，文件体积仍有所上升。近距离观察可能看到半透明面排序或简化的内饰。两者均为静态外观模型。

## 复现条件

从工程根目录运行。先创建输出目录，以下用 /tmp/views 举例。可分别检出 e57e971 和当前版本进行对照，旧版本需要使用本次提交的取景脚本。

```sh
godot --headless --path Godot --import
godot --path Godot --resolution 960x600 -s ../tools/forecourt_views.gd -- /tmp/views
godot --path Godot --resolution 960x600 --rendering-method gl_compatibility -s ../tools/passage_views.gd -- /tmp/views studio
godot --path Godot --resolution 1280x800 --rendering-method gl_compatibility -s ../tools/passage_views.gd -- /tmp/views studio
blender -b --factory-startup --disable-autoexec rigged/gallery/Passage.blend --python-exit-code 1 -P tools/gallery_check.py
```

两次 studio 命令使用相同文件名，保留两种分辨率时请分别指定输出目录。展厅对比用相同的独立布光，门与书架为 960 × 600，车与飞机为 1280 × 800。主场景全景见[使用说明](../README.md)。

前庭对比来自同一 Linux 云主机的 Godot 4.8 stable Forward+，软件 Vulkan 为 Mesa llvmpipe。相机视场角 61°，远裁面 104 米，定向光阴影距离 44 米，游戏时刻 15:18，分辨率 960 × 600。仅取景脚本采用这些参数。两档画质分别取景，记录各机位第二帧的渲染统计。软件渲染的冷启动、编译和时间波动较大，未用截图耗时估算帧率。

| 机位 | 画质 | 绘制调用 前 → 后 | 图元数 前 → 后 |
|---|---|---:|---:|
| 前庭 | 流畅 | 423 → 431 | 2,162,728 → 2,212,036 |
| 花坛 | 流畅 | 395 → 412 | 1,377,990 → 1,428,498 |
| 前庭 | 精细 | 606 → 619 | 4,095,020 → 4,169,132 |
| 花坛 | 精细 | 625 → 650 | 3,318,018 → 3,396,870 |

统计包含整个镜头可见的场景与阴影绘制。四组均有额外开销，主要增加了植被、座板和石材细节。数字会随显卡、遮挡和驱动变化。

## 交付检查

- 展厅改动在 `660413e`，交通展品在 `8fb14c3`，前庭和测试在 `ee95378`。旧展示图基于 `e57e971`。前庭基准图取于前庭改动之前，展厅部分已更新。
- 从 GitHub 下载 `ee95378` 的完整 ZIP，在新目录用 Godot 4.8 stable 首次导入、启动并检查展厅往返，均通过。键盘测试从项目设置指定的主场景开始，依次验证画质切换、步行、季节、雪天与出门。
- Blender 4.3.2 重开 Passage.blend，核对两组共 706 个网格部件。静态 GLB 已检查网格数、材质、透明标志、三角形数量和边界。
- 对比页的 8 组图片加载、键盘两端和居中操作在 1280 与 390 像素宽度下通过。云端 Chromium 不允许直接打开本地文件，测试使用仅在本机运行的静态 HTTP 服务。页面通过相对路径读取本目录图片，不需要外部网络。
- 未测试 Windows 发行版、实体显卡帧率或触屏设备。展品没有驾驶或交互功能，未新增校园建筑内部，也未改造任何攻击逻辑。
