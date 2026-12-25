"""
Gera src/client/Visual/LeviathanShadowData.luau: o Leviatã visto de cima, nadando, em retângulos.
Usa os mesmos voxels do modelo, então a sombra tem os chifres, a juba, as asas e as garras dele.
  blender.exe --background --python tools/blender/divine_leviathan_shadow.py
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
M = {"__name__": "lev", "LEV_NO_BUILD": True}
p = os.path.join(HERE, "divine_leviathan.py")
exec(compile(open(p, encoding="utf-8").read(), p, "exec"), M)
CELL = 2
# cor do voxel -> tom embaixo d'água
TONE = {"navy": "N", "deep": "N", "black": "N", "mouth": "N", "blue": "B", "sky": "B", "cream": "W", "belly": "W",
        "white": "W", "ice": "W", "tooth": "W", "gold": "G", "goldD": "G", "goldL": "G", "glow": "L", "eye": "E",
        "tongue": "N"}
parts = {n: g for n, _, _, g in M["assemble"]()}
STEP = 27.1 / .1 / 30


def cells(points):
    """points: (x, y, altura, tom) -> {célula: tom do voxel mais alto}."""
    top = {}
    for x, y, h, t in points:
        k = (x // CELL, y // CELL)
        if k not in top or h > top[k][0] or (h == top[k][0] and t in "LE"):
            top[k] = (h, t)
    return {k: v[1] for k, v in top.items()}


def rects(c):
    c, out = dict(c), []
    for (x, y) in sorted(c):
        if (x, y) not in c:
            continue
        t, w, h = c[(x, y)], 1, 1
        while c.get((x, y + h)) == t:
            h += 1
        while all(c.get((x + w, y + k)) == t for k in range(h)):
            w += 1
        for i in range(w):
            for k in range(h):
                del c[(x + i, y + k)]
        out.append((x * CELL + (w * CELL - 1) / 2, y * CELL + (h * CELL - 1) / 2, w * CELL, h * CELL, t))
    return out


def flat(g, dx=0, dy=0):
    return [(x + dx, y + dy, z, TONE[c]) for (x, y, z), c in g.items()]


# de cima os olhos ficam escondidos na lateral: puxa para cima da cabeça, para acenderem na água
head = [(x + (-3 if x > 0 else 3) * (t == "E"), y, 99 if t == "E" else z, t) for x, y, z, t in flat(parts["Head"])]
groups = [("Head", 0, rects(cells(head)))]
for i in range(30):
    g = parts[f"Seg{i:02d}"]
    w = max(x for x, _, _ in g)
    pts = []
    for (x, y, z), c in g.items():
        t = TONE[c]
        if z <= .9 * w and t in "NBW":  # corpo em anéis de dois tons, sem o chuvisco das escamas
            t = "B" if y < 1 else "N"
        if abs(abs(x) - round(w * .78)) < 1:  # linha de luz do lado, puxada para a vista de cima
            t, z = "L", 99
        pts.append((x, y, z, t))
    groups.append((f"Seg{i:02d}", (i + .5) * STEP, rects(cells(pts))))
for tag, s in (("R", 1), ("L", -1)):
    # asa aberta e deitada, varrida para trás
    pts = [(x + s * 6, round(z * .8) + 6, y, TONE[c]) for (x, y, z), c in parts[f"Wing{tag}"].items()]
    groups.append((f"Wing{tag}", 5.5 * STEP, rects(cells(pts))))
    for name, k in (("Front", 7.5), ("Hind", 13.5)):
        pts = flat(parts[f"{name}Upper{tag}"], s * 8) + flat(parts[f"{name}Foot{tag}"], s * 17, 3)
        groups.append((f"{name}{tag}", k * STEP, rects(cells(pts))))
groups.append(("Fluke", 30 * STEP, rects(cells(flat(parts["Fluke"])))))

out = ["--!nonstrict", "-- GERADO por tools/blender/divine_leviathan_shadow.py (não edite à mão).",
       "-- Leviatã visto de cima, em voxels: { nome, distância da cabeça, \"x,y,largura,comprimento,tom;...\" }",
       "return {"]
for n, back, rs in groups:
    out.append(f'\t{{ "{n}", {back:.2f}, "' + ";".join(f"{x:g},{y:g},{w},{h},{t}" for x, y, w, h, t in rs) + '" },')
out += ["}", ""]
dst = os.path.abspath(os.path.join(HERE, "..", "..", "src", "client", "Visual", "LeviathanShadowData.luau"))
open(dst, "w", encoding="utf-8", newline="\n").write("\n".join(out))
print("SOMBRA", sum(len(r) for _, _, r in groups), "pecas;", {n: len(r) for n, _, r in groups if not n.startswith("Seg")})
