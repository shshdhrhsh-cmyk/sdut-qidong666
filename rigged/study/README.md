# 通用人形动作样模交接

分支 `campus/v2.1-murasame-art` 基于 `campus/v2.1-atri` 的 `5958e7026d849cc321efa5c03112da6b60254739`。样模提交为 `23f3132f4098cd0090e842c9fa5cd9e199d0855b`。

## 重建

在仓库根目录运行以下命令，会覆盖同目录的 WalkStudy.blend 和 WalkStudy.glb。手工修改前请先另存副本。

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/build_walk_study.py
```

使用 Blender 4.3.2 从空场景创建球体分段、单骨骼权重和 17 根骨骼，24 fps。选中 WalkStudy，在动作编辑器切换 Idle 和 Wave。Godot 4.8 stable 独立加载 GLB 后，右手骨骼在两个动作约 0.38 秒处的高度分别约为 0.82 米和 1.64 米。原工程完成无界面导入及主场景启动，未做图形界面测试。

## 来源与待办

项目入口、动作命名和控制约定参考仓库内的 [README](../../README.md)、[HANDOFF](../../HANDOFF.md) 和 [说明](../../说明.txt)。几何和骨骼由脚本生成，未引用第三方模型或外部角色图片。

当前只有通用样模。尚无丛雨外观草稿，需用户上传相关角色素材后再制作。未完成角色网格、服饰、材质、平滑蒙皮、走跑跳、选角及漫步接入。样模位于 Godot 目录之外，未更改游戏运行逻辑。
