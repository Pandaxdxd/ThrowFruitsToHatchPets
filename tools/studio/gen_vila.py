"""Converte assets/map/vila.json em src/server/Map/VilaData.luau (peças, colisões e lugares da vila inicial).
Uso: python tools/studio/gen_vila.py"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
d = json.load(open(os.path.join(ROOT, "assets/map/vila.json")))
# Neon no jogo estoura as cores: tons mais fechados que os da prévia
NEON = {"lamp": "#D9A45A", "gT": "#25A89E", "gP": "#CF5A96", "gV": "#8558D6", "gG": "#CF8F2E", "gW": "#D6B884"}
n = lambda k: f"{round(k, 3):g}"
out = ["--!strict", "-- GERADO por tools/studio/gen_vila.py (não edite à mão). Cena: tools/blender/map_vila.py.",
       "-- Pieces: malhas de cada peça (em ServerStorage.MapModels) e caixas de colisão { x, y, z, largura, altura,",
       "-- fundo, giro }. Places: { peça, x, y, z, giro em graus, escala }.",
       "local VilaData = {}", "", "VilaData.Pieces = {"]
for name, info in sorted(d["info"].items()):
    parts = ", ".join(f'"{p}"' for p in info["parts"])
    solid = ", ".join("{ " + ", ".join(n(k) for k in (-x, z + h / 2, y, sx, h, sy, yaw)) + " }" for x, y, z, sx, sy, h, yaw in info["solid"])
    out.append(f"\t{name} = {{ Parts = {{ {parts} }}, Solid = {{ {solid} }} }},")
out += ["} :: { [string]: { Parts: { string }, Solid: { { number } } } }", "", "VilaData.Places = {"]
out += [f'\t{{ "{k}", {n(x)}, {n(y)}, {n(z)}, {n(yaw % 360)}, {n(s)} }},' for k, x, z, y, yaw, s in d["places"]]
out += ["} :: { { any } }", "", "-- Só enfeite: some por inteiro no modo desempenho", "VilaData.Decor = {"]
out += [f"\t{k} = true," for k in d["decor"]]
out += ["} :: { [string]: boolean }", "", "-- Cor das malhas que brilham (sufixo do nome)", "VilaData.Glow = {"]
out += [f'\t{k} = "{v}",' for k, v in sorted(NEON.items())]
out += ["} :: { [string]: string }", "", "return VilaData", ""]
os.makedirs(os.path.join(ROOT, "src/server/Map"), exist_ok=True)
p = os.path.join(ROOT, "src/server/Map/VilaData.luau")
open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out))
print(os.path.getsize(p), "bytes", len(d["places"]), "lugares")
