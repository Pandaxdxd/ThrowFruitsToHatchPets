"""Converte assets/map/lagos.json em src/server/Map/LagosData.luau (lagos de treino) e
src/shared/Models/TrainingFishData.luau (peixes). Uso: python tools/studio/gen_lagos.py"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
d = json.load(open(os.path.join(ROOT, "assets/map/lagos.json")))
# Neon no jogo estoura as cores: tons mais fechados que os da prévia
NEON = {"lamp": "#D9A45A", "gT": "#25A89E", "gP": "#CF5A96", "gV": "#8558D6", "gG": "#B8781C", "gW": "#C2A574",
        "gL": "#8FC43C", "gO": "#B9440F", "gY": "#B37D14", "gC": "#1FA6CC", "gM": "#BC3FD0", "gI": "#92C4DA"}
n = lambda k: f"{round(k, 3) + 0:g}"
vec = lambda v: "{ " + ", ".join(n(k) for k in v) + " }"
names = lambda v: "{ " + ", ".join(f'"{k}"' for k in v) + " }"
glow = [f'\t{k} = "{NEON[k]}",' for k in sorted(d["glow"])]


def save(path, lines):
    p = os.path.join(ROOT, path)
    open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print(path, os.path.getsize(p), "bytes")


out = ["--!strict", "-- GERADO por tools/studio/gen_lagos.py (não edite à mão). Cena: tools/blender/map_lagos.py.",
       "-- Ponds[nível]: malhas (em ServerStorage.PondModels), caixas de colisão { x, y, z, largura, altura, fundo, giro }",
       "-- e peças que se mexem (Kind = movimento do TrainingPondVFX). Boxes: { cor, brilha, x, y, z, tamanho, rotação }.",
       "local LagosData = {}", "", "type Mover = {", "\tName: string,", "\tKind: string,", "\tIdx: number,", "\tAt: { number },",
       "\tAnchor: { number }?,", "\tParts: { string }?,", "\tBoxes: { { any } }?,", "}",
       "type Pond = { Sign: string, Parts: { string }, Solid: { { number } }, Movers: { Mover } }", "", "LagosData.Ponds = {"]
for sign, p in zip(d["signs"], d["ponds"]):
    out += ["\t{", f'\t\tSign = "{sign}",', f'\t\tParts = {names(p["parts"])},', "\t\tSolid = {"]
    out += ["\t\t\t" + vec((-x, z + h / 2, y, sx, h, sy, yaw)) + "," for x, y, z, sx, sy, h, yaw in p["solid"]]
    out += ["\t\t},", "\t\tMovers = {"]
    for m in p["movers"]:
        s = f'Name = "{m["name"]}", Kind = "{m["kind"]}", Idx = {m["idx"]}, At = {vec(m["at"])}'
        if m["anchor"]:
            s += f', Anchor = {vec(m["anchor"])}'
        if "parts" in m:
            s += f', Parts = {names(m["parts"])}'
        else:
            boxes = []
            for col, *k in m["boxes"]:
                lit = col in d["glow"]
                boxes.append("{ " + ", ".join([f'"{NEON[col] if lit else d["colors"][col]}"', "true" if lit else "false"] + [n(v) for v in k]) + " }")
            s += f', Boxes = {{ {", ".join(boxes)} }}'
        out.append(f"\t\t\t{{ {s} }},")
    out += ["\t\t},", "\t},"]
out += ["} :: { Pond }", "", "-- Cor das malhas que brilham (sufixo do nome)", "LagosData.Glow = {"] + glow + ["} :: { [string]: string }", "", "return LagosData"]
save("src/server/Map/LagosData.luau", out)

out = ["--!strict", "-- GERADO por tools/studio/gen_lagos.py (não edite à mão). Modelos: tools/blender/train_fish.py.",
       "-- Fish[nível]: malhas (em ReplicatedStorage.FishModels), boca, junta da cauda e anel (centro e inclinação em graus).",
       "local TrainingFishData = {}", "", "type Fish = {", "\tName: string,", "\tLength: number,", "\tMouth: { number },", "\tTail: number,",
       "\tRing: { number },", "\tTilt: { number },", "\tParts: { string },", "}", "", "TrainingFishData.Fish = {"]
for f in d["fish"]:
    out.append(f'\t{{ Name = "{f["name"]}", Length = {n(f["length"])}, Mouth = {vec(f["mouth"])}, Tail = {n(f["tail"])}, Ring = {vec(f["ring"])}, '
               f'Tilt = {vec(f["tilt"])}, Parts = {names(f["parts"])} }},')
out += ["} :: { Fish }", "", "TrainingFishData.Glow = {"] + glow + ["} :: { [string]: string }", "", "return TrainingFishData"]
save("src/shared/Models/TrainingFishData.luau", out)
