# 稷下漫步 · 山东理工大学西校区

从 21 号公寓出发，穿过教学区，到逸夫图书馆看弧形立面，或沿稷下湖曲桥走上湖心岛。

![网页实拍，逸夫图书馆与教学区](preview.png)

## 选择入口

| 想做什么 | 下载与打开方式 |
| --- | --- |
| 直接看校园 | 下载 [双击预览校园.html](双击预览校园.html) 的原始文件，用支持 WebGL 2 和 DecompressionStream 的新版 Chrome 或 Edge 打开。网页自带模型，无需网络。 |
| 在校园里走动 | 下载并解压 [稷下漫步-开发工程版.zip](稷下漫步-开发工程版.zip)。用 Godot 4.8 stable 导入 `Godot/project.godot`，首次资源导入完成后按 F5。 |
| 在 Blender 里编辑 | 下载 [SDUT-Campus.glb](SDUT-Campus.glb)，选择「文件 → 导入 → glTF 2.0」，切到「材质预览」查看顶点颜色、地面和水面。 |
| 保存整套预览 | [稷下漫步-模型分享版.zip](稷下漫步-模型分享版.zip) 包含网页、GLB、说明和 10 张游戏截图。开发工程版还包含游戏源码、角色和音效。 |

网页支持拖动旋转、滚轮缩放和右键平移。触屏可单指旋转、双指缩放和平移。底部有 16 个机位，窄屏可左右滑动。推荐先看「全校俯视」「中轴」「曲桥」「湖畔长廊」和「第二体育场」。

在游戏里用 WASD 移动，鼠标转向。按 M 查看地图，按 0 回到 21 号公寓，按 N 开始日常路线。E 交互，Q 离开室内或座位，B 骑车，P 拍照，T 切换时段，G 切换天气。按 C 可切换流畅模式，F1 可查看完整操作。

## 这轮更新

- 重新刻画逸夫图书馆的弧形分段、北侧退台和屋顶，细化南门、鸿远楼和大学生艺术中心。调整 6、7 号实验楼和 23、24 号公寓的楼层、立面与连廊。
- 稷下湖新增 5 处起伏地形、一座有碰撞的湖心岛和折线步桥。修补教学区环路、行人过街处及西侧公寓支路，增加花廊、花坛、座椅和岸边植被。
- 第二体育场新增双塔主席台、分区看台与跳远区。三个田径场采用分段弯道标线。静态模型独立生成湖亭、树冠、地面阴影和水纹。
- [查看同机位新旧对照与测试数据](docs/comparison.md) · [查阅校方资料、建模取舍和素材来源](docs/references.md)

这是基于 `2e976fe` 的非官方近似模型，不能用于测绘、工程设计或实地导航。静态模型约 72.8 万个三角形，分为 51 组，原点位于逸夫图书馆附近，1 单位约 1 米。网页和 GLB 使用同一份静态几何，省略了人物、室内场景、部分标牌及小件。游戏中另有动态光照、天气与交互。

## 从 Git 工作区启动

直接使用开发包时无需执行这些命令。克隆仓库后，先在根目录运行下面的命令。原始美术资源保存在开发包内，准备脚本只补齐本地缺失的文件。

```sh
python tools/prepare.py
godot --headless --path Godot --import
godot --path Godot
```

主场景是 [campus.tscn](Godot/campus.tscn)。[campus.gd](Godot/campus.gd) 生成建筑、道路和游玩空间，[lakeside.gd](Godot/lakeside.gd) 生成山坡、岛与桥，[grove.gd](Godot/grove.gd) 负责树木批量绘制，[finish.gdshader](Godot/finish.gdshader) 处理材质。

## 重建和检查静态版本

使用 Godot 4.8 stable、Python 3.10 或更新版本、NumPy 和 Pillow。若引擎命令名不同，可将环境变量 `GODOT` 设为可执行文件的绝对路径。下列首条构建命令会恢复资源、导入、执行场景测试，然后导出 GLB 及 HTML。

```sh
python -m pip install numpy pillow
python tools/build.py
```

[导出脚本](tools/snapshot.gd) 读取游戏生成的实例与地形，[模型生成器](tools/model.py) 整理索引、法线、顶点色和内嵌纹理。[网页生成器](tools/viewer.py) 从仓库原有 HTML 复用运行库。修改网页布局时编辑 [viewer.template](tools/viewer.template)。构建输出写入 `build/`，不会覆盖根目录发布文件。

有图形环境时可拍摄固定机位，并把截图打入两个 ZIP。将示例中的路径换成同一个可写目录。

```sh
godot --path Godot --resolution 1440x900 -s ../tools/capture.gd -- /absolute/path/to/shots
python tools/package_release.py --captures /absolute/path/to/shots
```

单独运行游戏回归，或使用 Playwright 和本机 Chromium 复查网页。浏览器测试在本机短暂启动回环服务，首次加载后关闭页面网络并逐个切换机位。

```sh
godot --headless --path Godot --fixed-fps 60 -s ../tools/smoke.gd
python -m pip install playwright
python tools/check_viewer.py --chromium /absolute/path/to/chromium
```

网页测试截图保存在 `build/browser/`。打包脚本会核对网页内嵌模型与独立 GLB 的字节一致性并验证 ZIP。发布前请同步根目录的 HTML、GLB、预览图及两个 ZIP。
