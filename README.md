# 稷下漫步 · V1.7 校园时光版

以山东理工大学西校区为场景的非官方单人漫游游戏。可以在图书馆前散步、骑车逛校园，或从空中欣赏稷下湖的夜景。

![角色选择实机截图](docs/roles.png)

## 运行工程

[下载 V1.7 完整源工程](https://github.com/shshdhrhsh-cmyk/sdut-qidong666/archive/refs/heads/campus/v1.7-campus-time.zip) 后解压，用 Godot 4.8 stable 导入 `Godot/project.godot`，等资源导入完成后按 F5。Windows 导出预设为 Windows Desktop，需安装对应版本导出模板。

这个分支提供源码、模型、音频、预览图和测试脚本。Windows 独立试玩包另行分发。工程未附带个人存档。

## 本版变化

- F1 打开角色选择、环境与时间、画面与操作、按键指南。F6 折叠状态栏。
- 角色支持第一、第三人称，极限冲刺使用屏幕边缘光效，可选三档强度。
- 保留校园任务、补给、商店、载具和场景恢复，移除随机挑战。

## 快速上手

WASD 移动，Shift 加速，V 切换视角，M 打开地图，E 互动，Tab 打开商店。按退格键开启或取消终极技能，F7 恢复校园。

详见[操作与工程说明](说明.txt)。校园为游戏化近似建模。项目基于 `campus/v1.4.1-physics-performance` 后续本地版本整理。