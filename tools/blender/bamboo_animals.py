# Animais voxel da Floresta de Bambu (ilha 2). Requer voxel_lib.py e sakura_animals.py (função eyes) antes.


def bamboo_stick(a, x, y, z0, z1):
    for z in range(z0, z1 + 1):
        a.set('Stalk' if (z - z0) % 4 else 'Node', x, y, z)
    a.set('LeafB', x + 1, y, z1); a.set('LeafB', x + 2, y, z1 + 1)


def make_panda(loc):
    # Comum: Bambu, filhote de panda segurando um broto de bambu
    a = Voxel('Bambu')
    a.color('Body', '#FAFAFA'); a.color('Black', '#26262E'); a.color('Eye', '#FFFFFF'); a.color('White', '#26262E')
    a.color('Pink', '#FFB0C0'); a.color('Stalk', '#8BC34A'); a.color('Node', '#558B2F'); a.color('LeafB', '#66BB6A')
    a.ball('Body', 0, 0.5, 4, 4.4, 4.2, 4.2)
    a.ball('Body', 0, -0.5, 10.5, 5, 4.2, 3.9)
    a.ball('Black', 3.6, 0.5, 13.6, 1.4, 1.2, 1.4); a.ball('Black', -3.6, 0.5, 13.6, 1.4, 1.2, 1.4)
    a.ball('Black', 0, 0.5, 5.2, 4.5, 4.3, 1.3, only_existing=True)   # faixa preta nos ombros
    a.front_rect('Black', 1, 4, 9, 12, sym=True)                        # manchas dos olhos
    a.front_rect('Body', 0, 0, 9, 12)
    for zz in (10, 11):
        a.front('Eye', 2, zz, sym=True)
    a.front('Black', 2, 10, sym=True)                                   # pupila
    a.bump('Black', 0, 8)
    a.front('Pink', 4, 8, sym=True)
    a.fill('Black', 2, 3, -4, -3, 0, 1, sym=True)
    a.fill('Black', 4, 5, -2, -1, 3, 6, sym=True)
    bamboo_stick(a, 5, -3, 2, 11)
    return a.finish(loc)


def make_red_panda(loc):
    # Incomum: Lili, panda-vermelho com rabo listrado
    a = Voxel('Lili')
    a.color('Body', '#C8502A'); a.color('Cream', '#FFF1E0'); a.color('Dark', '#3B2418'); a.color('Eye', '#1C1C24')
    a.color('White', '#FFFFFF'); a.color('Nose', '#1C1C24'); a.color('Ring', '#E8A27A')
    a.ball('Dark', 0, 0.5, 3.6, 3.9, 4, 3.8)
    a.ball('Body', 0, 0.5, 4.6, 4, 4, 3, only_existing=True)
    a.ball('Body', 0, -0.5, 10.3, 5, 4, 3.8)
    for i, z in enumerate(range(13, 16)):
        a.fill('Body', 3 - (i // 2), 4, 0, 1, z, z, sym=True)
        if i < 2:
            a.front('Cream', 4, z, sym=True)
    a.front_rect('Cream', -3, 3, 7, 9)
    a.front('Cream', 2, 12, sym=True); a.front('Cream', 3, 12, sym=True)   # sobrancelhas
    a.front('Body', 2, 9, sym=True)
    a.bump('Cream', 0, 8); a.bump('Nose', 0, 9)
    eyes(a, 10)
    a.fill('Dark', 2, 3, -4, -3, 0, 1, sym=True)
    for i in range(9):
        c = 'Ring' if i % 3 == 1 else 'Body'
        a.ball(c, 0, 4.5 + i * 0.5, 2 + i * 0.9, 1.9, 1.7, 0.7)
    return a.finish(loc)


def make_monkey(loc):
    # Raro: Tico, macaquinho da neve segurando um pêssego
    a = Voxel('Tico')
    a.color('Body', '#A1887F'); a.color('Face', '#FFC4B0'); a.color('Eye', '#1C1C24'); a.color('White', '#FFFFFF')
    a.color('Peach', '#FFA07A'); a.color('PeachLeaf', '#43A047'); a.color('Mouth', '#B35C4C'); a.color('Pink', '#FF8FA3')
    a.ball('Body', 0, 0.5, 4, 4, 4, 4)
    a.ball('Body', 0, -0.5, 10.5, 4.8, 4, 3.9)
    a.front_rect('Face', -3, 3, 7, 12)
    a.front('Body', 0, 12); a.front('Body', 3, 12, sym=True)              # bico de cabelo
    a.bump('Face', 0, 8); a.bump('Face', 1, 8, sym=True)
    a.front('Mouth', 0, 7)
    eyes(a, 10, x=1)
    a.front('Pink', 3, 8, sym=True)
    a.ball('Body', 5, -0.5, 10.5, 1.3, 1, 1.6); a.ball('Body', -5, -0.5, 10.5, 1.3, 1, 1.6)  # orelhas
    a.ball('Face', 5.4, -1, 10.5, 0.6, 0.5, 1, )
    a.ball('Face', -5.4, -1, 10.5, 0.6, 0.5, 1)
    a.front_rect('Face', -2, 2, 2, 5)
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True)
    a.ball('Peach', 0, -5, 4.5, 2, 1.6, 2)                                # pêssego nas mãos
    a.fill('PeachLeaf', 0, 1, -5, -5, 7, 7)
    a.fill('Body', 3, 4, -4, -3, 3, 5, sym=True)                          # braços segurando
    a.chain('Body', [(0, 4.5, 2), (2, 6.5, 3), (3, 7, 6), (2, 6, 8)], 0.9)  # rabo enrolado
    return a.finish(loc)


def make_tiger(loc):
    # Épico: Ryo, filhote de tigre com listras e marca de bambu na testa
    a = Voxel('Ryo')
    a.color('Body', '#F59E2E'); a.color('Stripe', '#2A2025'); a.color('Cream', '#FFF6E5'); a.color('Eye', '#2E7D32')
    a.color('White', '#FFFFFF'); a.color('Nose', '#E57373'); a.color('Jade', '#2EE59D', True)
    a.ball('Body', 0, 0.8, 4, 4.3, 4.8, 4)
    a.ball('Body', 0, -0.5, 10.5, 5.2, 4.2, 3.9)
    a.ball('Body', 3.8, 0.3, 13.8, 1.4, 1, 1.4); a.ball('Body', -3.8, 0.3, 13.8, 1.4, 1, 1.4)
    a.front('Cream', 4, 14, sym=True)
    # listras: fatias horizontais nas laterais e costas
    for z in (3, 6, 9, 12):
        for (x, y, zz), c in list(a.v.items()):
            if zz == z and c == 'Body' and (abs(x) >= 3 or y >= 2):
                a.v[(x, y, zz)] = 'Stripe'
    a.front_rect('Cream', -3, 3, 7, 9)
    a.front_rect('Cream', -2, 2, 1, 5)
    a.bump('Cream', 0, 8); a.bump('Cream', 1, 8, sym=True); a.bump('Nose', 0, 9)
    eyes(a, 10, x=2)
    a.front('Stripe', 0, 13); a.front('Stripe', 1, 13, sym=True); a.front('Stripe', 0, 12)
    a.front('Jade', 0, 14)
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True); a.fill('Cream', 2, 3, -5, -5, 0, 0, sym=True)
    a.chain('Body', [(0, 5.5, 3), (0, 7.5, 5), (1, 8, 8)], 1.1, tip='Stripe', tip_len=3)
    return a.finish(loc)


def make_dragon(loc):
    # Lendário: Jade, dragãozinho oriental verde com chifres e bigodes dourados
    a = Voxel('Jade')
    a.color('Body', '#1FB57A'); a.color('Belly', '#F6E7B0'); a.color('Gold', '#FFCA28', True); a.color('Eye', '#1C1C24')
    a.color('White', '#FFFFFF'); a.color('Mane', '#0E7A55'); a.color('Pink', '#FF9EB5')
    a.ball('Body', 0, 0.5, 4, 4, 4.2, 4)
    a.front_rect('Belly', -2, 2, 1, 6)
    for z in range(1, 7):                                       # escamas da barriga
        if z % 2 == 0:
            a.front('Body', 0, z)
    a.ball('Body', 0, -0.8, 10.5, 5, 4.4, 3.9)
    a.bump('Body', 0, 8, out=2); a.bump('Body', 1, 8, sym=True, out=2); a.bump('Body', 0, 9, out=2); a.bump('Body', 1, 9, sym=True, out=1)
    a.bump('Mane', 1, 9, sym=True)                              # narinas
    eyes(a, 11, x=2)
    a.front('Pink', 4, 9, sym=True)
    for i in range(4):                                          # chifres dourados
        a.set('Gold', 2 + i // 2, 0, 14 + i); a.set('Gold', -2 - i // 2, 0, 14 + i)
    a.set('Gold', 4, 0, 17); a.set('Gold', -4, 0, 17)
    a.fill('Mane', -1, 1, 1, 4, 14, 14)                          # crina
    for y in range(1, 6):
        a.set('Mane', 0, y, 15 - y // 2)
    a.chain('Gold', [(2, -5.5, 8), (4, -6.5, 7), (6, -6, 5)], 0.5)   # bigodes
    a.chain('Gold', [(-2, -5.5, 8), (-4, -6.5, 7), (-6, -6, 5)], 0.5)
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True); a.fill('Gold', 2, 3, -5, -5, 0, 0, sym=True)
    a.fill('Body', 4, 5, -2, -1, 4, 6, sym=True)
    # cauda serpenteando
    a.chain('Body', [(0, 4.5, 2), (3, 7, 3), (0, 9, 5), (-3, 9, 8), (-1, 7, 11)], [1.8, 1.6, 1.3, 1.0, 0.8])
    a.chain('Mane', [(-1, 7, 11), (0, 6.5, 13)], 1.1)
    return a.finish(loc)


def make_deer(loc):
    # Mítico: Shika, cervo-espírito da floresta com chifres de luz e manchas brilhantes
    a = Voxel('Shika')
    a.color('Body', '#D8F3DC'); a.color('Shade', '#B7E4C7'); a.color('Glow', '#7CFFB2', True); a.color('Eye', '#1B4332')
    a.color('White', '#FFFFFF'); a.color('Nose', '#2D6A4F'); a.color('Spot', '#FFFFFF', True); a.color('Hoof', '#52796F')
    # corpo de quatro patas
    a.ball('Body', 0, 2, 6, 3.2, 5.5, 3.2)
    for x, y in ((2, -1.5), (-2, -1.5), (2, 5), (-2, 5)):
        a.fill('Body', x, x, round(y), round(y), 1, 4)
        a.fill('Hoof', x, x, round(y), round(y), 0, 0)
    a.ball('Shade', 0, 2, 4, 2.4, 4.5, 1.2, only_existing=True)
    for x, y, z in ((2, 1, 8), (-2, 3, 8), (2, 4, 7), (-1, 5, 9), (3, 3, 6), (-3, 0, 7)):
        if (x, y, z) in a.v:
            a.set('Spot', x, y, z)
    a.fill('Body', -1, 1, -3, -2, 8, 11)                         # pescoço
    a.ball('Body', 0, -3.5, 13, 3.6, 3.2, 3)
    a.bump('Body', 0, 11, out=2); a.bump('Body', 1, 11, sym=True, out=1); a.bump('Nose', 0, 12)
    eyes(a, 13, x=1)
    a.ball('Body', 4, -3, 14, 1.4, 0.6, 0.8); a.ball('Body', -4, -3, 14, 1.4, 0.6, 0.8)   # orelhas
    for s in (1, -1):                                            # chifres de luz ramificados
        a.chain('Glow', [(s * 2, -3, 15), (s * 3, -3, 18), (s * 5, -2, 20)], 0.5)
        a.chain('Glow', [(s * 3, -3, 18), (s * 2, -4, 21)], 0.5)
        a.chain('Glow', [(s * 4, -2.5, 19), (s * 6, -2, 19)], 0.5)
    a.set('Glow', 0, -6, 14)                                     # marca na testa
    a.front('Glow', 0, 15)
    a.chain('Body', [(0, 7.5, 7), (0, 8.5, 8)], 1.0, tip='Glow', tip_len=1)
    return a.finish(loc)


ALL_BAMBOO = [('Bambu', make_panda), ('Lili', make_red_panda), ('Tico', make_monkey), ('Ryo', make_tiger),
              ('Jade', make_dragon), ('Shika', make_deer)]
