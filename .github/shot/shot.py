"""데이콕 화면 사진 (휴대폰 390x844 · 작은 폰 360x640 · 태블릿 가로 1180x820). 사용: shot.py 주소 저장폴더"""
import os
import sys
import time

from playwright.sync_api import sync_playwright

URL, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
log = []
TABS = ["메모", "할일", "일정", "보관"]

with sync_playwright() as p:
    b = p.chromium.launch()
    for tag, W, H in (("phone", 390, 844), ("small", 360, 640), ("tablet", 1180, 820)):
        for i, name in enumerate(TABS):
            try:
                ctx = b.new_context(viewport={"width": W, "height": H}, device_scale_factor=2, locale="ko-KR")
                pg = ctx.new_page()
                pg.on("console", lambda m, t=tag: log.append(f"[{t} 콘솔] {m.text}"[:300]) if m.type == "error" else None)
                pg.goto(f"{URL}?tab={i}", wait_until="networkidle", timeout=90000)
                time.sleep(8)
                pg.screenshot(path=f"{OUT}/{tag}_{i + 1}_{name}.png")
                if tag == "phone" and i == 0:
                    # 메모 한 줄을 눌러 고치는 창
                    pg.mouse.click(W * 0.4, 250)
                    time.sleep(2)
                    pg.screenshot(path=f"{OUT}/{tag}_5_메모창.png")
                ctx.close()
            except Exception as e:
                log.append(f"[{tag} {name}] 오류: {e}")
    try:
        ctx = b.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="ko-KR")
        pg = ctx.new_page()
        pg.goto(f"{URL}?sky=1", wait_until="networkidle", timeout=90000)
        time.sleep(8)
        pg.screenshot(path=f"{OUT}/phone_6_하늘바탕.png")
        pg.mouse.click(390 - 28, 844 - 36)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_7_더보기.png")
        ctx.close()
    except Exception as e:
        log.append(f"[하늘] 오류: {e}")
    try:
        ctx = b.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="ko-KR")
        pg = ctx.new_page()
        pg.goto(f"{URL}?tab=2&flip=1", wait_until="networkidle", timeout=90000)
        time.sleep(8)
        pg.screenshot(path=f"{OUT}/phone_8_넘김중간.png")
        pg.goto(f"{URL}?tab=0", wait_until="networkidle", timeout=90000)
        time.sleep(7)
        pg.mouse.click(390 - 28, 96 + 82 * 3 + 38)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_9_넘긴뒤_보관.png")
        ctx.close()
    except Exception as e:
        log.append(f"[넘김] 오류: {e}")
    b.close()
open(f"{OUT}/log.txt", "w", encoding="utf-8").write("\n".join(log))
print("\n".join(log))
