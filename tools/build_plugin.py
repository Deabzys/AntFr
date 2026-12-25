"""Packs plugin/src into a single .rbxmx that Roblox Studio can load.

Usage: python tools/build_plugin.py [output.rbxmx]
The result is plain XML, so what gets installed can be read and compared with the source.
"""
import sys
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
PLUGIN_CONTEXT = 3  # Enum.RunContext.Plugin


def script(name, path, children, class_name="ModuleScript"):
    source = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    context = f'<token name="RunContext">{PLUGIN_CONTEXT}</token>' if class_name == "Script" else ""
    return (
        f'<Item class="{class_name}"><Properties><string name="Name">{escape(name)}</string>{context}'
        f'<ProtectedString name="Source">{escape(source)}</ProtectedString></Properties>{children}</Item>'
    )


def folder(name, children):
    return f'<Item class="Folder"><Properties><string name="Name">{escape(name)}</string></Properties>{children}</Item>'


def pack(directory, name):
    children = ""
    for entry in sorted(directory.iterdir()):
        if entry.is_dir():
            children += pack(entry, entry.name)
        elif entry.suffix == ".luau" and entry.stem not in ("init", "init.server"):
            children += script(entry.stem, entry, "")
    if (directory / "init.server.luau").exists():
        return script(name, directory / "init.server.luau", children, "Script")
    if (directory / "init.luau").exists():
        return script(name, directory / "init.luau", children)
    return folder(name, children)


def main():
    output = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dist" / "AntFr.rbxmx"
    version = (ROOT / "plugin" / "Version.txt").read_text(encoding="utf-8").strip()
    version_item = (
        '<Item class="StringValue"><Properties><string name="Name">Version</string>'
        f'<string name="Value">{escape(version)}</string></Properties></Item>'
    )
    body = folder("AntFr", pack(ROOT / "plugin" / "src", "Plugin") + version_item)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(f'<roblox version="4">{body}</roblox>\n', encoding="utf-8", newline="\n")
    print(output)


if __name__ == "__main__":
    main()
