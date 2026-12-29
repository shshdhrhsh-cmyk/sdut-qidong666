# 稷下漫步 · V2.1 亚托莉与光影校园

山东理工大学西校区主题的非官方单人 Godot 游戏。这个分支整合 V2.0 的校园外景升级和 V2.1 的第三个可玩角色，包含游戏资源、可编辑的人物骨骼、预览及测试脚本。

![亚托莉在逸夫图书馆前挥手的游戏实机画面](docs/Wave.png)

## 运行

[下载本分支完整工程](https://github.com/shshdhrhsh-cmyk/sdut-qidong666/archive/refs/heads/campus/v2.1-atri.zip) 后解压，用 Godot 4.8 stable 打开 `Godot/project.godot`，等待首次资源导入结束，按 F5。主场景是 `Godot/campus.tscn`，使用 Forward+。运行时直接加载 GLB，无需安装 Blender。Windows 导出预设名为 Windows Desktop。

空白存档和 V2.0 存档首次进入时默认使用亚托莉。Windows 导出版会记住上次选择的角色。F1 打开角色选择，~ 或 Ctrl + Tab 循环切换奶蛙、祖国人、亚托莉。

| 操作 | 按键 |
| --- | --- |
| 移动、加速、跳跃、骑车 | WASD、Shift、空格、B |
| 亚托莉挥手、鞠躬、转圈、转向镜头 | U、I、X、Z |
| 切换视角、定格拍照、保存照片 | V、P、F12 |
| 设置季节和天气、切换画质 | F1 环境与时间、C |
| 图书馆、南门、鸿远楼、稷下湖附近、21 号公寓 | 1、2、3、5、0 |

![角色选择](docs/roles.png)

## 继续开发

- [给 Dot 的交接说明](HANDOFF.md) 涵盖主场景、角色绑定与回归测试。
- [亚托莉骨骼版 Blender 文件](rigged/ATRI-Rig.blend) 可在 Blender 4.5 LTS 中继续调整。另有 [动作预览](docs/sheet.png)。
- [操作与工程说明](说明.txt)、[校园画面与测试](画面与测试.md)、[素材记录](材质来源.md) 保留了前版环境制作信息。

本分支提供可编辑源工程，未包含本机存档、个人相册或 Windows 运行包。学校照片仅用作建模参考。第三方角色、音乐及其他素材的权利各归相应权利人，素材记录中的 CC0 说明仅适用于列明的扫描材质。
