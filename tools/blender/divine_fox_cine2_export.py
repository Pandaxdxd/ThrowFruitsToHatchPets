"""
Exporta os movimentos da cutscene da Amaterasu (divine_fox_cine2.py) para o jogo, no formato de
divine_export.py: assets/characters/divine/amaterasu_anim.json. Depois rode tools/studio/gen_divine_anim.py.
  blender.exe --background --python tools/blender/divine_fox_cine2_export.py
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "characters", "divine"))
sys.argv = ["blender", "--", os.path.join(HERE, "__pycache__"), "1", "10", "0", "0"]  # monta tudo, não renderiza
_p = os.path.join(HERE, "divine_fox_cine2.py")
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"))

parts = [(n, par, m.translation.copy()) for n, par, m, _ in F["assemble"]()]
CLIPS2 = {"Reflexo": (FULL, VANISH, 4), "Imperatriz": (S4, S5, 4), "Captura": (S5, OVER, 3), "Galho": (FINAL, END, 5)}
data = {"bones": {n: {"parent": par, "pos": list(t)} for n, par, t in parts}, "clips": {}, "walkSpeed": 0, "height": 12.81}
for name, (a, b, step) in CLIPS2.items():
    fs = list(range(a, b, step)) + [b - .001]
    frames = []
    for f in fs:
        _, P, _ = place(f)
        D = {k: P[k] @ REST[k].inverted() for k in P}
        fr = {}
        for n, par, t in parts:
            E = (D[par].inverted() if par else Matrix()) @ D[n]
            q = E.to_quaternion()
            if q.w < 0:
                q = -q
            fr[n] = [round(k, 5) for k in (*q, *(E @ t - t))]
        frames.append(fr)
    data["clips"][name] = {"loop": False, "times": [(f - a) / 30 for f in fs], "frames": frames}
# pálpebras e olhos soltos: linhas de voxels presas à cabeça (x, y, z do centro, largura, cor)
data["lids"] = {}
for kind, g in lids.items():
    rows, left = [], dict(g)
    for (x, y, z) in sorted(g):
        if (x, y, z) not in left:
            continue
        c, w = left[(x, y, z)], 0
        while left.get((x + w, y, z)) == c:
            del left[(x + w, y, z)]
            w += 1
        rows.append([x + (w - 1) / 2, y, z, w, c])
    data["lids"][kind] = rows
# ponta da cauda que agarra a fruta, a partir da junta TailR3_4, nos eixos do modelo
data["tip"] = list(REST["TailR3_4"].to_3x3() @ Vector((.6, 0, 1.5)))
json.dump(data, open(os.path.join(OUT_DIR, "amaterasu_anim.json"), "w"))
print("exportado", {k: len(c["frames"]) for k, c in data["clips"].items()}, {k: len(v) for k, v in data["lids"].items()})
