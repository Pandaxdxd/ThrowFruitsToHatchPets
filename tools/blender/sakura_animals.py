# Animais voxel da Vila Sakura (primeira ilha). Requer voxel_lib.py executado antes (Voxel no escopo).
# Todos originais, inspirados em animais/folclore japonês de primavera.


def eyes(a, z, x=2, white='White', dark='Eye'):
    # olho 2x2 com brilho no canto de cima
    for zz in (z, z + 1):
        a.front(dark, x, zz, sym=True)
        a.front(dark, x + 1, zz, sym=True)
    a.front(white, x + 1, z + 1)
    a.front(white, -x, z + 1)


def make_bunny(loc):
    # Comum: Mochi, coelhinho branco com orelhas rosadas e flor de cerejeira
    a = Voxel('Mochi')
    a.color('Body', '#FFFFFF'); a.color('Pink', '#FFB7C9'); a.color('Eye', '#2B2B3A')
    a.color('White', '#FFFFFF'); a.color('Shade', '#E8E4F0'); a.color('Flower', '#FF8FB1')
    a.ball('Body', 0, 0.5, 3.5, 4, 4, 3.5)
    a.ball('Body', 0, -0.5, 9.5, 4.6, 4, 4)
    a.fill('Body', 2, 3, 0, 1, 13, 19, sym=True)          # orelhas
    a.fill('Pink', 2, 3, -0, 0, 14, 18, sym=True)
    a.fill('Pink', 2, 3, 0, 0, 14, 18, sym=True)
    for x in (2, 3):
        a.front('Pink', x, 15, sym=True); a.front('Pink', x, 16, sym=True); a.front('Pink', x, 17, sym=True)
    a.fill('Shade', 2, 3, -4, -3, 0, 1, sym=True)          # patinhas
    a.ball('Body', 0, 4.5, 3, 1.6, 1.6, 1.6)               # rabinho
    eyes(a, 10)
    a.front('Pink', 0, 9)                                  # nariz
    a.front('Pink', 4, 8, sym=True)                        # bochechas
    a.front('Shade', 0, 4); a.front('Shade', 0, 3); a.front('Shade', 1, 3, sym=True)
    a.fill('Flower', 3, 4, -1, 0, 13, 13); a.set('Flower', 4, -1, 14); a.set('Flower', 5, -1, 13)
    a.set('Pink', 4, -2, 13)
    return a.finish(loc)


def make_frog(loc):
    # Incomum: Kero, sapinho verde com pétala de cerejeira na cabeça
    a = Voxel('Kero')
    a.color('Body', '#7CC864'); a.color('Belly', '#D9F2B5'); a.color('Eye', '#2B2B3A'); a.color('White', '#FFFFFF')
    a.color('Mouth', '#3F7A2E'); a.color('Pink', '#FF9EB5'); a.color('Petal', '#FFC1D9')
    a.ball('Body', 0, 0.5, 3, 5, 4.2, 3.2)
    a.ball('Body', 0, -0.5, 7.5, 5.2, 4, 3.4)
    a.ball('Body', 3, -1, 10.5, 2, 2, 2); a.ball('Body', -3, -1, 10.5, 2, 2, 2)   # saltos dos olhos
    for x in (3, 4):
        for z in (10, 11):
            a.front('Eye', x, z, sym=True)
    a.front('White', 4, 11); a.front('White', -3, 11)
    a.front('White', 2, 10, sym=True); a.front('White', 2, 11, sym=True)  # contorno branco do olho
    a.front_rect('Mouth', -2, 2, 6, 6)
    a.front('Mouth', 3, 7, sym=True)
    a.front('Pink', 4, 7, sym=True)
    a.front_rect('Belly', -2, 2, 1, 4)
    a.fill('Body', 4, 6, -4, -2, 0, 1, sym=True)            # patas da frente
    a.fill('Belly', 5, 6, -5, -5, 0, 0, sym=True)
    a.fill('Body', 5, 6, 1, 4, 0, 2, sym=True)              # coxas
    a.fill('Petal', 0, 1, 0, 1, 11, 11); a.set('Petal', 1, 0, 12); a.set('Pink', 0, 0, 12)
    return a.finish(loc)


def make_tanuki(loc):
    # Raro: Pon, tanuki com folha mágica na cabeça e rabo listrado
    a = Voxel('Pon')
    a.color('Body', '#9C6B43'); a.color('Dark', '#4A3426'); a.color('Cream', '#F3E2C3'); a.color('Eye', '#1C1C24')
    a.color('White', '#FFFFFF'); a.color('Leaf', '#58B947'); a.color('Stem', '#3D7A2F'); a.color('Nose', '#1C1C24')
    a.ball('Body', 0, 0.5, 4, 4.3, 4.2, 4.2)
    a.ball('Body', 0, -0.5, 10.5, 4.8, 4, 3.8)
    a.fill('Dark', 3, 4, 0, 1, 14, 15, sym=True)             # orelhas
    a.front_rect('Cream', -2, 2, 1, 6)                       # barriga
    a.front_rect('Dark', 1, 4, 10, 12, sym=True)             # máscara
    a.front_rect('Cream', -1, 1, 8, 9)
    a.bump('Cream', 0, 9); a.bump('Cream', 1, 9, sym=True); a.bump('Cream', 0, 8)
    a.bump('Nose', 0, 9, out=1)
    eyes(a, 10, x=2, white='White', dark='Eye')
    a.front('Cream', 4, 9, sym=True)
    a.front('Cream', 0, 12); a.front('Cream', 0, 13)          # listra da testa
    a.fill('Dark', 2, 3, -4, -3, 0, 1, sym=True)              # patas
    a.fill('Dark', 4, 5, -2, -1, 4, 5, sym=True)              # bracinhos
    for i, z in enumerate(range(1, 8)):                       # rabo listrado
        c = 'Dark' if i % 2 else 'Body'
        a.ball(c, 0, 5 + i * 0.4, z, 1.8, 1.6, 0.6)
    a.fill('Stem', 0, 0, 0, 0, 15, 15)
    a.fill('Leaf', -1, 1, 0, 1, 16, 16); a.fill('Leaf', 0, 0, 0, 1, 17, 17); a.set('Leaf', 2, 0, 16)
    return a.finish(loc)


def make_crane(loc):
    # Épico: Tsuru, grou-japonês branco com coroa vermelha e asas de ponta preta
    a = Voxel('Tsuru')
    a.color('Body', '#FFFFFF'); a.color('Black', '#22232B'); a.color('Red', '#E53935'); a.color('Beak', '#B0A08A')
    a.color('Leg', '#4E4A52'); a.color('Eye', '#1C1C24'); a.color('Shade', '#E9E7F2'); a.color('Pink', '#FFB0C0')
    a.ball('Body', 0, 1.5, 7, 3.6, 5.2, 3.4)
    a.ball('Shade', 0, 2, 4.4, 2.6, 3.6, 1.2, only_existing=True)
    for z in range(9, 15):                                    # pescoço preto
        a.fill('Black', -1, 1, -3 + (z - 9) // 3, -2 + (z - 9) // 3, z, z)
    a.ball('Body', 0, -2.5, 16, 3, 2.8, 2.6)                  # cabeça
    a.fill('Red', -1, 1, -3, -1, 19, 19)                      # coroa vermelha
    a.fill('Red', 0, 0, -2, -1, 20, 20)
    a.fill('Beak', -1, 1, -6, -5, 15, 16); a.fill('Beak', 0, 0, -8, -7, 15, 15)
    for zz in (16, 17):
        a.front('Eye', 2, zz, sym=True)
    a.front('Pink', 3, 15, sym=True)
    # asas dobradas nas laterais (volume), pontas pretas caindo atrás
    a.ball('Body', 3.6, 2, 7.5, 1.6, 4.2, 2.6); a.ball('Body', -3.6, 2, 7.5, 1.6, 4.2, 2.6)
    a.ball('Black', 3.4, 6, 6.5, 1.4, 2.2, 1.8); a.ball('Black', -3.4, 6, 6.5, 1.4, 2.2, 1.8)
    a.fill('Black', -2, 2, 6, 8, 6, 8)                        # cauda
    a.fill('Leg', 1, 1, 1, 1, 0, 3, sym=True)                 # pernas finas
    a.fill('Leg', 1, 1, -1, 1, 0, 0, sym=True)
    return a.finish(loc)


def make_shiba(loc):
    # Lendário: Hachi, cão guardião shiba com cachecol vermelho e placa dourada
    a = Voxel('Hachi')
    a.color('Body', '#E8954A'); a.color('Cream', '#FFF1DC'); a.color('Eye', '#1C1C24'); a.color('White', '#FFFFFF')
    a.color('Nose', '#1C1C24'); a.color('Red', '#D32F2F'); a.color('Gold', '#FFC93C', True); a.color('Pink', '#FF9EB5')
    a.ball('Body', 0, 0.5, 4, 4.3, 4.6, 4)
    a.ball('Body', 0, -0.5, 10.5, 5, 4.2, 3.9)
    for i, z in enumerate(range(13, 17)):                     # orelhas triangulares
        w = 2 - i // 2
        a.fill('Body', 4 - w, 4, 0, 1, z, z, sym=True)
    a.front('Cream', 3, 14, sym=True)
    a.front_rect('Cream', -3, 3, 7, 9)                        # focinho e bochechas
    a.bump('Cream', 0, 8); a.bump('Cream', 1, 8, sym=True); a.bump('Cream', 0, 9)
    a.bump('Nose', 0, 9)
    eyes(a, 10, x=2)
    a.front('Cream', 2, 13, sym=True)                         # sobrancelhas de shiba
    a.front('Pink', 4, 8, sym=True)
    a.front_rect('Cream', -2, 2, 1, 4)
    a.ball('Red', 0, -0.2, 7, 4.6, 4.6, 0.9, only_existing=False)  # cachecol
    a.fill('Red', 2, 3, -5, -5, 4, 6)                         # ponta do cachecol
    a.front_rect('Gold', -1, 1, 3, 5)                         # placa dourada
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True)
    a.fill('Cream', 2, 3, -5, -5, 0, 0, sym=True)
    a.chain('Body', [(0, 5, 3), (0, 6.5, 6), (0, 5.5, 8.5)], 1.6, tip='Cream', tip_len=3)  # rabo enrolado
    a.front('Gold', 0, 13); a.front('Gold', 0, 14)            # emblema dourado na testa
    a.front('Red', 0, 12)
    return a.finish(loc)


def make_spirit_fox(loc):
    # Mítico: Hoshi, raposa-espírito branca de três caudas com chamas rosa e marcas vermelhas
    a = Voxel('Hoshi')
    a.color('Body', '#FFFFFF'); a.color('Red', '#E53950'); a.color('Eye', '#2B2B3A'); a.color('Gold', '#FFD54F', True)
    a.color('Flame', '#FF7AC8', True); a.color('Pink', '#FFB0D0'); a.color('Shade', '#ECE8F6'); a.color('Nose', '#2B2B3A')
    a.ball('Body', 0, 0.5, 4, 3.8, 4.2, 4.2)
    a.ball('Body', 0, -0.5, 10.5, 4.9, 4, 3.8)
    for i, z in enumerate(range(13, 18)):                     # orelhas altas
        w = 2 - i * 2 // 5
        a.fill('Body', 4 - w, 4, 0, 1, z, z, sym=True)
    for z in (14, 15):
        a.front('Pink', 3, z, sym=True)
    a.set('Flame', 4, 0, 18); a.set('Flame', -4, 0, 18)
    a.front_rect('Shade', -2, 2, 7, 8)
    a.bump('Body', 0, 8); a.bump('Body', 1, 8, sym=True); a.bump('Nose', 0, 9)
    # olhos dourados de espírito
    for zz in (10, 11):
        a.front('Gold', 2, zz, sym=True); a.front('Gold', 3, zz, sym=True)
    a.front('Eye', 2, 10, sym=True)
    a.front('Red', 4, 10, sym=True); a.front('Red', 4, 9, sym=True)   # marcas vermelhas
    a.front('Red', 0, 13); a.front('Red', 0, 12); a.front('Red', 1, 13, sym=True)
    a.front_rect('Shade', -2, 2, 1, 5)
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True)
    # colar com sino dourado
    a.ball('Red', 0, 0, 7.5, 4.3, 4.3, 0.6)
    a.bump('Gold', 0, 7); a.bump('Gold', 0, 6)
    # três caudas com ponta em chama
    for x in (-6, 0, 6):
        a.chain('Body', [(0, 4.5, 3), (x * 0.5, 7.5, 6), (x, 8.5, 11), (x * 1.15, 7.5, 16)], 1.9,
                tip='Flame', tip_len=6)
    return a.finish(loc)


ALL = [('Mochi', make_bunny), ('Kero', make_frog), ('Pon', make_tanuki), ('Tsuru', make_crane),
       ('Hachi', make_shiba), ('Hoshi', make_spirit_fox)]
