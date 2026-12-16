# Os 6 personagens originais da Vila Sakura. Requer chibi_lib.py executado antes (Chibi no escopo).
import math
from mathutils import Vector

SKIN = '#FFE3CC'


def sakura_flower(c, key, center, size=0.04, normal=(0, -1, 0)):
    for i in range(5):
        a = i / 5 * math.tau
        off = Vector((math.cos(a), 0, math.sin(a))) * size * 0.6
        c.sphere(key, Vector(center) + off, scale=(size * 0.55, size * 0.25, size * 0.55))
    c.sphere('FlowerCenter', center + Vector((0, -size * 0.2, 0)), radius=size * 0.28)


def make_hana(loc):
    # Aprendiz de templo: quimono rosa curto, obi vinho, coques duplos com flores de cerejeira
    c = Chibi('Hana')
    c.color('Obi', '#B03A5B')
    c.color('Flower', '#FFFFFF')
    c.color('FlowerCenter', '#FFC107')
    c.color('Hair', '#6D4C41')
    hc, hr, hs = c.body(SKIN, '#FFC1D9', '#FFFFFF', '#B03A5B')
    # saia do quimono (cone largo) e mangas largas
    c.cone('Outfit', (0, 0, 0.32), (0, 0, 0.17), 0.15, 0.2)
    for side in (-1, 1):
        c.cone('Outfit', (side * 0.2, -0.01, 0.42), (side * 0.25, -0.02, 0.3), 0.06, 0.085)
    c.cone('Obi', (0, 0, 0.29), (0, 0, 0.37), 0.165, 0.155)
    c.sphere('Obi', (0, 0.15, 0.33), scale=(0.09, 0.04, 0.06))  # laço atrás
    # gola em V branca
    for side in (-1, 1):
        c.cone('Flower', (side * 0.05, -0.115, 0.5), (side * -0.01, -0.15, 0.37), 0.018, 0.012, segs=6)
    c.hair_cap()
    c.bangs(hc, hr, count=7, length=0.15)
    # mechas laterais
    for side in (-1, 1):
        c.tube('Hair', [(side * 0.36, -0.08, 0.95), (side * 0.37, -0.1, 0.78), (side * 0.33, -0.1, 0.66)],
               [0.05, 0.045, 0.01])
        # coques
        c.sphere('Hair', (side * 0.25, 0.08, 1.2), radius=0.12)
        sakura_flower(c, 'Flower', Vector((side * 0.3, -0.03, 1.22)), 0.045)
    c.anime_eyes(hc, hr, hs, '#8E5A3C', size=1.05)
    c.face_details(hc, hr, hs, 'smile')
    return c.finish(loc)


def make_taro(loc):
    # Corredor: jaqueta esportiva azul, bermuda, cabelo preto espetado, faixa vermelha com pontas ao vento
    c = Chibi('Taro')
    c.color('Hair', '#212121')
    c.color('Band', '#E53935')
    c.color('Stripe', '#FFFFFF')
    hc, hr, hs = c.body(SKIN, '#1E88E5', '#263238', '#FF7043')
    for side in (-1, 1):
        c.cone('Stripe', (side * 0.215, -0.012, 0.47), (side * 0.235, -0.015, 0.39), 0.051, 0.047, segs=12)
        c.capsule('Stripe', (side * 0.078, -0.02, 0.09), (side * 0.078, -0.02, 0.1), 0.06)  # meias
    c.cone('Stripe', (0, -0.12, 0.52), (0, -0.165, 0.28), 0.012, 0.012, segs=6)  # zíper
    c.hair_cap(extra=1.05)
    # espetos estilo shonen (originais, para cima e para trás)
    c.spikes(hc, hr, [(0, 0.2, 1), (0.5, 0.3, 0.9), (-0.5, 0.3, 0.9), (0.9, 0.4, 0.4), (-0.9, 0.4, 0.4),
                      (0.3, 0.8, 0.5), (-0.3, 0.8, 0.5), (0, 1, 0.1)], length=0.24, radius=0.1)
    c.bangs(hc, hr, count=5, length=0.17, width=0.085, tilt=0.03)
    # faixa na testa + pontas esvoaçando
    c.cone('Band', hc + Vector((0, 0.01, hr * 0.42)), hc + Vector((0, 0.01, hr * 0.62)), hr * 1.02, hr * 0.97, segs=32, caps=False)
    c.tube('Band', [hc + Vector((0.06, hr * 0.95, hr * 0.5)), hc + Vector((0.18, hr * 1.4, hr * 0.4)),
                    hc + Vector((0.3, hr * 1.8, hr * 0.5))], [0.035, 0.03, 0.015], segs=6)
    c.tube('Band', [hc + Vector((-0.04, hr * 0.95, hr * 0.5)), hc + Vector((-0.1, hr * 1.35, hr * 0.25)),
                    hc + Vector((-0.12, hr * 1.7, hr * 0.15))], [0.035, 0.03, 0.015], segs=6)
    c.anime_eyes(hc, hr, hs, '#3949AB', spread=0.135, size=0.95)
    c.face_details(hc, hr, hs, 'grin', blush=False)
    return c.finish(loc)


def make_yumi(loc):
    # Arqueira: túnica verde com capa curta, rabo de cavalo longo laranja-avermelhado, arco e aljava
    c = Chibi('Yumi')
    c.color('Hair', '#D84315')
    c.color('Leather', '#6D4C41')
    c.color('Wood', '#A1887F')
    c.color('String', '#FFFDE7')
    c.color('Feather', '#FFFFFF')
    hc, hr, hs = c.body(SKIN, '#43A047', '#2E7D32', '#5D4037')
    c.cone('Outfit', (0, 0, 0.3), (0, 0, 0.19), 0.15, 0.19)  # saia da túnica
    c.cone('Leather', (0, 0, 0.29), (0, 0, 0.33), 0.162, 0.158)  # cinto
    # capuz caído nas costas
    c.sphere('Outfit', (0, 0.13, 0.52), scale=(0.14, 0.07, 0.08))
    # aljava nas costas com flechas
    c.cone('Leather', (0.06, 0.17, 0.28), (-0.06, 0.2, 0.6), 0.05, 0.055)
    for i in range(3):
        base = Vector((-0.06 + i * 0.025, 0.2, 0.6))
        c.cone('Wood', base, base + Vector((-0.02, 0.01, 0.12)), 0.008, 0.008, segs=6)
        c.cone('Feather', base + Vector((-0.02, 0.01, 0.1)), base + Vector((-0.025, 0.01, 0.16)), 0.02, 0.004, segs=6)
    # arco na mão esquerda (x negativo)
    hand = Vector((-0.25, -0.035, 0.265))
    pts = [hand + Vector((0, -0.02, z)) + Vector((0, -0.06 * math.cos(z * 3.2), 0)) for z in (-0.32, -0.16, 0, 0.16, 0.32)]
    c.tube('Wood', pts, [0.008, 0.014, 0.018, 0.014, 0.008], segs=8)
    c.cone('String', pts[0], pts[-1], 0.003, 0.003, segs=4)
    c.hair_cap()
    c.bangs(hc, hr, count=6, length=0.16, tilt=-0.02)
    # rabo de cavalo alto
    c.sphere('Leather', hc + Vector((0, hr * 0.85, hr * 0.55)), radius=0.045)
    c.tube('Hair', [hc + Vector((0, hr * 0.95, hr * 0.6)), hc + Vector((0, hr * 1.35, hr * 0.35)),
                    hc + Vector((0, hr * 1.4, -hr * 0.3)), hc + Vector((0, hr * 1.2, -hr * 0.9))],
           [0.09, 0.1, 0.075, 0.01])
    for side in (-1, 1):
        c.tube('Hair', [(side * 0.355, -0.08, 0.96), (side * 0.36, -0.1, 0.78), (side * 0.32, -0.09, 0.68)],
               [0.045, 0.04, 0.008])
    c.anime_eyes(hc, hr, hs, '#2E7D32', size=1.0)
    c.face_details(hc, hr, hs, 'smile')
    return c.finish(loc)


def make_riku(loc):
    # Espadachim do vento: haori branco, calça cinza, cabelo prateado longo varrido, cachecol azul e katana
    c = Chibi('Riku')
    c.color('Hair', '#CFD8DC')
    c.color('Scarf', '#29B6F6')
    c.color('Blade', '#E0F7FA', 0.6)
    c.color('Guard', '#FFD54F')
    c.color('Handle', '#37474F')
    hc, hr, hs = c.body(SKIN, '#FAFAFA', '#546E7A', '#263238')
    c.cone('Outfit', (0, 0, 0.32), (0, 0, 0.16), 0.15, 0.21)  # haori abrindo embaixo
    c.cone('Handle', (0, 0, 0.3), (0, 0, 0.34), 0.162, 0.158)  # faixa
    for side in (-1, 1):
        c.cone('Outfit', (side * 0.2, -0.01, 0.42), (side * 0.25, -0.02, 0.3), 0.06, 0.08)
    # cachecol com ponta esvoaçando
    c.cone('Scarf', (0, 0, 0.52), (0, 0, 0.6), 0.1, 0.085, segs=20)
    c.tube('Scarf', [(0.06, 0.08, 0.56), (0.2, 0.25, 0.55), (0.35, 0.38, 0.62), (0.45, 0.5, 0.58)],
           [0.04, 0.045, 0.04, 0.01], segs=8)
    # katana na mão direita, erguida
    hand = Vector((0.25, -0.035, 0.265))
    # katana erguida na diagonal, para fora
    up = Vector((0.45, -0.25, 1)).normalized()
    c.cone('Handle', hand - up * 0.07, hand + up * 0.06, 0.02, 0.02, segs=8)
    c.cone('Guard', hand + up * 0.06, hand + up * 0.075, 0.05, 0.05, segs=12)
    c.lock('Blade', hand + up * 0.075, hand + up * 0.68, 0.05, Vector((0, -1, 0)).cross(up), flat=0.3, segs=4)
    c.hair_cap(extra=1.06)
    c.bangs(hc, hr, count=6, length=0.2, width=0.08, tilt=0.06)
    # mechas longas varridas para trás (pontas para fora da cabeça)
    for side in (-1, -0.5, 0, 0.5, 1):
        base = hc + Vector((side * 0.22, hr * 0.75, hr * 0.45 - abs(side) * 0.1))
        tip = hc + Vector((side * 0.34, hr * 1.75, -hr * 0.1 - abs(side) * 0.15))
        c.lock('Hair', base, tip, 0.1, Vector((0, 0.3, 1)), flat=0.5)
    c.anime_eyes(hc, hr, hs, '#0288D1', size=0.92, height=-0.01)
    c.face_details(hc, hr, hs, 'calm', blush=False)
    return c.finish(loc)


def make_sora(loc):
    # Guardiã do templo: blusa branca, hakama vermelha, cabelo branco muito longo, enfeite dourado e cajado com orbe
    c = Chibi('Sora')
    c.color('Hair', '#FFFFFF')
    c.color('Top', '#FFFFFF')
    c.color('Gold', '#FFC107', 0.2)
    c.color('Wood', '#5D4037')
    c.color('Orb', '#FF5252', 1.5)
    hc, hr, hs = c.body(SKIN, '#FFFFFF', '#D32F2F', '#3E2723')
    # hakama vermelha larga até os pés
    c.cone('Pants', (0, 0, 0.34), (0, 0, 0.06), 0.165, 0.22, segs=24)
    c.cone('Pants', (0, 0, 0.33), (0, 0, 0.38), 0.165, 0.16, segs=24)
    for side in (-1, 1):
        c.cone('Top', (side * 0.2, -0.01, 0.43), (side * 0.27, -0.02, 0.28), 0.06, 0.095)
        c.sphere('Pants', (side * 0.255, -0.02, 0.29), scale=(0.09, 0.09, 0.012))  # barra vermelha da manga
    # cajado com orbe e anéis dourados
    hand = Vector((0.25, -0.035, 0.265))
    c.cone('Wood', hand + Vector((0.01, 0, -0.27)), hand + Vector((0.01, 0, 0.55)), 0.016, 0.016, segs=8)
    c.cone('Gold', hand + Vector((0.01, 0, 0.55)), hand + Vector((0.01, 0, 0.6)), 0.03, 0.05, segs=10)
    c.sphere('Orb', hand + Vector((0.01, 0, 0.66)), radius=0.065)
    for a in range(4):
        ang = a * math.pi / 2
        c.cone('Gold', hand + Vector((0.01, 0, 0.6)),
               hand + Vector((0.01 + math.cos(ang) * 0.06, math.sin(ang) * 0.06, 0.72)), 0.008, 0.004, segs=6)
    c.hair_cap(extra=1.07)
    c.bangs(hc, hr, count=7, length=0.17, spread=1.1)
    # cabelo muito longo nas costas (cortina)
    for x in (-0.22, -0.11, 0, 0.11, 0.22):
        c.tube('Hair', [hc + Vector((x, hr * 0.85, 0)), hc + Vector((x * 1.15, hr * 1.05, -hr * 1.1)),
                        hc + Vector((x * 1.25, hr * 0.95, -hr * 2.2))], [0.08, 0.07, 0.02], segs=8)
    for side in (-1, 1):
        c.tube('Hair', [(side * 0.36, -0.07, 0.96), (side * 0.37, -0.09, 0.72), (side * 0.34, -0.08, 0.5)],
               [0.045, 0.04, 0.01])
        # enfeites dourados de templo
        c.sphere('Gold', (side * 0.3, -0.1, 1.12), radius=0.035)
        c.cone('Gold', (side * 0.3, -0.1, 1.1), (side * 0.32, -0.11, 0.98), 0.006, 0.006, segs=4)
        c.sphere('Orb', (side * 0.32, -0.11, 0.97), radius=0.016)
    c.anime_eyes(hc, hr, hs, '#C62828', size=0.98)
    c.face_details(hc, hr, hs, 'calm')
    return c.finish(loc)


def make_kitsune(loc):
    # Raposa ancestral chibi sentada: cabeça grande, orelhas, três caudas com pontas douradas,
    # marcas de chama douradas e corda sagrada (shimenawa) no pescoço
    c = Chibi('Kitsune')
    c.color('Fur', '#FB8C00')
    c.color('Cream', '#FFF3E0')
    c.color('Gold', '#FFD54F', 0.8)
    c.color('Rope', '#F5F5F5')
    c.color('Paper', '#FFFFFF')
    c.color('Nose', '#3E2723')
    c.color('EarIn', '#FFB74D')
    c.color('Hair', '#E65100')  # sobrancelhas
    # corpo sentado
    c.sphere('Fur', (0, 0.05, 0.28), scale=(0.22, 0.24, 0.26))
    c.sphere('Cream', (0, -0.1, 0.3), scale=(0.13, 0.12, 0.19))
    # patas da frente e de trás
    for side in (-1, 1):
        c.capsule('Fur', (side * 0.09, -0.12, 0.3), (side * 0.09, -0.15, 0.08), 0.05)
        c.sphere('Cream', (side * 0.09, -0.17, 0.05), scale=(0.055, 0.07, 0.045))
        c.sphere('Fur', (side * 0.17, 0.08, 0.1), scale=(0.09, 0.13, 0.09))
    # cabeça grande de raposa
    hc, hr, hs = Vector((0, -0.04, 0.78)), 0.33, (1.12, 1.0, 0.95)
    c.hc, c.hr, c.hs = hc, hr, hs
    c.sphere('Fur', hc, scale=tuple(hr * s for s in hs), segs=32, rings=20)
    # bochechas/focinho creme
    c.sphere('Cream', hc + Vector((0, -0.18, -0.12)), scale=(0.22, 0.17, 0.14))
    c.sphere('Cream', hc + Vector((0, -0.28, -0.1)), scale=(0.1, 0.09, 0.07))
    c.sphere('Nose', hc + Vector((0, -0.365, -0.07)), scale=(0.035, 0.022, 0.025))
    # tufos laterais
    for side in (-1, 1):
        c.cone('Cream', hc + Vector((side * 0.28, -0.08, -0.12)), hc + Vector((side * 0.42, -0.02, -0.2)), 0.08, 0.005, segs=8)
        # orelhas grandes
        base = hc + Vector((side * 0.19, 0.02, hr * 0.75))
        tip = base + Vector((side * 0.1, 0.02, 0.3))
        c.cone('Fur', base, tip, 0.1, 0.008, segs=12)
        c.cone('EarIn', base + Vector((0, -0.04, 0.02)), tip + Vector((0, -0.03, -0.04)), 0.06, 0.004, segs=10)
        c.cone('Gold', tip + Vector((side * -0.025, 0, -0.07)), tip, 0.025, 0.004, segs=8)
    # marcas de chama douradas na testa e bochechas
    c.cone('Gold', hc + Vector((0, -0.29, 0.2)), hc + Vector((0, -0.24, 0.32)), 0.03, 0.004, segs=8)
    for side in (-1, 1):
        c.cone('Gold', hc + Vector((side * 0.06, -0.3, 0.17)), hc + Vector((side * 0.09, -0.26, 0.26)), 0.018, 0.003, segs=8)
    # três caudas grandes em leque
    for i, ang in enumerate((-0.7, 0, 0.7)):
        d = Vector((math.sin(ang), 1, 0))
        pts = [Vector((0, 0.22, 0.15)),
               Vector((0, 0.22, 0.15)) + d * 0.18 + Vector((0, 0, 0.12)),
               Vector((0, 0.22, 0.15)) + d * 0.3 + Vector((0, 0, 0.38)),
               Vector((0, 0.22, 0.15)) + d * 0.28 + Vector((0, -0.05, 0.62))]
        c.tube('Fur', pts[:3], [0.06, 0.1, 0.11], segs=12)
        c.cone('Fur', pts[2], pts[3] + (pts[2] - pts[3]) * 0.45, 0.11, 0.085, segs=12)
        c.cone('Gold', pts[3] + (pts[2] - pts[3]) * 0.45, pts[3], 0.085, 0.004, segs=12)
    # corda sagrada no pescoço com papéis
    c.cone('Rope', (0, 0.0, 0.46), (0, 0.0, 0.52), 0.17, 0.16, segs=20)
    for side in (-1, 0, 1):
        c.box('Paper', (side * 0.08, -0.17 + abs(side) * 0.02, 0.42), (0.03, 0.006, 0.07), rot=(0.25, 0, -side * 0.3))
    c.anime_eyes(hc, hr, hs, '#FFB300', spread=0.14, height=0.0, size=1.0)
    c.face_details(hc, hr, hs, 'calm', blush=True)
    return c.finish(loc)


ALL = [('Hana', make_hana), ('Taro', make_taro), ('Yumi', make_yumi), ('Riku', make_riku),
       ('Sora', make_sora), ('Kitsune', make_kitsune)]
