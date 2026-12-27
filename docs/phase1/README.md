# 第一阶段 · 浮糖岛与漫步优化

从 `campus/v1.4.1-dot` 的 `45068a7ef4d8863abf5d8cb39d94ac43f54ab7be` 分出 `campus/v1.4.1-physics-performance`。项目入口和导出预设保持原样，使用 Godot 4.8 stable 打开 [project.godot](../../Godot/project.godot)。

## 浮糖岛

打开 [play.tscn](../../Godot/sandbox/play.tscn) 按 **F6**。单独运行该场景只会加载脚本生成的圆盘、积木、灯光、粉尘和操作提示。没有校园模型、坐标、存档或游戏角色的依赖。按 **F5** 仍进入校园，校园里没有沙盒入口。

| 操作 | 效果 |
| --- | --- |
| 空格 | 从下往上依次松开悬浮积木 |
| R | 随时恢复完整造型，保留观察角度 |
| Tab | 在两种造型间切换并重置 |
| 左键拖动、滚轮 | 环绕观察、缩放 |
| Esc | 退出独立场景 |

| 造型 | 松开前 | 落下时 |
| --- | --- | --- |
| 螺旋糖塔 | ![糖塔](toy/toy0.png) | ![糖塔落下](toy/drop0.png) |
| 双生星环 | ![星环](toy/toy1.png) | ![星环落下](toy/drop1.png) |

每套造型由 48 块积木拼成。每块预制成两半，表面使用三种不规则接缝和明亮的切面，碰撞使用简化盒体。没有运行时切割，也没有真实材料计算。两种造型复用 96 个刚体和 8 个一次性粉尘发射器，每个发射器最多 14 个粒子。离开平台并掉出画面的积木会冻结隐藏，重置时复用。落定后停止逐帧遍历。

## 普通漫步

- 12,574 棵树沿用原有位置、批次和颜色。精细近景保留每棵 778 个三角形，远景由 110 减为 74。流畅模式近处使用 74 个，远处使用 58 个。部分远景树冠轮廓会有差异。
- C 键进入流畅模式时，方向光改成两级阴影，小型装饰物批次的显示距离从 330 缩到 255。切回精细后恢复原来的四级阴影和启动时的 240 距离，修复原版切回时变成 151 的不一致。
- 材质只在需要时计算路面和湿润噪声，远处草地跳过已淡出的细节。未修改地形、道路、楼体布局、角色或校园交互逻辑。未采集新的校园外观资料，原有近似范围见[原版参考](../references.md)。

## 数据如何读取

Godot 4.8 stable 官方 Linux 版 `6b1d9928d`，Vulkan 1.4.305，Forward+，Mesa llvmpipe 软件渲染，800 × 500。每格按 **原版 → 第一阶段** 排列。绘制调用和图元来自 Godot 的全帧计数器，包含阴影等额外绘制。截图使用固定模拟步长，数据不能换算成 Windows 实机帧率。两档独立比较，精细档先采，流畅档后采。

[原版 CSV](before/views.csv) · [优化后 CSV](after/views.csv) 。固定机位设为 14:30，视野 53°，关雾并隐藏角色与界面，每个机位绘制 4 帧后记录。

| 画质 · 机位 | 绘制调用 | 图元 | 图元降幅 | 原版 | 优化后 |
| --- | ---: | ---: | ---: | --- | --- |
| 精细 · 图书馆 | 2761 → 2761 | 4,877,642 → 4,673,522 | 4.2% | ![原版图书馆](before/fine_library.png) | ![优化后图书馆](after/fine_library.png) |
| 精细 · 稷下湖 | 869 → 869 | 2,453,966 → 2,297,258 | 6.4% | ![原版稷下湖](before/fine_lake.png) | ![优化后稷下湖](after/fine_lake.png) |
| 精细 · 青年路 | 796 → 796 | 3,563,538 → 3,454,170 | 3.1% | ![原版青年路](before/fine_road.png) | ![优化后青年路](after/fine_road.png) |
| 精细 · 林荫步道 | 1679 → 1679 | 4,357,956 → 4,199,016 | 3.6% | ![原版林荫步道](before/fine_trees.png) | ![优化后林荫步道](after/fine_trees.png) |
| 流畅 · 图书馆 | 1993 → 1751 | 3,637,616 → 2,449,292 | 32.7% | ![原版图书馆](before/smooth_library.png) | ![优化后图书馆](after/smooth_library.png) |
| 流畅 · 稷下湖 | 734 → 572 | 2,241,634 → 1,346,344 | 39.9% | ![原版稷下湖](before/smooth_lake.png) | ![优化后稷下湖](after/smooth_lake.png) |
| 流畅 · 青年路 | 671 → 525 | 2,290,884 → 1,391,564 | 39.3% | ![原版青年路](before/smooth_road.png) | ![优化后青年路](after/smooth_road.png) |
| 流畅 · 林荫步道 | 787 → 645 | 2,521,664 → 1,513,382 | 40.0% | ![原版林荫步道](before/smooth_trees.png) | ![优化后林荫步道](after/smooth_trees.png) |

**交接记录**  已完成精细档四处对比。普通入口单独进行按键回归通过。额外的带界面路线采样还未完成，两个图形进程同时争用虚拟显示器的鼠标捕获，出现 NO GRAB。下轮先关闭其他游戏窗口，串行运行两版带输出目录的 walk_test.gd，核对 walk.csv、机位和截图。采样路线按 1、2、5 依次传送，等待 25 个物理帧，按 W 前进 25 个物理帧，再采集两次绘制后的计数。

## 复现

在仓库根目录运行，替换 Godot 可执行文件路径及输出目录。使用不同目录保留前后结果。重跑原版对比时，可单独解出 `45068a7` 的 `Godot/` 并先导入，把两条采样命令的 `--path` 指向该目录，`-s` 指向本分支相应测试脚本的绝对路径。

~~~sh
godot --headless --path Godot --import
godot --path Godot
godot --path Godot --scene res://sandbox/play.tscn
~~~

以下为自动检查。图形命令需要可用的窗口系统，`--disable-render-loop` 允许测试脚本只在采样点绘制。无窗口的沙盒测试还会等待落定。

~~~sh
godot --headless --path Godot --fixed-fps 60 -s ../tools/toy_test.gd
godot --path Godot --audio-driver Dummy --disable-render-loop --fixed-fps 60 --resolution 960x600 -s ../tools/toy_test.gd -- /absolute/existing/toy
godot --path Godot --audio-driver Dummy --disable-render-loop --fixed-fps 60 -s ../tools/walk_test.gd
godot --path Godot --audio-driver Dummy --disable-render-loop --fixed-fps 60 --resolution 800x500 -s ../tools/walk_test.gd -- /absolute/after
godot --path Godot --audio-driver Dummy --fixed-fps 60 --resolution 800x500 -s ../tools/walk_views.gd -- /absolute/after
~~~

- 沙盒验证了下落中重置、落定后重置、反复切换与复用、发射器上限。两种造型分别再模拟 900 个物理帧后，均有 96 个刚体休眠，活动数为 0。
- 普通入口验证了默认主场景、按键传送、步行和 C 键往返。无输出目录的图形按键回归另用过 OpenGL 兼容渲染，正式截图和计数均使用 Forward+。
- 此阶段未导出 Windows 程序，未测物理显卡、实际帧率、输入延迟、显存峰值或长时间游玩稳定性。未运行任何武器或校园破坏测试。

## 下一阶段待办

1. 在 Windows 实机按相同路线和画质复测，记录设备、分辨率、预热后的帧时间中位数与第 95 百分位。检查林带穿行时的远近切换和阴影边界。
2. 用分析器定位仍然较重的批次，先对一处近景地面或建筑入口做小样并复拍。新增外观资料仅用公开风景图，记录来源与近似范围。
3. 在独立沙盒内验证更多连续重置和低配置表现，再考虑加入积木配色与慢放。继续保持场景隔离。
