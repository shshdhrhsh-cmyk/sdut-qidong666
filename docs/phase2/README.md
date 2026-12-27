# 第二阶段 · 浮糖岛与漫步优化

[最新工程与报告](../final/README.md) · [第二阶段历史包](https://raw.githubusercontent.com/shshdhrhsh-cmyk/sdut-qidong666/5783c8ebbd3910080b6bcf53dfd672c086284a25/downloads/Jixia-Phase2-Godot48.zip) · [操作指南](PLAY.md) · [第一阶段](../phase1/README.md)

以 `5c373f1` 为对比基线。可编辑包来自 `75b20e9`，压缩包内附完整版本号，后续报告和截图单独保存在本目录。使用 Godot 4.8 stable 官方版 `6b1d9928d`。

## 本次实测

| 测试 | 结果 | 详细数据 |
| --- | --- | --- |
| 主入口步行 | 两档画质、三处地点。图元减少 1.6%–9.0%，绘制调用减少 0%–8.4%。南门流畅档绘制调用保持 827 次 | [路线及截图](WALK.md) |
| 固定观景 | 两档画质、四个机位。图元减少 0.2%–7.3%。暂停更新时场景对象位置与实际游玩有差异 | [八组同机位对比](VIEWS.md) |
| 主场景与动画 | 默认调度下各七次，就绪时间中位数从 3.60 秒降至 3.16 秒，环境动画更新耗时减少 34.4% | [计时方法和原始数据](CPU.md) |

**帧时间仍需实机确认。** 无窗口静止循环 P95 在默认调度下从 4.767 毫秒升至 5.899 毫秒。补做单核对照后为 4.950 和 4.919 毫秒。两组条件不同，不能据此得出实机 FPS 提升的结论。建议在同一台 Windows 设备上用实际分辨率、相同画质和相同路线复测，先预热，再记录主线程与 GPU 的 P50、P95 和最慢帧。

## 浮糖岛

五套造型都由 48 块积木拼成。沿不规则接缝预分为 96 个刚体，视觉模型增加倒角、糖霜颗粒、斜纹和较粗糙的夹心。物理碰撞仍用共享的简化盒体。舞台 48 条刻度合成一个实例批次。最多 8 组粉尘，每组 14 粒，落地时错开发射并随时间膨胀、淡出。流畅模式将新粉尘限制为 4 组，并关掉阴影、多重采样和糖霜细纹。

| 造型 | 松开前 | 松开后 |
| --- | --- | --- |
| 1 · 螺旋糖塔 | ![糖塔](toy/toy0.png) | ![糖塔下落](toy/drop0.png) |
| 2 · 双生星环 | ![星环](toy/toy1.png) | ![星环下落](toy/drop1.png) |
| 3 · 彩虹拱廊 | ![拱廊](toy/toy2.png) | ![拱廊下落](toy/drop2.png) |
| 4 · 四叶风车 | ![风车](toy/toy3.png) | ![风车下落](toy/drop3.png) |
| 5 · 莓果蛋糕 | ![蛋糕](toy/toy4.png) | ![蛋糕下落](toy/drop4.png) |

接糖挑战中可以用右键选落点或用方向键移盘。松开积木后位置锁定，盘子不产生碰撞。积木全部落定后按中心投影计分，盘内的碎块会高亮。不同设备的物理结果可能不同，每次重新进入场景会清空记录。

| 放盘 | 流畅画质 | 结算 |
| --- | --- | --- |
| ![放盘](toy/mat.png) | ![流畅画质](toy/smooth.png) | ![结算](toy/score.png) |

## 普通漫步

- **加载和动画**。行人与猫的 926 个部件共享 34 份网格，仍按各自节点活动。预先计算行走方向、速度比与路径范围，跳过整个行程都在视野距离之外的行人。
- **地形与植被**。对入口留白区域按网格建立索引，减少植被生成时的重复位置检查。草坡轮廓外直接返回原有高度。树木总数仍为 12,574，灌木采用两档网格。
- **渲染**。小型圆形装饰按画质切换共享原型，保留位置与实例顺序。流畅模式减少路面、草地、墙面等材质的噪声计算。切回精细画质会恢复原型。
- **观景参考**。参考山东理工大学新闻网 2018 年的[《理工地标——图书馆》](https://zhuanti.sdut.edu.cn/2018/0809/c4639a202041/page.htm)中正面照片的蓝色反射与浅色外墙对比。仅调整原有蓝玻璃材质的高低处反射配色，沿用该材质的其他蓝色窗面也会变化。颜色和过渡属于视觉近似，未实测、未复制照片贴图、未改变建筑布局。该参考仅用于漫步观景。

### 测试边界

- 先从新 ZIP 解压到空目录，导入后分别运行 F5 默认入口和 F6 对应的独立场景，再做无窗口回归。五种造型各自落定后均有 96 个刚体休眠。覆盖连续 100 轮切换和重置、运行中重置、慢放、画质切换、鼠标移盘、落点锁定、得分高亮、清除高亮以及退出时恢复全局设置。
- 普通入口检查三处传送和 C 键往返、材质、灌木和小型装饰原型恢复。图形设备使用 Linux 虚拟显示器与 llvmpipe 软件渲染，未在 Windows 物理显卡测试帧率、显存或输入延迟。未测试或修改武器与校园破坏机制。
- 包含测试工具和源码，无导入缓存、历史 ZIP、个人存档或 Windows 可执行文件。GitHub 回下载的压缩包与本地两次构建内容一致。SHA-256 为 `1e72503eb4d0f8ba679421871428a614634d4f636c42c6d8d8f009cd9711abc1`。

## 复现

从仓库根目录运行。将 `godot` 替换为本地 Godot 4.8 stable 可执行文件。图形采集请提前建立输出目录，在同一显示器上串行运行，两版使用不同的目录。复测第一阶段时将 `--path` 改为单独解出的 `5c373f1` 版 Godot 目录，`-s` 使用第二阶段测试脚本的绝对路径。CPU、观景和带目录的漫步采集支持两版，其他功能回归用于第二阶段。

~~~sh
godot --headless --path Godot --import
godot --headless --path Godot --fixed-fps 60 -s ../tools/toy_test.gd
godot --headless --path Godot --fixed-fps 60 -s ../tools/walk_test.gd
godot --headless --path Godot --fixed-fps 60 -s ../tools/walk_profile.gd
godot --path Godot --audio-driver Dummy --disable-render-loop --fixed-fps 60 --resolution 1120x700 -s ../tools/toy_test.gd -- /absolute/toy
godot --path Godot --audio-driver Dummy --disable-render-loop --fixed-fps 60 --resolution 800x500 -s ../tools/walk_test.gd -- /absolute/new
godot --path Godot --audio-driver Dummy --fixed-fps 60 --resolution 800x500 -s ../tools/walk_views.gd -- /absolute/new
python tools/compare_walk.py /absolute/base /absolute/new --route
python tools/compare_walk.py /absolute/base /absolute/new
~~~

在含 Git 历史的仓库中，可用 `python tools/pack_editor.py /absolute/new.zip --revision 75b20e9` 重建源包。输出文件必须尚不存在。
