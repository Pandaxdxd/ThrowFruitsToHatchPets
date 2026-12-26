"""Converte assets/characters/divine/<pet>_anim.json em src/shared/Animations/<Módulo>.luau.
Uso: python tools/studio/gen_divine_anim.py leviata|raposa"""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PETS = {  # módulo, nome, marcadores por clipe
    "leviata": ("LeviataDivino", "do Leviatã Divino", {"Grito": "PataBate = 1.0667, Rugido = 1.1, FimRugido = 2.7"}),
    "raposa": ("RaposaDivina", "da Raposa Divina", {
        "Salto": "Mordida = 1.0, Pouso = 1.7333", "Uivo": "Grito = 1.0, Ceu = 2.6, FimGrito = 3.4667"}),
}
PET = sys.argv[1]
MODULE, TITLE, MARKERS = PETS[PET]
d = json.load(open(os.path.join(ROOT, f"assets/characters/divine/{PET}_anim.json")))
names = list(d["bones"])


def conv(x, y, z):  # eixos do Blender -> Roblox (frente em -Z)
    return -x, z, y


moved = [n for n in names if any(max(map(abs, f[n][4:])) > 1e-3 for c in d["clips"].values() for f in c["frames"])]
out = ["--!nonstrict", "-- GERADO por tools/studio/gen_divine_anim.py (não edite à mão).",
       f"-- Animações {TITLE} para BoneAnimator: por quadro, o giro de cada osso (x, y, z do",
       "-- quaternion × 10000) na ordem de Bones e o deslocamento (× 1000) dos ossos em Moved.",
       "return {", f"\tWalkSpeed = {d['walkSpeed']:.4f}, -- studs/s do andar na escala 1",
       f"\tHeight = {d['height']:.2f},",
       "\tBones = { " + ", ".join(f'"{n}"' for n in names) + " },",
       "\tMoved = { " + ", ".join(f'"{n}"' for n in moved) + " },", "\tClips = {"]
for name, c in d["clips"].items():
    out += [f"\t\t{name} = {{", f"\t\t\tLoop = {str(c['loop']).lower()},",
            f"\t\t\tLength = {c['times'][-1]:.4f},",
            "\t\t\tTimes = { " + ", ".join(f"{t:.4f}" for t in c["times"]) + " },"]
    if name in MARKERS:
        out.append(f"\t\t\tMarkers = {{ {MARKERS[name]} }},")
    out.append("\t\t\tFrames = {")
    for f in c["frames"]:
        v = [round(k * 1e4) for n in names for k in conv(*f[n][1:4])]
        v += [round(k * 1e3) for n in moved for k in conv(*f[n][4:7])]
        out.append('\t\t\t\t"' + ",".join(map(str, v)) + '",')
    out += ["\t\t\t},", "\t\t},"]
out += ["\t},", "}", ""]
p = os.path.join(ROOT, f"src/shared/Animations/{MODULE}.luau")
open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out))
print(os.path.getsize(p), "bytes; ossos que deslocam:", moved)
