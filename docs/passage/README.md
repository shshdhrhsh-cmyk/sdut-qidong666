# 风途 · 旅行设计展

[查看八组同机位对比和复测报告](compare/README.md) · 解压后打开 `docs/passage/compare/index.html` 可以拖动分隔线。

![步道与展厅入口](passage.png)

[最终画质与开销报告](performance/README.md) 补充了流畅模式下的简化和复测结果。

## 怎么到达

用 Godot 4.8 stable 打开 `Godot/project.godot`，完成导入后按 F5。在普通漫步状态按数字 **1**，保持落点的默认朝向和步速。按住 **W** 约 1.4 秒，接着按住 **D** 向右走，看到黄花、灯柱和铺石路后沿步道走约 11 秒。也可以转动视角对准展厅，再顺着路走进去。使用 **V** 切换第一人称看细节，**P** 定格拍照。沿中央通道原路离开。

入口是固定敞开的双扇玻璃门。室内与草坪在同一个场景内，跨过门槛无需互动或加载。左边是「云雀」双座观光机，右边是「海岸」敞篷旅行车。穿过展台之间的走道，可以看到木格栅顶、藏书架和长凳。门、展牌和家具作为静态陈设，不能开合、驾驶或坐下。展厅为虚构设计，未按真实建筑内部取样。

![从敞开的门看向左右展台](hall.png)

| 云雀 · 双座观光机 | 海岸 · 敞篷旅行车 |
| --- | --- |
| [![云雀](flight.png)](flight.png) | [![海岸](tourer.png)](tourer.png) |

| 敞开式门廊 | 阅读角 |
| --- | --- |
| [![门廊](door.png)](door.png) | [![阅读角](reading.png)](reading.png) |

## 文件与编辑

| 文件 | 用途 |
| --- | --- |
| [pavilion.gd](../../Godot/gallery/pavilion.gd) | 在运行时从局部坐标生成墙、门、地面、灯、书架、展台和独立碰撞体。常用尺寸以米为单位，局部 +Z 朝向入口。 |
| [borders.gd](../../Godot/gallery/borders.gd) | 用固定随机种子的花叶网格和低土丘装饰步道。随四季、雪天换色。 |
| [Passage.blend](../../rigged/gallery/Passage.blend) | 可编辑源模型。两个集合分别有 310 和 396 个网格部件，工作台上左右错开 3 米。 |
| [Skylark.glb](../../Godot/gallery/Skylark.glb) | 观光机，61,864 个三角形，12 个材质。 |
| [Tourer.glb](../../Godot/gallery/Tourer.glb) | 敞篷车，77,976 个三角形，12 个材质。 |
| [build_exhibits.py](../../tools/build_exhibits.py) | 从零生成零件、保存分件工程，再把每件展品移回原点、应用修改器并合并为一个静态网格导出。 |

展品使用原创几何和纯色材质。展厅有程序化木纹、带扶手的软垫长凳、吊灯与书架。地面复用本仓库的花岗岩颜色和法线贴图，来源见[材质记录](../../材质来源.md)。没有添加外部音乐或角色模型。重建命令会覆盖源文件与 GLB，手工修改前请先另存副本。直接从 Blender 编辑时，导出前把车整体沿 X 平移 −3 米，把飞机整体沿 X 平移 +3 米，分别只导出选中的网格。

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/build_exhibits.py
blender -b --factory-startup --disable-autoexec rigged/gallery/Passage.blend --python-exit-code 1 -P tools/gallery_check.py
godot --headless --path Godot --import
```

## 同机验证

以下命令从仓库根目录执行。图形测试需要显示设备。键盘测试用空白偏好启动，运行时请勿移动鼠标。截图命令最后一个目录应已存在且可写。

```sh
godot --headless --path Godot --fixed-fps 60 -s ../tools/passage_walk.gd
godot --path Godot --rendering-method gl_compatibility --disable-render-loop --fixed-fps 60 -s ../tools/passage_keys.gd
godot --path Godot --resolution 960x600 -s ../tools/passage_views.gd -- /tmp/views
```

在同一台 Linux 云主机上使用 Blender 4.3.2 和 Godot 4.8 stable（6b1d9928d）复核。

- 无界面测试用主场景的角色碰撞体进出，检查展台、座椅、门口、室内避雨与室外恢复。种植总数仍为 12,574 棵树。
- X11 键盘测试从项目设置的主场景启动，发送 1、W、D、A，使用默认角色走到中央过道，再走回室外。检查画质切换、四季花叶显示和雪天遮蔽。测试关闭绘制，使用固定逻辑帧率。
- 实机取景用 Forward+、Mesa llvmpipe 软件 Vulkan、流畅模式、960 × 600。为局部预览将相机远端设为 45 米，阴影距离设为 35 米，仅对截图脚本生效。末尾追加 `outside` 只拍外景，追加 `studio` 在单独布光的空场景拍三张室内近景。

没有在 Windows 独立包或硬件显卡上实测帧率。玻璃采用简化材质。遮雨按角色或拍照相机所在区域切换整组粒子，室内向外看也可能看不到雨雪。花带与土丘是景观装饰，不改变地面行走高度。
