# Os pets voxel das zonas 3 a 14. Requer voxel_lib.py, sakura_animals.py e pet_templates.py antes.
# Cada entrada: (id do personagem no jogo, molde, opções). Cores com (hex, True) brilham (Neon).
import math

N = True  # atalho: cor neon


def bat_wings(color='Wing'):
    def f(a):
        for s in (1, -1):
            a.chain(color, [(s * 4, 1, 6), (s * 7, 1.5, 8), (s * 9, 2, 6)], [1.2, 1.4, 0.9])
            a.ball(color, s * 7, 1.5, 6, 2.2, 0.6, 2.4)
    return f


def back_spikes(color='Spike'):
    def f(a):
        for z in range(2, 14, 2):
            for x in (-3, -1, 1, 3):
                ys = [k[1] for k in a.v if k[0] == x and k[2] == z]
                if ys:
                    a.set(color, x, max(ys) + 1, z)
    return f


def mushroom_hat(cap='Cap', dot='White'):
    def f(a):
        top = max(k[2] for k in a.v)
        a.ball(cap, 0, 0, top + 1.5, 4.6, 4.6, 1.8)
        for x, y in ((-2, -2), (2, 1), (0, 2), (2, -2)):
            a.set(dot, x, y, top + 3)
    return f


def lollipop(stick='White', candy='Candy'):
    def f(a):
        for z in range(2, 10):
            a.set(stick, 6, -3, z)
        a.ball(candy, 6, -3, 11, 2, 0.6, 2)
        a.set('White', 6, -4, 11)
    return f


def lantern_antenna(stalk='Fin', light='Glow'):
    def f(a):
        top = max(k[2] for k in a.v)
        a.chain(stalk, [(0, -1, top), (0, -3, top + 3), (0, -5, top + 3)], 0.5)
        a.ball(light, 0, -6, top + 3, 1.2, 1.2, 1.2)
    return f


def hammer_head(color='Body'):
    def f(a):
        a.fill(color, -7, 7, -1, 1, 9, 11)
        for s in (1, -1):
            a.set('Eye', s * 7, -2, 10)
    return f


def scorpion_tail(color='Body', stinger='Stinger'):
    def f(a):
        a.chain(color, [(0, 4, 3), (0, 7, 6), (0, 6, 10), (0, 3, 12)], [1.4, 1.2, 1.0, 0.9])
        a.ball(stinger, 0, 2, 12, 1.2, 1.2, 1.2)
    return f


def tusks(color='Horn'):
    def f(a):
        for s in (1, -1):
            a.fill(color, s * 2, s * 2, -8, -8, 10, 11)
    return f


def headdress(a_color='Stripe', b_color='Gold'):
    def f(a):
        for z in range(8, 15):
            for s in (1, -1):
                a.fill(a_color if z % 2 == 0 else b_color, s * 5, s * 6, -1, 1, z, z)
        a.fill(b_color, -4, 4, -1, 1, 15, 15)
    return f


def gem_head(color='Gem'):
    def f(a):
        top = max(k[2] for k in a.v)
        a.fill(color, 0, 0, -1, 0, top + 1, top + 2)
        a.set(color, 0, -1, top + 3)
    return f


def tail_fan(colors=('Fan', 'Gem')):
    def f(a):
        for i in range(7):
            ang = (i - 3) * 0.35
            x = math.sin(ang) * 8
            z = 6 + math.cos(ang) * 8
            a.chain(colors[i % 2], [(0, 5, 5), (x, 6.5, z)], [1.2, 1.0])
            a.ball(colors[1], x, 6.5, z, 1.0, 0.6, 1.0)
    return f


def moon_mark(color='Gold'):
    def f(a):
        a.front(color, 0, 13)
        a.front(color, 1, 13)
        a.front(color, -1, 12)
    return f


def star_spots(color='Star'):
    def f(a):
        pts = [(3, 3), (-3, 5), (2, 7), (-1, 2), (4, 8)]
        for x, z in pts:
            ys = [k[1] for k in a.v if k[0] == x and k[2] == z]
            if ys:
                a.set(color, x, max(ys), z)
    return f


def puffer_spikes(color='Spike'):
    def f(a):
        for (x, y, z) in ((5, 0, 7), (-5, 0, 7), (0, 0, 13), (4, 0, 11), (-4, 0, 11), (4, 0, 3), (-4, 0, 3), (0, 5, 7)):
            a.set(color, x, y, z)
    return f


def visor(color='Glow'):
    def f(a):
        for x in range(-3, 4):
            a.front(color, x, 13)
    return f


def gem_back(color='Gem'):
    def f(a):
        for z in (6, 9, 12):
            ys = [k[1] for k in a.v if k[0] == 0 and k[2] == z]
            if ys:
                a.set(color, 0, max(ys) + 1, z)
                a.set(color, 0, max(ys) + 2, z + 1)
    return f


PETS = [
    # ---------------- Ilha do Vulcão
    ('volcano_brasa', 'reptile', {'colors': {'Body': '#FF7043', 'Belly': '#FFCC80', 'Spike': '#BF360C', 'Flame': ('#FFAB00', N)}, 'tail_tip': 'Flame', 'spikes': True}),
    ('volcano_fagulha', 'sitter', {'colors': {'Body': '#4E342E', 'Belly': '#8D6E63', 'Wing': '#3E2723', 'Inner': ('#FF6D00', N)}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'none', 'extras': [bat_wings()]}),
    ('volcano_carvao', 'sitter', {'colors': {'Body': '#424242', 'Belly': '#EEEEEE', 'Ember': ('#FF6D00', N)}, 'ears': 'small', 'muzzle': 'Belly', 'tail': 'fluffy', 'extras': [spots('Belly', [(0, 12), (0, 13), (0, 14)]), spots('Ember', [(3, 3), (-2, 5)])]}),
    ('volcano_rubi', 'quad', {'colors': {'Body': '#8D6E63', 'Hoof': '#3E2723', 'Horn': '#FFD54F', 'Crack': ('#FF3D00', N)}, 'bulk': 1.3, 'horn': True, 'ears': 'small', 'tail': 'long', 'extras': [spots('Crack', [(2, 8), (-2, 9), (0, 10)])]}),
    ('volcano_ignis', 'dragon', {'colors': {'Body': '#B71C1C', 'Belly': '#FFAB00', 'Horn': '#212121', 'Wing': ('#FF6D00', N), 'Flame': ('#FFD600', N)}, 'tail_tip': 'Flame'}),
    ('volcano_fenix', 'bird', {'colors': {'Body': '#D50000', 'Belly': '#FFAB00', 'Beak': '#FFD54F', 'Wing': ('#FF6D00', N), 'Leg': '#FFD54F', 'Crest': ('#FFD54F', N), 'Flame': ('#FFAB00', N)}, 'crest': True, 'extras': [flame_tip()]}),
    # ---------------- Cidade Neon
    ('neon_pixel', 'sitter', {'colors': {'Body': '#263238', 'Belly': '#37474F', 'Glow': ('#00E5FF', N)}, 'ears': 'pointy', 'ear_inner': 'Glow', 'tail': 'long', 'tail_tip': 'Glow', 'extras': [spots('Glow', [(0, 13), (3, 3), (-3, 3)])]}),
    ('neon_byte', 'sitter', {'colors': {'Body': '#B0BEC5', 'Belly': '#ECEFF1', 'Glow': ('#FF4FD8', N)}, 'ears': 'round', 'ear_inner': 'Glow', 'tail': 'long', 'tail_tip': 'Glow'}),
    ('neon_glitch', 'bird', {'colors': {'Body': '#4527A0', 'Belly': '#7C4DFF', 'Beak': '#FFEB3B', 'Wing': ('#00E5FF', N), 'Leg': '#FFEB3B'}, 'tufts': True}),
    ('neon_holo', 'fish', {'colors': {'Body': '#00BCD4', 'Belly': '#B2EBF2', 'Fin': ('#FF4FD8', N), 'Mouth': '#006064'}}),
    ('neon_mecha', 'quad', {'colors': {'Body': '#607D8B', 'Hoof': '#263238', 'Belly': '#90A4AE', 'Glow': ('#FF1744', N)}, 'ears': 'pointy', 'ear_inner': 'Glow', 'tail': 'long', 'tail_tip': 'Glow', 'extras': [visor('Glow')]}),
    ('neon_dragao', 'dragon', {'colors': {'Body': '#7C4DFF', 'Belly': '#18FFFF', 'Horn': ('#FF4FD8', N), 'Wing': ('#00E5FF', N)}}),
    # ---------------- Recife de Coral
    ('coral_bolota', 'fish', {'colors': {'Body': '#FFD54F', 'Belly': '#FFF8E1', 'Fin': '#FF8A65', 'Mouth': '#E65100', 'Spike': '#FFFFFF'}, 'extras': [puffer_spikes()]}),
    ('coral_estrela', 'star', {'colors': {'Body': '#FF7043', 'Dot': '#FFCCBC'}, 'extras': [spots('Dot', [(3, 11), (-3, 11), (4, 5), (-4, 5)])]}),
    ('coral_pinca', 'crab', {'colors': {'Body': '#E53935', 'Claw': '#FF8A80', 'Mouth': '#7F0000'}}),
    ('coral_tuga', 'turtle', {'colors': {'Shell': '#66BB6A', 'Body': '#A5D6A7', 'Pattern': '#2E7D32'}}),
    ('coral_tintas', 'octopus', {'colors': {'Body': '#AB47BC', 'Spot': '#F8BBD0'}, 'tip': 'Spot'}),
    ('coral_leviata', 'serpent', {'colors': {'Body': '#FF6F61', 'Fin': ('#4DD0E1', N), 'Gold': ('#FFD54F', N)}, 'frill': True, 'extras': [crown()]}),
    # ---------------- Geleira Ártica
    ('ice_pingo', 'bird', {'colors': {'Body': '#263238', 'Belly': '#FFFFFF', 'Beak': '#FF9800', 'Wing': '#263238', 'Leg': '#FF9800', 'Scarf': '#E53935'}, 'extras': [scarf('Scarf', 9)]}),
    ('ice_floco', 'sitter', {'colors': {'Body': '#ECEFF1', 'Belly': '#FFFFFF'}, 'ears': 'none', 'muzzle': 'Belly', 'tail': 'none', 'wide': 1.2}),
    ('ice_neve', 'sitter', {'colors': {'Body': '#FFFFFF', 'Belly': '#F5F5F5', 'Inner': '#B3E5FC', 'Tip': '#B3E5FC'}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'fluffy', 'tail_tip': 'Tip'}),
    ('ice_gelida', 'bird', {'colors': {'Body': '#FAFAFA', 'Belly': '#ECEFF1', 'Beak': '#37474F', 'Wing': '#CFD8DC', 'Leg': '#37474F'}, 'tufts': True}),
    ('ice_iceberg', 'sitter', {'colors': {'Body': '#F5F5F5', 'Belly': '#FFFFFF', 'Scarf': '#4FC3F7'}, 'ears': 'round', 'muzzle': 'Belly', 'tail': 'ball', 'wide': 1.2, 'extras': [scarf('Scarf')]}),
    ('ice_aurora', 'quad', {'colors': {'Body': '#B2EBF2', 'Hoof': '#80DEEA', 'Belly': '#E0F7FA', 'Glow': ('#69F0AE', N)}, 'ears': 'pointy', 'ear_inner': 'Glow', 'tail': 'fluffy', 'tail_tip': 'Glow', 'extras': [spots('Glow', [(0, 14), (2, 8), (-2, 8)])]}),
    # ---------------- Oásis do Deserto
    ('desert_areia', 'sitter', {'colors': {'Body': '#FFCC80', 'Belly': '#FFF3E0', 'Inner': '#FFAB91'}, 'ears': 'tall', 'ear_inner': 'Inner', 'tail': 'fluffy', 'tail_tip': 'Belly'}),
    ('desert_sol', 'reptile', {'colors': {'Body': '#FFB74D', 'Belly': '#FFE0B2', 'Spike': '#E65100'}, 'spikes': True}),
    ('desert_duna', 'quad', {'colors': {'Body': '#D7A86E', 'Hoof': '#6D4C41', 'Belly': '#EFD9B4', 'Snout': '#EFD9B4', 'Rug': '#E53935'}, 'hump': True, 'ears': 'small', 'muzzle': 'Snout', 'tail': 'long', 'leg': 5}),
    ('desert_ferrao', 'crab', {'colors': {'Body': '#8D6E63', 'Claw': '#A1887F', 'Mouth': '#3E2723', 'Stinger': ('#FFC107', N)}, 'extras': [scorpion_tail()]}),
    ('desert_falcao', 'bird', {'colors': {'Body': '#FFD54F', 'Belly': '#FFF8E1', 'Beak': '#5D4037', 'Wing': '#8D6E63', 'Leg': '#5D4037', 'Crest': '#FFB300'}, 'crest': True}),
    ('desert_esfinge', 'sitter', {'colors': {'Body': '#FFE082', 'Belly': '#FFF8E1', 'Inner': '#1E88E5', 'Stripe': '#1E88E5', 'Gold': ('#FFD54F', N)}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'long', 'extras': [headdress()]}),
    # ---------------- Pântano Assombrado
    ('swamp_lodo', 'sitter', {'colors': {'Body': '#689F38', 'Belly': '#C5E1A5', 'Mud': '#5D4037'}, 'ears': 'none', 'tail': 'none', 'wide': 1.3, 'extras': [spots('Mud', [(3, 4), (-3, 3), (2, 12)])]}),
    ('swamp_pisca', 'bug', {'colors': {'Body': '#33691E', 'Glow': ('#EEFF41', N), 'Antenna': '#1B5E20', 'Wing': '#DCEDC8'}}),
    ('swamp_cocao', 'reptile', {'colors': {'Body': '#558B2F', 'Belly': '#DCEDC8', 'Spike': '#33691E'}, 'snout': True, 'spikes': True}),
    ('swamp_musgo', 'turtle', {'colors': {'Shell': '#827717', 'Body': '#AED581', 'Pattern': '#33691E', 'Leaf': '#7CB342'}, 'extras': [leaf_hat()]}),
    ('swamp_garca', 'bird', {'colors': {'Body': '#E0F2F1', 'Belly': '#B2DFDB', 'Beak': '#FFB300', 'Wing': '#80CBC4', 'Leg': '#FFB300', 'Crest': ('#B2FF59', N)}, 'crest': True}),
    ('swamp_espectro', 'sitter', {'colors': {'Body': '#4DB6AC', 'Belly': '#B2FF59', 'Gold': ('#FFD54F', N), 'Glow': ('#B2FF59', N)}, 'ears': 'none', 'tail': 'none', 'wide': 1.3, 'extras': [crown(), spots('Glow', [(3, 5), (-3, 5)])]}),
    # ---------------- Floresta de Cogumelos
    ('mushroom_cogu', 'snail', {'colors': {'Body': '#BCAAA4', 'Shell': '#E53935', 'Detail': '#FFFFFF'}}),
    ('mushroom_espinho', 'sitter', {'colors': {'Body': '#8D6E63', 'Belly': '#FFE0B2', 'Spike': '#5D4037'}, 'ears': 'small', 'muzzle': 'Belly', 'tail': 'none', 'extras': [back_spikes()]}),
    ('mushroom_avela', 'sitter', {'colors': {'Body': '#A1887F', 'Belly': '#FFE0B2', 'Inner': '#FF7043', 'Acorn': '#795548'}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'fluffy', 'tail_tip': 'Belly'}),
    ('mushroom_fungo', 'sitter', {'colors': {'Body': '#FFFFFF', 'Belly': '#F5F5F5', 'Inner': '#FFB0C0', 'Cap': '#E53935'}, 'ears': 'tall', 'ear_inner': 'Inner', 'tail': 'ball', 'extras': [mushroom_hat()]}),
    ('mushroom_javali', 'quad', {'colors': {'Body': '#6D4C41', 'Hoof': '#3E2723', 'Snout': '#FFAB91', 'Horn': '#FFFFFF', 'Moss': '#9CCC65'}, 'bulk': 1.25, 'ears': 'small', 'muzzle': 'Snout', 'tail': 'curl', 'extras': [tusks(), spots('Moss', [(0, 12), (1, 11)])]}),
    ('mushroom_mariposa', 'bug', {'colors': {'Body': '#B39DDB', 'Wing': '#FFF59D', 'Antenna': '#7E57C2', 'Glow': ('#FFF59D', N)}}),
    # ---------------- Ilha dos Doces
    ('candy_goma', 'sitter', {'colors': {'Body': '#FF5252', 'Belly': '#FF8A80'}, 'ears': 'round', 'tail': 'ball'}),
    ('candy_nuvem', 'sitter', {'colors': {'Body': '#F8BBD0', 'Belly': '#FFFFFF', 'Inner': '#B3E5FC'}, 'ears': 'tall', 'ear_inner': 'Inner', 'tail': 'fluffy', 'tail_tip': 'Inner'}),
    ('candy_pirulito', 'sitter', {'colors': {'Body': '#FF80AB', 'Belly': '#FFFFFF', 'Inner': '#FFEB3B', 'Candy': '#FFEB3B'}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'long', 'tail_tip': 'Inner', 'extras': [lollipop()]}),
    ('candy_confeito', 'quad', {'colors': {'Body': '#E1BEE7', 'Hoof': '#F8BBD0', 'Mane': '#FF4081', 'Sprinkle': '#40C4FF'}, 'mane': True, 'ears': 'pointy', 'tail': 'fluffy', 'tail_color': 'Mane', 'extras': [spots('Sprinkle', [(2, 9), (-2, 10)])]}),
    ('candy_caramelo', 'dragon', {'colors': {'Body': '#D4883A', 'Belly': '#FFF8E1', 'Horn': '#FFFFFF', 'Wing': '#FF8A65'}}),
    ('candy_chiclete', 'bird', {'colors': {'Body': '#FF4081', 'Belly': '#80D8FF', 'Beak': '#FFEB3B', 'Wing': ('#FF80AB', N), 'Leg': '#FFEB3B', 'Crest': ('#80D8FF', N), 'Flame': ('#80D8FF', N)}, 'crest': True, 'extras': [flame_tip()]}),
    # ---------------- Reino das Nuvens
    ('sky_piu', 'bird', {'colors': {'Body': '#64B5F6', 'Belly': '#FFFFFF', 'Beak': '#FFEB3B', 'Wing': '#42A5F5', 'Leg': '#FFEB3B', 'Crest': '#42A5F5'}, 'crest': True}),
    ('sky_la', 'sitter', {'colors': {'Body': '#FFFFFF', 'Belly': '#F5F5F5', 'Face': '#90A4AE'}, 'ears': 'long', 'muzzle': 'Face', 'tail': 'ball', 'wide': 1.3}),
    ('sky_brisa', 'sitter', {'colors': {'Body': '#FFE0B2', 'Belly': '#FFF8E1', 'Inner': '#FFAB91', 'Wing': '#FFFFFF'}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'long', 'extras': [bat_wings('Wing')]}),
    ('sky_grifinho', 'quad', {'colors': {'Body': '#FFD54F', 'Hoof': '#8D6E63', 'Mane': '#FFFFFF', 'Wing': '#FFFFFF', 'Beak': '#FFA000'}, 'mane': True, 'wings': True, 'ears': 'small', 'muzzle': 'Beak', 'tail': 'long'}),
    ('sky_pegaso', 'quad', {'colors': {'Body': '#FFFFFF', 'Hoof': '#FFC107', 'Mane': ('#FFC107', N), 'Wing': '#FFFFFF'}, 'mane': True, 'wings': True, 'ears': 'pointy', 'tail': 'fluffy', 'tail_color': 'Mane', 'leg': 5}),
    ('sky_dragao_nuvem', 'dragon', {'colors': {'Body': '#E3F2FD', 'Belly': '#FFFFFF', 'Horn': '#64B5F6', 'Wing': '#FFFFFF', 'Glow': ('#FFEB3B', N)}, 'tail_tip': 'Glow'}),
    # ---------------- Abismo Profundo
    ('abyss_lampiao', 'fish', {'colors': {'Body': '#1A237E', 'Belly': '#3949AB', 'Fin': '#283593', 'Mouth': '#E8EAF6', 'Glow': ('#FFEB3B', N)}, 'extras': [lantern_antenna()]}),
    ('abyss_gelatina', 'jelly', {'colors': {'Body': '#80DEEA', 'Tentacle': ('#E040FB', N)}}),
    ('abyss_ventosa', 'octopus', {'colors': {'Body': '#C62828', 'Spot': '#FFCDD2'}, 'tip': 'Spot'}),
    ('abyss_martelo', 'fish', {'colors': {'Body': '#546E7A', 'Belly': '#CFD8DC', 'Fin': '#455A64', 'Mouth': '#263238'}, 'extras': [hammer_head()]}),
    ('abyss_volt', 'serpent', {'colors': {'Body': '#283593', 'Fin': ('#00E5FF', N), 'Glow': ('#00E5FF', N)}, 'frill': True, 'extras': [star_spots('Glow')]}),
    ('abyss_kraken', 'octopus', {'colors': {'Body': '#311B92', 'Spot': ('#00E5FF', N), 'Gold': ('#FFD54F', N)}, 'tip': 'Spot', 'extras': [crown()]}),
    # ---------------- Caverna de Cristal
    ('crystal_quartzo', 'sitter', {'colors': {'Body': '#9575CD', 'Belly': '#E1BEE7', 'Gem': ('#EA80FC', N), 'Wing': '#7E57C2'}, 'ears': 'pointy', 'ear_inner': 'Gem', 'tail': 'none', 'extras': [bat_wings()]}),
    ('crystal_geodo', 'turtle', {'colors': {'Shell': '#8D6E63', 'Body': '#BCAAA4', 'Pattern': ('#CE93D8', N)}}),
    ('crystal_ametista', 'sitter', {'colors': {'Body': '#7E57C2', 'Belly': '#D1C4E9', 'Gem': ('#EA80FC', N)}, 'ears': 'none', 'muzzle': 'Belly', 'tail': 'none', 'extras': [gem_head()]}),
    ('crystal_prisma', 'reptile', {'colors': {'Body': '#80DEEA', 'Belly': '#FFFFFF', 'Spike': ('#FF80AB', N)}, 'spikes': True}),
    ('crystal_pavao', 'bird', {'colors': {'Body': '#4DD0E1', 'Belly': '#B2EBF2', 'Beak': '#FFD54F', 'Wing': '#26C6DA', 'Leg': '#FFD54F', 'Crest': '#26C6DA', 'Fan': '#00ACC1', 'Gem': ('#EA80FC', N)}, 'crest': True, 'extras': [tail_fan()]}),
    ('crystal_diamante', 'dragon', {'colors': {'Body': '#E0F7FA', 'Belly': '#FFFFFF', 'Horn': ('#B388FF', N), 'Wing': ('#B388FF', N), 'Gem': ('#80DEEA', N)}, 'extras': [gem_back()]}),
    # ---------------- Mar Galáctico
    ('cosmic_cometa', 'sitter', {'colors': {'Body': '#FFFFFF', 'Belly': '#E8EAF6', 'Star': ('#7C4DFF', N)}, 'ears': 'long', 'tail': 'curl', 'extras': [star_spots('Star')]}),
    ('cosmic_lua', 'sitter', {'colors': {'Body': '#ECEFF1', 'Belly': '#FFFFFF', 'Inner': '#FFD54F', 'Gold': ('#FFD54F', N)}, 'ears': 'tall', 'ear_inner': 'Inner', 'tail': 'ball', 'extras': [moon_mark()]}),
    ('cosmic_orbita', 'octopus', {'colors': {'Body': '#7C4DFF', 'Spot': ('#00E5FF', N)}, 'tip': 'Spot'}),
    ('cosmic_nebulosa', 'sitter', {'colors': {'Body': '#311B92', 'Belly': '#FF4FD8', 'Inner': '#FF80AB', 'Tip': ('#FF4FD8', N), 'Star': ('#FFFFFF', N)}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'fluffy', 'tail_tip': 'Tip', 'extras': [star_spots('Star')]}),
    ('cosmic_leao_solar', 'quad', {'colors': {'Body': '#FFB300', 'Hoof': '#E65100', 'Mane': ('#FF6D00', N), 'Belly': '#FFE082'}, 'mane': True, 'ears': 'round', 'tail': 'long', 'tail_tip': 'Mane', 'bulk': 1.15}),
    ('cosmic_galactica', 'whale', {'colors': {'Body': '#1A0B3D', 'Belly': '#311B92', 'Fin': '#4527A0', 'Mouth': '#FFD54F', 'Spout': ('#FFD54F', N), 'Star': ('#FFFFFF', N)}, 'extras': [star_spots('Star')]}),
]


def build(pet_id, template, spec):
    return TEMPLATES[template](pet_id, spec)


# ---------------- Ovo Celestial (evento): tema de festival celeste, dourado e brilhante
def halo(color='Gold'):
    def f(a):
        top = max(k[2] for k in a.v)
        for i in range(12):
            ang = i / 12 * math.tau
            a.set(color, round(math.cos(ang) * 3), round(math.sin(ang) * 1.5), top + 2)
    return f


def lantern_hold(frame='Frame', light='Lantern'):
    def f(a):
        for z in range(3, 9):
            a.set(frame, 6, -3, z)
        a.fill(frame, 5, 7, -4, -2, 9, 9)
        a.ball(light, 6, -3, 7, 1.6, 1.6, 2)
        a.fill(frame, 5, 7, -4, -2, 5, 5)
    return f


EVENT_PETS = [
    ('event_tenshi', 'sitter', {'colors': {'Body': '#FFF8E1', 'Belly': '#FFFFFF', 'Inner': '#FFD54F', 'Tip': ('#FFD54F', N), 'Gold': ('#FFD54F', N), 'Wing': '#FFFFFF'}, 'ears': 'pointy', 'ear_inner': 'Inner', 'tail': 'fluffy', 'tail_tip': 'Tip', 'extras': [halo(), bat_wings('Wing')]}),
    ('event_lantern', 'sitter', {'colors': {'Body': '#A1887F', 'Belly': '#FFF3E0', 'Frame': '#3E2723', 'Lantern': ('#FF7043', N), 'Mask': '#5D4037'}, 'ears': 'round', 'muzzle': 'Belly', 'tail': 'ringed', 'tail_tip': 'Mask', 'extras': [lantern_hold(), spots('Mask', [(2, 11), (3, 11), (-2, 11), (-3, 11)])]}),
    ('event_thunder', 'quad', {'colors': {'Body': '#3949AB', 'Hoof': '#1A237E', 'Belly': '#C5CAE9', 'Stripe': ('#FFEB3B', N), 'Glow': ('#FFEB3B', N)}, 'ears': 'pointy', 'ear_inner': 'Glow', 'tail': 'long', 'tail_tip': 'Glow', 'bulk': 1.0, 'extras': [side_paint('Stripe', 5, 14)]}),
    ('event_moon', 'dragon', {'colors': {'Body': '#1A237E', 'Belly': '#E0E0E0', 'Horn': ('#FFD54F', N), 'Wing': '#C5CAE9', 'Gold': ('#FFD54F', N)}, 'extras': [moon_mark(), crown()]}),
]
