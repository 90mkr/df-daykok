"""데이콕 임시 아이콘 만들기 (대표님 그림이 정해지면 brand/ 를 바꿔 넣는다). 사용: python3 tool/make_icon.py"""
from PIL import Image, ImageDraw

INK = (27, 36, 55)
TABS = [(255, 231, 160), (255, 210, 214), (205, 231, 244), (228, 212, 244)]
BLUE = (36, 86, 230)


def draw(size=1024, pad=0.0):
    S = size * 4
    im = Image.new("RGB", (S, S), INK)
    d = ImageDraw.Draw(im)
    u = S * (1 - 2 * pad) / 100  # 100칸 기준
    o = S * pad
    X = lambda v: o + v * u
    # 색인 탭 (종이 뒤 오른쪽)
    for i, c in enumerate(TABS):
        y = 27 + i * 12.5
        d.rounded_rectangle([X(60), X(y), X(80), X(y + 10)], radius=u * 3, fill=c)
    # 종이
    d.rounded_rectangle([X(22), X(19), X(71), X(81)], radius=u * 5, fill=(255, 255, 255))
    # 콕 찍은 점 + 적은 줄
    d.ellipse([X(31), X(31), X(40), X(40)], fill=BLUE)
    d.rounded_rectangle([X(45), X(33.5), X(62), X(37.5)], radius=u * 2, fill=INK)
    for k, w in enumerate((31, 24, 28)):
        y = 49 + k * 9
        d.rounded_rectangle([X(31), X(y), X(31 + w), X(y + 3.4)], radius=u * 1.7, fill=(213, 217, 224))
    return im.resize((size, size), Image.LANCZOS)


base = draw(1024)
base.save("brand/icon.png")
for n, s in (("Icon-192", 192), ("Icon-512", 512)):
    base.resize((s, s), Image.LANCZOS).save(f"brand/{n}.png")
mask = draw(1024, pad=0.12)
for n, s in (("Icon-maskable-192", 192), ("Icon-maskable-512", 512)):
    mask.resize((s, s), Image.LANCZOS).save(f"brand/{n}.png")
base.resize((64, 64), Image.LANCZOS).save("brand/favicon.png")
for n, s in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
    base.resize((s, s), Image.LANCZOS).save(f"brand/ic_launcher_{n}.png")
print("아이콘 완료")
