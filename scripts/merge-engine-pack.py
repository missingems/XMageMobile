#!/usr/bin/env python3
import sys
import zipfile

output, tag, build, revision, min_host, bridge, common = sys.argv[1:8]
jars = sys.argv[8:]
epoch = (2000, 1, 1, 0, 0, 0)
entries = {}
services = {}
skipped_suffixes = (".SF", ".RSA", ".DSA", ".EC")


def manifest_value(path, key):
    with zipfile.ZipFile(path) as jar:
        for line in jar.read("META-INF/MANIFEST.MF").decode("utf-8", "replace").splitlines():
            if line.startswith(key + ": "):
                return line[len(key) + 2:].strip()
    raise SystemExit("no " + key + " in " + path)


for path in [bridge, common] + jars:
    with zipfile.ZipFile(path) as jar:
        for name in jar.namelist():
            if name.endswith("/") or name == "module-info.class" or name.startswith("META-INF/versions/"):
                continue
            if name == "META-INF/MANIFEST.MF" or name == "META-INF/INDEX.LIST":
                continue
            if name.startswith("META-INF/") and name.upper().endswith(skipped_suffixes):
                continue
            if name.startswith("xmagemobile/bridge/Main") or name.startswith("xmagemobile/bridge/BridgeServer"):
                continue
            if name.startswith("META-INF/services/"):
                lines = services.setdefault(name, [])
                for line in jar.read(name).decode("utf-8").splitlines():
                    line = line.split("#")[0].strip()
                    if line and line not in lines:
                        lines.append(line)
                continue
            if name not in entries:
                entries[name] = jar.read(name)

for name, lines in services.items():
    entries[name] = ("\n".join(lines) + "\n").encode("utf-8")

manifest = [
    "Manifest-Version: 1.0",
    "Build-Time: " + manifest_value(common, "Build-Time"),
    "Engine-Tag: " + tag,
    "Engine-Build: " + build,
    "Engine-Revision: " + revision,
    "Engine-Min-Host: " + min_host,
]
entries["META-INF/MANIFEST.MF"] = ("\r\n".join(manifest) + "\r\n\r\n").encode("utf-8")

with zipfile.ZipFile(output, "w") as jar:
    for name in ["META-INF/MANIFEST.MF"] + sorted(n for n in entries if n != "META-INF/MANIFEST.MF"):
        info = zipfile.ZipInfo(name, epoch)
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = 0o644 << 16
        jar.writestr(info, entries[name])
