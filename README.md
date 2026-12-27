# 稷下漫步 · 浮糖岛与普通漫步优化

[**下载最终可编辑工程**](https://raw.githubusercontent.com/shshdhrhsh-cmyk/sdut-qidong666/e649822b7f6b15d80a2858046e4ad577d3faafba/downloads/Jixia-Final-Godot48.zip) · [本轮综合报告与复测数据](docs/final/README.md) · [浮糖岛上手指南](docs/phase2/PLAY.md) · [第二阶段实测与截图](docs/phase2/README.md) · [第一阶段对比](docs/phase1/README.md)

也可以打开 [GitHub 文件页](downloads/Jixia-Final-Godot48.zip)下载。解压到空目录，用 **Godot 4.8 stable** 导入 [Godot/project.godot](Godot/project.godot)。核对包内 `SOURCE.txt` 的源码提交为 `36d1efd044797970fc7c5ac5ef12b90f0257068e`。名称带 Phase2 的包、根目录中文 ZIP、静态 GLB 和网页均为历史版本。

本轮集中优化草地树荫的初始化，并调整步道砖缝和草色过渡。云端测得加载用时缩短，静止循环 P95 仍有波动，Windows 实机帧率待测。

| 想玩什么 | 从编辑器启动 | 开始操作 |
| --- | --- | --- |
| 浮糖岛 | 打开 [sandbox/play.tscn](Godot/sandbox/play.tscn)，按 F6 | 按 1–5 换造型，空格松开积木，R 重置，S 慢放，C 切画质 |
| 接糖挑战 | 在浮糖岛点击「接糖挑战」或按 G | 右键点选落点或用方向键移盘，按空格锁定。落定后看哪些糖块亮起 |
| 校园漫步 | 按 F5 进入 [campus.tscn](Godot/campus.tscn) | WASD 移动，1、2、5 到图书馆、南门、稷下湖，C 切画质 |

![彩虹拱廊](docs/phase2/toy/toy2.png)

浮糖岛是单独运行的虚构积木游戏。五套造型共用 96 个刚体，校园不加载这个场景。校园保留原有角色和树位，主要优化了远处行人的动画计算、同类网格复用、植被初始化与表面材质。

## 原 V1.4.1 交接资料

以下保留原版的说明、历史待办和截图。第二阶段的操作以本页上方和上手指南为准。

[操作与工程说明](操作与工程说明.txt) · [上一轮建模资料与近似范围](docs/references.md) · [校园俯视图](docs/v141/plan.png)

![V1.4.1 稷下湖与周边林带](docs/v141/lake.png)

## 给 Dot 的任务

接着这个版本优化校园建筑、材质和环境，保留现有玩法。下面是建议顺序，可根据能找到的实景资料调整。

1. 先运行一次工程，保存图书馆、稷下湖、青年路和林荫步道的同机位截图。先选一处做细节验证，再推广到相似区域。
2. 优先改善近看重复感明显的楼体。可以从入口台阶、窗框进深、屋檐、墙脚和连廊入手。关注人在路面上看到的比例，也从空中检查屋顶轮廓。只在资料支持时调整楼体朝向、道路和水岸。
3. 改善路面、草地、岸边和建筑基座的交界，减少材质平铺感和穿插。保持半写实、自然的校园观感，保留主路行道树、较高的外围林带、树冠大小差异和中间的林隙。
4. 保持流畅模式可用。尽量复用网格和材质，避免为每棵树增加独立物理节点。用同机位、同画质比较修改前后的绘制调用与画面。没有图形设备时，请注明哪些画面未验证。
5. 交付可编辑工程、简短改动清单、测试结果和同机位前后对比。使用 Git 时从本次交接版本另开工作分支，保留交接版本以便回退。

## 先看这些文件

| 目标 | 文件和注意点 |
| --- | --- |
| 校园布局与楼体 | [campus.gd](Godot/campus.gd) 中的 `campus()`、`building()`、`library()`、`landscape()`。改动后检查楼门、重生点、传送、碰撞、楼体破坏与恢复。 |
| 建筑表面与天空 | [finish.gdshader](Godot/finish.gdshader)、[skydome.gdshader](Godot/skydome.gdshader) 和校园脚本中的材质设置。 |
| 湖区与植被 | [lakeside.gd](Godot/lakeside.gd)、[greenbelt.gd](Godot/greenbelt.gd)、[canopy.gd](Godot/canopy.gd)、[grove.gd](Godot/grove.gd)。植被密度数据已包含在工程里，运行无需原始卫星图。 |
| 可破坏物件 | [timber.gd](Godot/timber.gd)、[festival.gd](Godot/festival.gd)、[breach.gd](Godot/breach.gd)、[effects.gd](Godot/effects.gd)。近远两套树模型、阴影和碰撞要同步。 |
| 角色和玩法 | [naiwa.gd](Godot/naiwa.gd)、[guardian.gd](Godot/guardian.gd)、[shop.gd](Godot/shop.gd) 与 Godot/art。已含游戏模型和音频，无需原始 Blender 文件或转换步骤。 |

## 验收与复现

- 按 1、2、5 分别检查逸夫图书馆、南门和稷下湖。走到建筑入口，确认台阶、绿化和路灯没有堵路。按 C 切换画质。
- 当前有 12,574 棵树、18 台售货机、11 处垃圾站和 707 盏路灯。树干与树冠可命中。检查单棵清除、爆炸范围清除、重力枪移动、隔墙遮挡、F7 恢复和相邻树荫。
- 检查奶蛙拳脚分次、超级奶蛙、双角色切换、飞行、镭射、冲刺、武器、车辆、商店与随机事件。保持存档兼容。个人存档没有随包提供。

在工程根目录运行以下命令。将 godot 替换为本机 Godot 4.8 可执行文件。前四条可在无窗口环境运行。

```sh
godot --headless --path Godot --import
godot --headless --path Godot --fixed-fps 60 -s ../tools/smoke.gd
godot --headless --path Godot --fixed-fps 60 -s ../tools/facility_test.gd
godot --headless --path Godot --fixed-fps 60 -s ../tools/green_test.gd
```

有图形设备和窗口时再运行以下检查。先创建空的 shots 文件夹，将最后一条命令中的 /path/to/shots 换成该文件夹的绝对路径。把 v141 换成新前缀，即可保留两份同机位结果。

```sh
godot --path Godot --fixed-fps 60 -s ../tools/green_test.gd
godot --path Godot --fixed-fps 60 -s ../tools/tree_attack_test.gd
godot --path Godot --fixed-fps 60 -s ../tools/hero_test.gd
godot --path Godot --fixed-fps 60 -s ../tools/boost_test.gd
godot --path Godot --resolution 1600x1000 -s ../tools/green_views.gd -- "/path/to/shots" v141 lawn lake road trees perimeter plan
```

## 同机位参考

| 图书馆南草坪 | 青年路 |
| --- | --- |
| ![草坪](docs/v141/lawn.png) | ![道路](docs/v141/road.png) |
| 围墙林带 | 林荫步道 |
| ![外围](docs/v141/perimeter.png) | ![步道](docs/v141/trees.png) |

| 攻击前 | 清除 21 棵后 | F7 恢复后 |
| --- | --- | --- |
| ![初始](docs/v141/before.png) | ![清除](docs/v141/after.png) | ![恢复](docs/v141/restored.png) |

本次交接以根目录下的 Godot 工程为准。上一轮的静态 GLB、网页预览与历史压缩包只反映当时的版本。原始参考图、个人照片、存档、编辑器缓存和 Windows 程序未打入交接包。
