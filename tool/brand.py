"""자동 제작 때 앱 아이콘·첫 화면 색을 넣는다 (flutter create 다음에 실행). 사용: brand.py [web] [android]
그림 원본: brand/ (임시 아이콘 — tool/make_icon.py 로 만듦)"""
import os
import re
import shutil
import sys

what = set(sys.argv[1:]) or {"web", "android"}
APP = "아임노트"
BG = "#2E4AAE"  # 첫 화면 바탕 — 인트로(파란 그라데이션)와 이어지게 (대표님 12-02)

if "web" in what and os.path.isdir("web"):
    os.makedirs("web/icons", exist_ok=True)
    for n in ("Icon-192", "Icon-512", "Icon-maskable-192", "Icon-maskable-512"):
        shutil.copy(f"brand/{n}.png", f"web/icons/{n}.png")
    shutil.copy("brand/favicon.png", "web/favicon.png")
    p = "web/index.html"
    if os.path.exists(p):
        s = open(p, encoding="utf-8").read()
        s = re.sub(r"<title>[^<]*</title>", f"<title>{APP}</title>", s)
        s = re.sub(r'(apple-mobile-web-app-title" content=")[^"]*', lambda m: m.group(1) + APP, s)
        if "daykok-boot" not in s:
            s = s.replace("</head>", f'  <style id="daykok-boot">html,body{{background:{BG};}}</style>\n</head>', 1)
        open(p, "w", encoding="utf-8").write(s)
    p = "web/manifest.json"
    if os.path.exists(p):
        s = open(p, encoding="utf-8").read()
        s = re.sub(r'"name":\s*"[^"]*"', f'"name": "{APP}"', s)
        s = re.sub(r'"short_name":\s*"[^"]*"', f'"short_name": "{APP}"', s)
        s = re.sub(r'"background_color":\s*"[^"]*"', f'"background_color": "{BG}"', s)
        s = re.sub(r'"theme_color":\s*"[^"]*"', f'"theme_color": "{BG}"', s)
        open(p, "w", encoding="utf-8").write(s)

if "android" in what and os.path.isdir("android"):
    res = "android/app/src/main/res"
    for d in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        os.makedirs(f"{res}/mipmap-{d}", exist_ok=True)
        shutil.copy(f"brand/ic_launcher_{d}.png", f"{res}/mipmap-{d}/ic_launcher.png")
    for d in ("drawable", "drawable-v21"):
        p = f"{res}/{d}/launch_background.xml"
        if os.path.exists(p):
            s = open(p, encoding="utf-8").read()
            s = re.sub(r'<item android:drawable="[^"]*"\s*/>', f'<item><color android:color="{BG}"/></item>', s, count=1)
            open(p, "w", encoding="utf-8").write(s)
print("brand ok", what)
