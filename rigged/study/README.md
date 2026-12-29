# 通用人形动作样模

初版骨架见 `23f3132`。这是独立的 17 骨骼分段人形，使用脚本生成椭球和刚性单骨权重。只用于验证 Blender 至 Godot 的骨架与动作流程，不会显示在 F1 角色选择中。

## 编辑与重建

用 Blender 打开 [WalkStudy.blend](WalkStudy.blend)，选择 WalkStudy，在动作编辑器切换动作。以下命令从仓库根目录执行。重建会覆盖本目录的 .blend 和 .glb，请先另存手工修改。

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/build_walk_study.py
godot --headless --path Godot --fixed-fps 60 -s ../tools/study_test.gd
```

实测 Blender 4.3.2 与 Godot 4.8 stable。Godot 脚本直接读取 [WalkStudy.glb](WalkStudy.glb)，每个动作采样 25 次。Idle 和 Wave 采样右手，Walk、Run、Jump、Fall 采样右脚。Wave 右手最高约 1.66 米，Walk、Run 和 Jump 的右脚高度变化分别约 0.14、0.30 和 0.23 米。

步频为每秒 1 个步行周期或 1.5 个跑步周期。脚踝目标通过两段腿长反求关节角。动作原地播放，Jump 仅表现蓄力、收腿和缓冲，实际起跳高度由使用方控制。片段没有自动驱动主场景，也未做足底锁定或不同身材的动作重定向。

## 范围

项目入口和动作命名参考仓库的 [README](../../README.md)、[HANDOFF](../../HANDOFF.md) 和 [说明](../../说明.txt)。没有使用第三方角色模型、图片或音乐。丛雨的可识别角色外观需用户上传相关素材才能制作。该角色的网格、衣装、材质、平滑蒙皮和选角接入均未完成。
