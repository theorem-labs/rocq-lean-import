#!/usr/bin/env python3
"""Extract one member from a zip archive when the output is absent or older than the archive.

Usage: extract_zip.py <archive.zip> <output-path> <member-name>

Writes through a temporary file in the output directory and atomically replaces <output-path>.
Ensures the output mtime is at least the archive mtime so make sees the extract as current.
Exits non-zero without leaving a partial temporary file if the archive is missing, unreadable,
corrupt, or lacks <member-name>.
"""
import os
import shutil
import sys
import tempfile
import zipfile


def main() -> None:
    if len(sys.argv) != 4:
        sys.exit("usage: extract_zip.py <archive.zip> <output-path> <member-name>")
    zpath, opath, member = sys.argv[1], sys.argv[2], sys.argv[3]
    if not os.path.isfile(zpath):
        sys.exit(f"extract_zip.py: missing archive {zpath}")
    if not os.access(zpath, os.R_OK):
        sys.exit(f"extract_zip.py: unreadable archive {zpath}")
    zst = os.stat(zpath)
    if os.path.isfile(opath) and os.stat(opath).st_mtime_ns >= zst.st_mtime_ns:
        return
    outdir = os.path.dirname(opath) or "."
    tmp = None
    try:
        with zipfile.ZipFile(zpath) as zf:
            info = zf.getinfo(member)
            if info.is_dir():
                raise KeyError(f"{member} is a directory")
            with zf.open(info) as src:
                with tempfile.NamedTemporaryFile(
                    dir=outdir, prefix=f".{os.path.basename(opath)}.", suffix=".tmp", delete=False
                ) as dst:
                    tmp = dst.name
                    shutil.copyfileobj(src, dst)
        umask = os.umask(0o022)
        os.umask(umask)
        os.chmod(tmp, 0o666 & ~umask)
        if os.stat(tmp).st_mtime_ns < zst.st_mtime_ns:
            os.utime(tmp, ns=(zst.st_mtime_ns, zst.st_mtime_ns))
        os.replace(tmp, opath)
        tmp = None
    except BaseException as exc:
        if tmp is not None:
            try:
                os.unlink(tmp)
            except OSError:
                pass
        sys.exit(f"extract_zip.py: failed to extract {member} from {zpath}: {exc}")


if __name__ == "__main__":
    main()
