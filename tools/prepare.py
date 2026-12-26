"""Restore only missing Godot art files from the bundled archive."""
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT/'稷下漫步-开发工程版.zip'


def restore():
    destination = ROOT/'Godot/art'
    destination.mkdir(parents=True, exist_ok=True)
    with ZipFile(ARCHIVE) as archive:
        for name in archive.namelist():
            if not name.startswith('Godot/art/') or archive.getinfo(name).is_dir():
                continue
            target = destination/Path(name).name
            if not target.exists():
                target.write_bytes(archive.read(name))
                print('Restored',target.name)


if __name__=='__main__':
    restore()
