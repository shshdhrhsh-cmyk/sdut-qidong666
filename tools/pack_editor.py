"""Build a clean, editable Godot project from a committed revision only."""

from argparse import ArgumentParser
from io import BytesIO
from pathlib import Path
from subprocess import check_output
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
FILES = (
    "Godot/",
    "docs/phase2/PLAY.md",
    "tools/toy_test.gd",
    "tools/compare_walk.py",
    "tools/walk_profile.gd",
    "tools/walk_segments.gd",
    "tools/shade_bench.gd",
    "tools/walk_test.gd",
    "tools/walk_views.gd",
)


def git(*args):
    return check_output(["git", *args], cwd=ROOT)


def package(output, revision):
    commit = git("rev-parse", "--verify", "--end-of-options", revision + "^{commit}").decode().strip()
    files = git("ls-tree", "-r", "--name-only", "-z", commit, "--", *FILES).decode().strip("\0").split("\0")
    required = {"Godot/project.godot", "Godot/campus.tscn", "Godot/sandbox/play.tscn", *FILES[1:]}
    if not required.issubset(files):
        raise ValueError(f"Missing files in {commit}: {required.difference(files)}")
    data = BytesIO()
    with ZipFile(data, "w", compression=ZIP_DEFLATED) as archive:
        for name in files:
            if "/.godot/" in name or name.lower().endswith((".zip", ".exe", ".pck", ".cfg.bak")):
                raise ValueError(name)
            entry = "README.md" if name == "docs/phase2/PLAY.md" else name
            archive.writestr(ZipInfo(entry), git("show", f"{commit}:{name}"), compress_type=ZIP_DEFLATED)
        archive.writestr(ZipInfo("SOURCE.txt"), f"Godot 4.8 stable\nSource commit {commit}\n")
    with ZipFile(data) as archive:
        if archive.testzip() is not None:
            raise ValueError("Invalid archive")
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("xb") as handle:
        handle.write(data.getbuffer())
    print(output, commit, len(files) + 1, "files")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="New output file")
    parser.add_argument("--revision", default="HEAD")
    args = parser.parse_args()
    package(args.output, args.revision)
