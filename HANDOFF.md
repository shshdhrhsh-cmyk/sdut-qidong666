# 稷下漫步 V2.1 开发交接

当前开发分支为 `campus/v2.1-murasame-art`，从 `5958e7026d849cc321efa5c03112da6b60254739` 分出。继续本次成果请使用当前分支。参阅[风途展厅的编辑、取景与测试](docs/passage/README.md)和[通用动作样模](rigged/study/README.md)。展厅独立生成，不使用旧室内切场流程，展品不接入载具控制器。角色选择沿用原版。

### 美术增量

- 展厅和展品的 Blender 4.3.2 源文件与 GLB 校验方式见[编辑说明](docs/passage/README.md)。脚本重建会覆盖手工修改，改动前先将美术工程另存一份。
- [前庭和展厅对照](docs/passage/compare/README.md)记录两个画质档及实测开销。花坛几何在 campus.gd 的 forecourt，补植在 terrace.gd，局部接触阴影和窗面颜色在 finish.gdshader。若移动花坛，需同时调整着色器和补植位置。
- 普通角色步行回归可运行 tools/passage_walk.gd 和 tools/passage_keys.gd。没有新增角色、武器、载具控制或校内建筑内部资料。

[流畅模式复测](docs/passage/performance/README.md) 对应代码提交 `d5f46b0`。展厅的 quality 方法会切换合并批次，花坛的 quality 方法会切换花叶网格。测试须检查切回精细模式后的恢复。

## 原版基线

原版见 [campus/v2.1-atri](https://github.com/shshdhrhsh-cmyk/sdut-qidong666/tree/campus/v2.1-atri)。该版本由 V1.7 延续开发，包含 V2.0 校园升级和 V2.1 亚托莉。建议后续改动另开分支，方便比对。

## 游戏入口与环境

- Godot 4.8 stable，Forward+，打开 `Godot/project.godot` 按 F5。主游戏由 `Godot/campus.tscn`、`Godot/campus.gd` 生成。浮糖岛在 `Godot/sandbox/play.tscn`，与校园分开。
- 建筑和布局主要在 `campus.gd`。道路、建筑和植被请同时查看 `surfaces.gd`、`finish.gdshader`、`grove.gd`、`greenbelt.gd`、`meadow.gd` 及 `art/surfaces`。湖面与雨天涉及 `lake.gdshader`、`rainfilm.gdshader` 和 `reflection.gdshaderinc`。
- 本版保留 12,574 棵树、四季、晴雨雪、昼夜、两档画质、设施及旧玩法。重要检查点为图书馆南北立面与临水步道、鸿远楼连廊、稷下湖、21 号公寓和雨天主路。F1 切环境、C 切画质，H 隐藏界面。
- `画面与测试.md` 里的 V1.7、V2.0 数值只作历史对照。优化后建议用 `tools/timing.gd` 在同机同分辨率复测，并补充两档画质下的实机图。

## 新角色

- `campus.gd` 的 `Role` 和 `select_role` 处理切换、状态清理及相机，`deck.gd` 管理三张角色卡、快捷键提示和偏好保存。老存档中没有角色字段时使用亚托莉，导出版在 `Interface.cfg` 的 `view/role` 中保存选择。0 是奶蛙，1 是祖国人，2 是亚托莉。
- `Godot/art/Atri.glb` 是游戏使用的蒙皮角色。Blender 文件在 `rigged/ATRI-Rig.blend`，单独放在 Godot 资源目录之外。它是根据作者提供的蓝白校服静态模型整理出的游戏网格，已移除展示台、摄影棚、部分极细发丝和渲染细分。材质读取顶点色 Paint。原始静态文件没有放入分支。
- Blender 4.5 LTS 中选 AtriRig，进入姿态模式，在动作编辑器切换动作。可开启骨架的在前面显示。共 46 根骨骼，6 个蒙皮网格，91,928 个顶点，每个顶点最多 4 根骨骼。表情在 Eyes 网格的 Blink、Smile 形态键。长发、领巾和裙摆跟随动作关键帧摆动，尚未加入动态布料碰撞，快速切换时衣摆或发丝可能与其他网格短暂相交。
- 15 个动作名称为 Idle、Walk、Run、Jump、Fall、Glide、Wave、Bow、Spin、Seat、Cycle、Hold、Carry、Aim、AimWalk。游戏中 `atri.gd` 根据移动状态和装备选动作，手动推进动画，拍照时可定格。面部阴影由 `atri_skin.gdshader` 调整。骑行动作依据自行车脚踏相位播放，车把、曲柄、托盘和持物位置已按亚托莉身高校准。保持英文字段名，或同步更改控制器和测试。
- 修改模型后，先导出带骨骼、所有 Actions、形态键和活动顶点色的 GLB。临时文件放在工程外。可运行 `python tools/pack_atri.py 原始导出.glb Godot/art/Atri.glb` 将浮点颜色和权重打包为标准 glTF 归一化字节，需要 NumPy。该工具只适用于本模型的独立非交错浮点属性流。已有 GLB 无需重复处理。
- 顶点色材质没有 UV。保持 `Atri.glb.import` 中切线生成关闭，保留眼部形态键以及原动画名称。检查角色时先看近景眨眼，再看挥手的双袖、鞠躬时的领巾、跑动时的裙摆、脚踏和车把、餐盘、室内座位以及拍照返回后的第一人称遮挡。

## 测试

在解压的仓库根目录创建空目录 `captures`。用 Godot 4.8 stable 进行导入，图形测试需要可用的图形驱动和显示设备。将以下命令中的 godot 替换为本机可执行文件名即可。

```text
godot --headless --path Godot --import
godot --path Godot --resolution 1440x900 --fixed-fps 60 -s ../tools/atri_test.gd -- ../captures
godot --path Godot --resolution 1440x900 --fixed-fps 60 -s ../tools/atri_views.gd -- ../captures
godot --path Godot --resolution 1440x900 --fixed-fps 60 -s ../tools/deck_test.gd -- ../captures
godot --path Godot --fixed-fps 60 -s ../tools/walk_test.gd
godot --path Godot --fixed-fps 60 -s ../tools/scene_test.gd
blender -b --factory-startup --disable-autoexec rigged/ATRI-Rig.blend --python-exit-code 1 -P tools/check_blend.py
```

另有 `green_test`、`facility_test`、`tree_attack_test`、`collapse_test`、`hero_test`、`overdrive_test` 和 `boost_test`。脚本放在 tools 目录。图形测试输出目录建议传绝对路径。不要把本地存档、导入缓存、导出程序和测试产生的配置文件一起提交。
