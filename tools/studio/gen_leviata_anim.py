"""Converte assets/characters/divine/leviata_anim.json em src/shared/Animations/LeviataDivino.luau."""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
d = json.load(open(os.path.join(ROOT, "assets/characters/divine/leviata_anim.json")))
names = list(d["bones"])


def conv(x, y, z):  # eixos do Blender -> Roblox (frente em -Z)
    return -x, z, y


moved = [n for n in names if any(max(map(abs, f[n][4:])) > 1e-3 for c in d["clips"].values() for f in c["frames"])]
out = ["--!nonstrict", "-- GERADO por tools/studio/gen_leviata_anim.py (não edite à mão).",
       "-- Animações do Leviatã Divino para BoneAnimator: por quadro, o giro de cada osso (x, y, z do",
       "-- quaternion × 10000) na ordem de Bones e o deslocamento (× 1000) dos ossos em Moved.",
       "return {", f"\tWalkSpeed = {d['walkSpeed']:.4f}, -- studs/s do andar na escala 1",
       f"\tHeight = {d['height']:.2f},",
       "\tBones = { " + ", ".join(f'"{n}"' for n in names) + " },",
       "\tMoved = { " + ", ".join(f'"{n}"' for n in moved) + " },", "\tClips = {"]
for name, c in d["clips"].items():
    out += [f"\t\t{name} = {{", f"\t\t\tLoop = {str(c['loop']).lower()},",
            f"\t\t\tLength = {c['times'][-1]:.4f},",
            "\t\t\tTimes = { " + ", ".join(f"{t:.4f}" for t in c["times"]) + " },"]
    if name == "Grito":
        out.append("\t\t\tMarkers = { PataBate = 1.0667, Rugido = 1.1, FimRugido = 2.7 },")
    out.append("\t\t\tFrames = {")
    for f in c["frames"]:
        v = [round(k * 1e4) for n in names for k in conv(*f[n][1:4])]
        v += [round(k * 1e3) for n in moved for k in conv(*f[n][4:7])]
        out.append('\t\t\t\t"' + ",".join(map(str, v)) + '",')
    out += ["\t\t\t},", "\t\t},"]
out += ["\t},", "}", ""]
p = os.path.join(ROOT, "src/shared/Animations/LeviataDivino.luau")
open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out))
print(os.path.getsize(p), "bytes; ossos que deslocam:", moved)
