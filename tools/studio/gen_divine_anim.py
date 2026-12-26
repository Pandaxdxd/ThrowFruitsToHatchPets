"""Converte assets/characters/divine/<arquivo>_anim.json em src/shared/Animations/<Módulo>.luau.
Uso: python tools/studio/gen_divine_anim.py leviata|raposa|amaterasu1|amaterasu2"""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PETS = {  # arquivo, módulo, nome, marcadores por clipe, clipes (None = todos)
    "leviata": ("leviata", "LeviataDivino", "do Leviatã Divino",
                {"Grito": "PataBate = 1.0667, Rugido = 1.1, FimRugido = 2.7"}, None),
    "raposa": ("raposa", "RaposaDivina", "da Raposa Divina", {}, ("Andar", "Parado")),
    # a cutscene fica em dois módulos porque um script do Roblox não passa de 200 mil caracteres
    "amaterasu1": ("amaterasu", "AmaterasuCena1", "da cutscene da Amaterasu (parte 1)", {},
                   ("Reflexo", "Imperatriz", "Galho")),
    "amaterasu2": ("amaterasu", "AmaterasuCena2", "da cutscene da Amaterasu (parte 2)", {}, ("Captura",)),
}
FILE, MODULE, TITLE, MARKERS, ONLY = PETS[sys.argv[1]]
d = json.load(open(os.path.join(ROOT, f"assets/characters/divine/{FILE}_anim.json")))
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
    if ONLY and name not in ONLY:
        continue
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
out.append("\t},")
if sys.argv[1] == "amaterasu1":  # pálpebras: { x, y, z, largura, cor } em voxels, nos eixos do modelo
    out.append("\tLids = {")
    for kind, rows in d["lids"].items():
        cells = ", ".join(f'{{ {-x:g}, {z}, {y}, {w}, "{c}" }}' for x, y, z, w, c in rows)
        out.append(f"\t\t{kind} = {{ {cells} }},")
    out.append("\t},")
if sys.argv[1] == "amaterasu2":  # ponta da cauda, a partir da junta TailR3_4
    out.append("\tTip = { " + ", ".join(f"{k:.4f}" for k in conv(*d["tip"])) + " },")
out += ["}", ""]
p = os.path.join(ROOT, f"src/shared/Animations/{MODULE}.luau")
open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out))
print(os.path.getsize(p), "bytes; ossos que deslocam:", moved)
