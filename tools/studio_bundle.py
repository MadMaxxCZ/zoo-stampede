# Packs scripts of this repo into one .rbxmx model, so that they can be uploaded (Open Cloud,
# assetType Model), inserted into Studio and copied over the scripts there. It saves typing
# the same code twice. Each argument is  <studio path>=<file>,  e.g.
#   python tools/studio_bundle.py out.rbxmx StarterPlayer.StarterPlayerScripts.Controllers.LifeController=src/.../LifeController.lua
# Every script becomes a child of the model named after its Studio path; the kind of script
# comes from the file name (*.client.lua LocalScript, *.server.lua Script, else ModuleScript).
import sys
from xml.sax.saxutils import escape


def kind(path):
    if path.endswith(".client.lua"):
        return "LocalScript"
    if path.endswith(".server.lua"):
        return "Script"
    return "ModuleScript"


def main():
    out, pairs = sys.argv[1], sys.argv[2:]
    items = []
    for number, pair in enumerate(pairs, 1):
        studio, path = pair.split("=", 1)
        source = open(path, encoding="utf8").read().replace("]]>", "]]]]><![CDATA[>")
        items.append(f'<Item class="{kind(path)}" referent="RBX{number}"><Properties>'
                     f'<string name="Name">{escape(studio)}</string>'
                     f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>'
                     f'</Properties></Item>')
    xml = ('<roblox version="4"><Item class="Folder" referent="RBX0"><Properties>'
           '<string name="Name">StudioBundle</string></Properties>' + "".join(items) + '</Item></roblox>')
    open(out, "w", encoding="utf8").write(xml)
    print("wrote", out, len(xml), "bytes")


main()
