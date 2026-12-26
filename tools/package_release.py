"""Bundle a tested build and the project's own original assets into the two ZIPs."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse
import re
import base64
import gzip
import json
import struct

from prepare import ROOT, ARCHIVE

BUILD = ROOT/'build'
VIEW = '双击预览校园.html'
MODEL = 'SDUT-Campus.glb'
SHARE = '稷下漫步-模型分享版.zip'
SHOTS = dict(library='逸夫图书馆',gate='南门',lake='稷下湖',hall='鸿远楼',
             gardens='艺术中心',island='曲桥与湖心岛',laboratory='实验教学综合楼',
             apartments='学生公寓',reading='公寓花园',stadium='第二体育场')


def check_model():
    glb = (BUILD/MODEL).read_bytes()
    match = re.search(rb"const encoded='([A-Za-z0-9+/=]+)'", (BUILD/VIEW).read_bytes())
    if not match or gzip.decompress(base64.b64decode(match[1]))!=glb:
        raise ValueError('The HTML does not contain the standalone model')
    magic,version,total,size = struct.unpack('<4I',glb[:16])
    if (magic,version,total)!=(0x46546c67,2,len(glb)):
        raise ValueError('Invalid GLB')
    doc = json.loads(glb[20:20+size])
    tris = sum(doc['accessors'][p['indices']]['count']//3
               for m in doc['meshes'] for p in m['primitives'])
    return len(doc['nodes']),tris


def package(captures):
    objects,tris = check_model()
    note = f"""稷下漫步 · 山东理工大学西校区 ｜ 校园优化版

解压后用新版 Chrome / Edge 打开「双击预览校园.html」，无需联网。
左键旋转，滚轮缩放，右键平移。底栏选择机位，窄屏可横向滑动。
在 Blender 导入 SDUT-Campus.glb 后切换到材质预览。模型含 {objects} 组物体、
{tris:,} 个三角形，使用顶点颜色和内嵌纹理。1 单位约 1 米，原点在逸夫图书馆附近。
网页和 GLB 共用静态几何，略去角色、室内、小件及部分标牌。预览图取自 Godot。
本校园为非官方近似模型，不能用于测绘或导航。网页沿用 Three.js，MIT 许可在源码内。
"""
    if captures:
        photos = {'预览图/'+title+'.png':(captures/(key+'.png')).read_bytes()
                  for key,title in SHOTS.items()}
    else:
        with ZipFile(ARCHIVE) as previous:
            photos = {n:previous.read(n) for n in previous.namelist() if n.startswith('预览图/')}
    for filename in [SHARE, ARCHIVE.name]:
        target = BUILD/filename
        with ZipFile(target,'w',compression=ZIP_DEFLATED,compresslevel=6) as z:
            for n in [MODEL,VIEW]:
                z.write(BUILD/n,n)
            z.writestr('先读我.txt',note.encode('utf-8-sig'))
            for n,data in photos.items():
                z.writestr(n,data)
            if filename==ARCHIVE.name:
                # Keep art and its original import settings byte-identical.
                with ZipFile(ARCHIVE) as previous:
                    for n in previous.namelist():
                        if n.startswith('Godot/art/'):
                            z.writestr(n,previous.read(n))
                for path in sorted((ROOT/'Godot').iterdir()):
                    if path.is_file() and path.suffix in ['.godot','.gd','.tscn','.gdshader','.uid']:
                        z.write(path,path.relative_to(ROOT))
                z.writestr('工程说明.txt',"""开发工程 ｜ Godot 4.8 stable

导入 Godot/project.godot，等待导入资源完成，按 F5 运行。
方向用 WASD，鼠标转向，M 地图，0 回到 21 号公寓，N 开始导航，E 交互，Q 离开。
B 骑车，P 拍照模式，T 切换时间，F1 查看帮助。
campus.gd 生成校园，lakeside.gd 管理地形和曲桥，grove.gd 管理绿化。
工程改动不会自动覆盖静态快照。导出脚本和参考资料见仓库 tools/ 与 README。
角色、湖亭、自行车、音频沿用原包。本包不额外授予第三方素材的再分发权。
""".encode('utf-8-sig'))
        with ZipFile(target) as z:
            if z.testzip() or any(z.read(n)!=(BUILD/n).read_bytes() for n in [MODEL,VIEW]):
                raise RuntimeError('Failed archive verification: '+filename)
        print(filename,target.stat().st_size)


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--captures',type=Path,help='Folder produced by capture.gd')
    package(parser.parse_args().captures)
