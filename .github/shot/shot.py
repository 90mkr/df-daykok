"""데이콕 화면 사진 (휴대폰 390x844 · 작은 폰 360x640 · 태블릿 가로 1180x820). 사용: shot.py 주소 저장폴더"""
import os
import sys
import time

from playwright.sync_api import sync_playwright

URL, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
log = []
TABS = ["home", "memo", "todo", "cal", "keep", "dday", "alarm"]


def shot(b, name, W, H, q, wait=8, after=None, locale="ko-KR", tz="Asia/Seoul"):
    try:
        ctx = b.new_context(viewport={"width": W, "height": H}, device_scale_factor=2, locale=locale, timezone_id=tz)
        pg = ctx.new_page()
        pg.on("console", lambda m: log.append(f"[{name} 콘솔] {m.text}"[:300]) if m.type == "error" else None)
        pg.goto(f"{URL}?open=1&{q}", wait_until="networkidle", timeout=90000)
        time.sleep(wait)
        pg.screenshot(path=f"{OUT}/{name}.png")
        if after:
            after(pg)
        ctx.close()
    except Exception as e:
        log.append(f"[{name}] 오류: {e}")


with sync_playwright() as p:
    b = p.chromium.launch()
    # 아래 막대 + 옆 메뉴 — 대표님 12-13 (오른쪽 색인 탭을 버림)
    shot(b, "w340_b_여섯칸", 340, 720, "all=1&tab=memo&bar=memo,cal,keep,todo,diary")
    shot(b, "phone_t_할일날짜", 390, 844, "all=1&tab=todo&demo=todos")
    shot(b, "phone_t_할일창", 390, 844, "all=1&tab=todo&demo=tododay")
    shot(b, "phone_t_달력할일", 390, 844, "all=1&tab=cal&demo=todos")
    shot(b, "phone_m_메모목록", 390, 844, "all=1&tab=memo&demo=memos")
    shot(b, "w340_m_메모목록", 340, 720, "all=1&tab=memo&demo=memos")
    shot(b, "phone_b_기본", 390, 844, "")
    shot(b, "phone_b_메뉴", 390, 844, "all=1&menu=1")
    shot(b, "phone_x_사진저장", 390, 844, "all=1&tab=memo&blobtest=1")
    shot(b, "phone_x_휴지통", 390, 844, "all=1&trash=1")
    shot(b, "w340_b_기본", 340, 720, "all=1&tab=cal")
    shot(b, "w340_b_메뉴", 340, 720, "all=1&menu=1")
    shot(b, "phone_b_홈", 390, 844, "all=1&tab=home")
    shot(b, "phone_b_영어", 390, 844, "all=1&menu=1&lang=en")
    shot(b, "tablet_b_기본", 1180, 820, "all=1&tab=memo")
    # 글로 쓰는 노트 — 대표님 12-12 (그리기는 그 안의 한 도구)
    shot(b, "phone_n_노트", 390, 844, "note=demo")
    shot(b, "phone_n_배경", 390, 844, "note=bg")
    shot(b, "phone_n_스티커", 390, 844, "note=sticker")
    shot(b, "phone_n_목록", 390, 844, "note=list")
    shot(b, "phone_n_글꼴", 390, 844, "note=text")
    shot(b, "w340_n_글꼴", 340, 720, "note=text")
    shot(b, "w340_n_노트", 340, 720, "note=list")
    shot(b, "phone_n_영어", 390, 844, "note=sticker&lang=en")
    shot(b, "phone_n_더보기", 390, 844, "note=more")
    shot(b, "phone_n_보내기", 390, 844, "note=share")
    shot(b, "phone_n_일정넣기", 390, 844, "note=plan")
    shot(b, "tablet_n_노트", 1180, 820, "note=bg")
    shot(b, "fold_n_글꼴", 830, 920, "note=text")
    shot(b, "fold_n_배경", 830, 920, "note=bg")
    shot(b, "fold_n_스티커", 830, 920, "note=sticker")
    shot(b, "fold_n_목록", 830, 920, "note=list")
    shot(b, "fold_n_더보기", 830, 920, "note=more")
    shot(b, "fold_n_보내기", 830, 920, "note=share")
    shot(b, "fold_n_일정넣기", 830, 920, "note=plan")
    shot(b, "phone_n_목록화면", 390, 844, "all=1&tab=memo")
    if "[노트만]" in os.environ.get("MSG", ""):  # 글 노트만 빨리 볼 때
        b.close()
        raise SystemExit
    # 노트 쓰기(필기) 화면 — 대표님 12-12
    shot(b, "phone_d_노트쓰기", 390, 844, "draw=demo")
    shot(b, "phone_d_펜설정", 390, 844, "draw=pen")
    shot(b, "phone_d_지우개", 390, 844, "draw=erase")
    shot(b, "phone_d_종이", 390, 844, "draw=paper")
    shot(b, "w340_d_펜설정", 340, 720, "draw=pen")
    shot(b, "small_d_노트쓰기", 360, 640, "draw=demo")
    shot(b, "tablet_d_노트쓰기", 1180, 820, "draw=demo")
    shot(b, "phone_d_영어", 390, 844, "draw=pen&lang=en")
    shot(b, "phone_d_넣기", 390, 844, "draw=add")
    shot(b, "phone_d_글상자고름", 390, 844, "draw=sel")
    shot(b, "w340_d_글상자고름", 340, 720, "draw=sel")
    shot(b, "phone_d_올가미", 390, 844, "draw=lasso")
    shot(b, "w340_d_올가미", 340, 720, "draw=lasso")
    shot(b, "phone_d_여러장", 390, 844, "draw=pages")
    shot(b, "phone_d_글상자창", 390, 844, "draw=text")
    shot(b, "phone_d_메모_노트단추", 390, 844, "all=1&tab=memo")
    shot(b, "w340_d_메모_노트단추", 340, 720, "all=1&tab=memo&skin=leather")
    if "[노트만]" in os.environ.get("MSG", ""):  # 노트 쓰기 화면만 빨리 볼 때
        b.close()
        open(f"{OUT}/log.txt", "w", encoding="utf-8").write("\n".join(log))
        sys.exit(0)
    for i, t in enumerate(TABS):
        shot(b, f"phone_{i + 1}_{t}", 390, 844, f"all=1&tab={t}")
    shot(b, "small_1_home", 360, 640, "all=1&tab=home")
    shot(b, "small_3_alarm", 360, 640, "all=1&tab=alarm")
    shot(b, "small_4_dday", 360, 640, "all=1&tab=dday")
    shot(b, "small_2_cal", 360, 640, "all=1&tab=cal")
    shot(b, "tablet_1_home", 1180, 820, "all=1&tab=home")
    shot(b, "phone_c_나의관리", 390, 844, "all=1&tab=care&demo=care")
    shot(b, "small_c_나의관리", 360, 640, "all=1&tab=care&demo=care")
    shot(b, "phone_c_나의관리_빈", 390, 844, "all=1&tab=care")
    shot(b, "phone_c_홈_나의관리", 390, 1400, "all=1&tab=home&demo=care")
    shot(b, "phone_c_나의관리_영어", 390, 844, "all=1&tab=care&demo=care&lang=en")
    shot(b, "phone_i_인트로", 390, 844, "intro=hold", wait=10)
    shot(b, "small_i_인트로", 360, 640, "intro=hold", wait=10)
    shot(b, "tablet_i_인트로", 1180, 820, "intro=hold", wait=10)
    shot(b, "phone_0_기본탭", 390, 844, "tab=home")

    def more(pg):
        pg.mouse.click(390 - 28, 844 - 43)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_8_설정.png")
        pg.mouse.wheel(0, 500)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_8_설정2.png")

    shot(b, "phone_0_설정", 390, 844, "tab=home", after=more)

    def weather(pg):
        pg.mouse.click(160, 122)
        time.sleep(3)
        pg.screenshot(path=f"{OUT}/phone_9_날씨.png")

    shot(b, "phone_0_홈", 390, 844, "tab=home", after=weather)
    shot(b, "phone_9_넘김중간", 390, 844, "tab=cal&flip=1")
    def more_en(pg):
        pg.mouse.click(390 - 28, 844 - 43)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_e_영어_설정.png")
        pg.mouse.wheel(0, 500)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_e_영어_설정2.png")

    shot(b, "phone_e_영어_홈", 390, 844, "all=1&tab=home&lang=en", after=more_en)
    shot(b, "phone_e_영어_메모", 390, 844, "all=1&tab=memo&lang=en")
    shot(b, "phone_e_영어_할일", 390, 844, "all=1&tab=todo&lang=en")
    shot(b, "phone_e_영어_일정", 390, 844, "all=1&tab=cal&lang=en")
    shot(b, "phone_e_영어_보관함", 390, 844, "all=1&tab=keep&lang=en")
    shot(b, "phone_e_영어_기념일", 390, 844, "all=1&tab=dday&lang=en")
    shot(b, "phone_e_영어_알람", 390, 844, "all=1&tab=alarm&lang=en")
    pg = b.new_page(viewport={"width": 390, "height": 844})
    pg.goto(f"{URL}?all=1&tab=memo&lang=en", wait_until="networkidle", timeout=90000)
    time.sleep(4)
    pg.mouse.click(150, 640)  # 내용을 만지면 탭이 줄어든다
    time.sleep(1.5)
    pg.screenshot(path=f"{OUT}/phone_e_영어_접힘.png")
    pg.close()
    shot(b, "phone_f_가죽_홈", 390, 844, "all=1&tab=home&skin=leather")
    shot(b, "phone_f_가죽_메모", 390, 844, "all=1&tab=memo&skin=leather")
    shot(b, "phone_f_가죽_할일", 390, 844, "all=1&tab=todo&skin=leather")
    shot(b, "phone_f_가죽_일정", 390, 844, "all=1&tab=cal&skin=leather")
    shot(b, "phone_f_가죽_보관함", 390, 844, "all=1&tab=keep&skin=leather")
    shot(b, "phone_f_가죽_기념일", 390, 844, "all=1&tab=dday&skin=leather")
    shot(b, "phone_f_가죽_알람", 390, 844, "all=1&tab=alarm&skin=leather")
    pg = b.new_page(viewport={"width": 390, "height": 844})
    pg.goto(f"{URL}?tab=memo&skin=leather", wait_until="networkidle", timeout=90000)
    time.sleep(4)
    pg.mouse.click(150, 640)  # 내용을 만지면 탭이 줄어든다
    time.sleep(1.5)
    pg.screenshot(path=f"{OUT}/phone_f_가죽_접힘.png")
    pg.close()
    shot(b, "tablet_f_가죽", 1180, 820, "all=1&tab=home&skin=leather")
    def diary(pg):
        pg.mouse.click(170, 150)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_g_일기창.png")
        pg.keyboard.type("아침에 송도 센트럴파크를 한 바퀴 걸었다. 바람이 차가웠지만 하늘이 맑아서 기분이 좋았다.", delay=5)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_g_일기쓰는중.png")

    shot(b, "phone_g_일기", 390, 844, "all=1&tab=diary", after=diary)
    shot(b, "phone_g_일기_가죽", 390, 844, "all=1&tab=diary&skin=leather")
    shot(b, "phone_g_일기_영어", 390, 844, "all=1&tab=diary&lang=en")
    shot(b, "phone_h_파랑_홈", 390, 844, "all=1&tab=home&skin=sky")
    shot(b, "phone_h_파랑_메모", 390, 844, "all=1&tab=memo&skin=sky")
    shot(b, "phone_h_파랑_일정", 390, 844, "all=1&tab=cal&skin=sky")
    shot(b, "phone_h_파랑_일기", 390, 844, "all=1&tab=diary&skin=sky")
    pg = b.new_page(viewport={"width": 390, "height": 844})
    pg.goto(f"{URL}?tab=memo&skin=sky", wait_until="networkidle", timeout=90000)
    time.sleep(4)
    pg.mouse.click(150, 640)  # 내용을 만지면 탭이 줄어든다
    time.sleep(1.5)
    pg.screenshot(path=f"{OUT}/phone_h_파랑_접힘.png")
    pg.close()

    shot(b, "phone_j_초록_메모", 390, 844, "all=1&tab=memo&skin=green")
    shot(b, "phone_j_초록_홈", 390, 844, "all=1&tab=home&skin=green")
    shot(b, "phone_j_초록_일정", 390, 844, "all=1&tab=cal&skin=green")
    shot(b, "phone_j_초록_보관함", 390, 844, "all=1&tab=keep&skin=green")
    shot(b, "phone_j_초록_일기", 390, 844, "all=1&tab=diary&skin=green")

    shot(b, "phone_k_노트_메모", 390, 844, "all=1&tab=memo&skin=note")
    shot(b, "phone_k_노트_홈", 390, 844, "all=1&tab=home&skin=note")
    shot(b, "phone_k_노트_일정", 390, 844, "all=1&tab=cal&skin=note")
    shot(b, "phone_k_노트_보관함", 390, 844, "all=1&tab=keep&skin=note")
    shot(b, "phone_k_노트_알람", 390, 844, "all=1&tab=alarm&skin=note")
    def shop(pg):
        for w in ["우유 2개", "달걀 한 판", "대파", "두부"]:
            pg.mouse.click(150, 113)
            pg.keyboard.type(w, delay=5)
            pg.keyboard.press("Enter")
            time.sleep(0.6)
        pg.mouse.click(120, 222)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_m_살것_적은뒤.png")

    shot(b, "phone_m_살것", 390, 844, "all=1&tab=shop", after=shop)

    def money(pg):
        for w in ["점심 8000", "커피 4500", "마트 32,400", "택시 1만"]:
            pg.mouse.click(150, 113)
            pg.keyboard.type(w, delay=5)
            pg.keyboard.press("Enter")
            time.sleep(0.6)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_m_가계부_적은뒤.png")
        pg.mouse.wheel(0, 500)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_m_가계부_아래.png")

    shot(b, "phone_m_가계부", 390, 844, "all=1&tab=money", after=money)
    shot(b, "phone_m_가계부_예산", 390, 844, "all=1&tab=money&demo=budget")
    shot(b, "phone_m_가계부_예산창", 390, 844, "all=1&tab=money&demo=moneyset")
    def catsheet(pg):
        pg.mouse.wheel(0, 300)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_m_가계부_설정2.png")
        pg.mouse.wheel(0, -300)
        time.sleep(1)
        pg.mouse.click(120, 262)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_m_가계부_분류고치기.png")

    shot(b, "phone_m_가계부_설정", 390, 844, "all=1&tab=money&demo=moneyset", after=catsheet)
    shot(b, "phone_m_가계부_고정", 390, 844, "all=1&tab=money&demo=fixed")
    shot(b, "phone_m_가계부_고치기", 390, 844, "all=1&tab=money&demo=moneyedit")
    shot(b, "phone_m_가계부_영어", 390, 844, "all=1&tab=money&lang=en", after=None)
    shot(b, "phone_m_살것_가죽", 390, 844, "all=1&tab=shop&skin=leather")
    shot(b, "phone_m_홈_전체탭", 390, 844, "all=1&tab=home")

    def place(pg):
        pg.mouse.click(390 - 28, 844 - 43)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_n_설정_놓는곳.png")
        pg.mouse.wheel(0, 260)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_n_설정_놓는곳2.png")

    shot(b, "phone_n_홈아이콘", 390, 844, "tab=home&icons=shop,money,dday,alarm,diary", after=place)
    shot(b, "phone_n_아이콘으로_연_가계부", 390, 844, "tab=home&icons=shop,money,dday&demo=money")
    shot(b, "phone_n_홈아이콘_가죽_영어", 390, 844, "tab=home&icons=shop,money,dday,alarm,diary&skin=leather&lang=en")

    def unlock(pg):
        for xy in [(95, 470), (195, 470), (295, 470), (95, 532)]:
            pg.mouse.click(*xy)
            time.sleep(0.3)
        time.sleep(1.5)
        pg.screenshot(path=f"{OUT}/phone_p_전체잠금_푼뒤.png")

    shot(b, "phone_p_전체잠금", 390, 844, "tab=home&pin=1234&lock=all", after=unlock)
    shot(b, "phone_p_일기잠금", 390, 844, "all=1&tab=diary&pin=1234&lock=diary,money")
    shot(b, "phone_p_일기잠금_홈", 390, 844, "all=1&tab=home&pin=1234&lock=diary,money,memo")

    def lockset(pg):
        pg.mouse.click(390 - 28, 844 - 43)
        time.sleep(2)
        pg.mouse.wheel(0, 700)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_p_설정_잠금.png")

    shot(b, "phone_p_설정_잠금전", 390, 844, "tab=home&pin=1234&lock=diary&icons=diary", after=None)
    shot(b, "phone_p_설정_잠금0", 390, 844, "tab=home", after=lockset)

    for i in range(4):
        shot(b, f"phone_r_명함_{i}", 390, 844, f"all=1&tab=card&card={i}")
        shot(b, f"phone_r_명함로고_{i}", 390, 844, f"all=1&tab=card&card={i}&logo=1")
    shot(b, "phone_r_명함_빈", 390, 844, "all=1&tab=card")
    # 날씨는 한국에서만: 한국 설정 · 미국 설정 · 한국 설정인데 해외에 있을 때
    shot(b, "phone_t_날씨_한국", 390, 844, "tab=home")
    shot(b, "phone_t_날씨_미국", 390, 844, "tab=home", locale="en-US", tz="America/New_York")
    shot(b, "phone_t_날씨_한국폰_해외", 390, 844, "tab=home", tz="America/Los_Angeles")
    shot(b, "phone_t_날씨_일본", 390, 844, "tab=home", locale="ja-JP", tz="Asia/Tokyo")
    # 홈 새 배치 · 접는 폰 폭 · 여러 달 달력 · 음성 안내
    shot(b, "phone_u_홈_아이콘", 390, 844, "tab=home&icons=shop,dday,alarm,card,diary,money")
    shot(b, "phone_u_홈_긴", 390, 1500, "tab=home&icons=shop,dday,alarm,card,diary,money")
    shot(b, "phone_u_홈_긴_가죽", 390, 1500, "tab=home&skin=leather")
    shot(b, "phone_u_홈_폴드", 344, 882, "tab=home&icons=shop,dday,alarm,card,diary")
    shot(b, "phone_u_달력창", 390, 844, "tab=home&demo=months")
    shot(b, "phone_u_달력창_영어", 390, 844, "tab=home&demo=months&lang=en")
    shot(b, "phone_u_음성설정", 390, 844, "tab=home&demo=voice&voice=1")
    shot(b, "phone_w_메모쪽지", 390, 844, "tab=memo")
    shot(b, "tab_w_메모쪽지", 820, 1100, "tab=memo")
    shot(b, "phone_w_메모쪽지_노트", 390, 844, "tab=memo&skin=note")
    shot(b, "phone_w_메모쪽지_가죽", 390, 844, "tab=memo&skin=leather")
    shot(b, "phone_w_메모쪽지_폴드", 344, 882, "tab=memo")
    shot(b, "phone_v_나누기", 390, 844, "tab=cal&demo=split")
    shot(b, "phone_v_나누기_빈", 390, 844, "tab=cal&demo=split0")
    shot(b, "phone_v_일정", 390, 844, "tab=cal")
    shot(b, "phone_v_홈_노트", 390, 1100, "tab=home&skin=note")
    shot(b, "phone_x_기본글자_홈", 390, 844, "tab=home")
    shot(b, "phone_x_기본글자_메모", 390, 844, "tab=memo")
    shot(b, "phone_x_기본글자_입출금", 390, 844, "all=1&tab=money")
    shot(b, "phone_y_설정", 390, 1500, "tab=home&demo=more&icons=shop,money,card,dday,alarm")
    shot(b, "phone_y_설정_노트", 390, 1500, "tab=home&demo=more&skin=note&icons=shop,money")
    shot(b, "phone_y_설정_영어", 390, 1500, "tab=home&demo=more&lang=en")
    shot(b, "phone_y_설정_폴드", 344, 1400, "tab=home&demo=more")
    shot(b, "phone_z_노트_홈", 390, 1100, "tab=home&skin=note&icons=shop,money,card,dday,alarm")
    shot(b, "phone_z_노트_메모", 390, 844, "tab=memo&skin=note")
    shot(b, "phone_z_노트_일정", 390, 844, "tab=cal&skin=note")
    shot(b, "phone_z_노트_폴드", 344, 882, "tab=home&skin=note")
    shot(b, "phone_z_기본_홈", 390, 1100, "tab=home")
    shot(b, "phone_s_알림설정", 390, 844, "all=1&tab=home&demo=notes")
    shot(b, "phone_s_알림설정_영어", 390, 844, "all=1&tab=home&demo=notes&lang=en")
    shot(b, "phone_r_명함_영어", 390, 844, "all=1&tab=card&card=1&lang=en")
    shot(b, "phone_r_가계부_달러", 390, 844, "all=1&tab=money&cur=USD&lang=en", after=None)
    shot(b, "phone_r_가계부_유로", 390, 844, "all=1&tab=money&cur=EUR&lang=en", after=None)

    def usd(pg):
        for w in ["lunch 12.50", "coffee 4.5", "rent 1,200"]:
            pg.mouse.click(150, 113)
            pg.keyboard.type(w, delay=5)
            pg.keyboard.press("Enter")
            time.sleep(0.6)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_r_가계부_달러_적은뒤.png")

    shot(b, "phone_r_가계부_달러0", 390, 844, "all=1&tab=money&cur=USD&lang=en", after=usd)

    def eur(pg):
        for w in ["lunch 12,50", "taxi 1.234,5"]:
            pg.mouse.click(150, 113)
            pg.keyboard.type(w, delay=5)
            pg.keyboard.press("Enter")
            time.sleep(0.6)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_r_가계부_유로_적은뒤.png")

    shot(b, "phone_r_가계부_유로0", 390, 844, "all=1&tab=money&cur=EUR&lang=en", after=eur)

    def themes(pg):
        pg.mouse.click(390 - 28, 844 - 43)
        time.sleep(2)
        pg.mouse.wheel(0, 500)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_i_설정_테마줄.png")

    shot(b, "phone_i_테마창", 390, 844, "tab=home&demo=skins")
    shot(b, "phone_i_설정", 390, 844, "tab=home", after=themes)
    shot(b, "phone_b_큰글자_홈", 390, 844, "all=1&tab=home&font=1.4")
    shot(b, "small_b_큰글자_메모", 360, 640, "all=1&tab=memo&font=1.56")

    def lunar(pg):
        pg.mouse.click(180, 117)
        time.sleep(2)
        pg.mouse.click(160, 844 - 250)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_c_기념일창.png")

    shot(b, "phone_c_기념일", 390, 844, "all=1&tab=dday", after=lunar)

    def draw(pg):
        # 필기 화면에서 몇 획 긋고 완료 → 메모 탭에 붙은 모습
        for (x0, y0, pts) in ((70, 260, [(40, -60), (80, 30), (120, -50), (160, 20)]), (90, 420, [(60, 0), (130, 10), (200, -6)]), (120, 520, [(30, 40), (70, -10), (110, 45)])):
            pg.mouse.move(x0, y0)
            pg.mouse.down()
            for dx, dy in pts:
                pg.mouse.move(x0 + dx, y0 + dy, steps=6)
            pg.mouse.up()
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_a_필기중.png")
        pg.mouse.click(390 - 40, 26)
        time.sleep(4)
        pg.screenshot(path=f"{OUT}/phone_a_필기후_메모.png")
        pg.mouse.click(200, 415)
        time.sleep(2)
        pg.screenshot(path=f"{OUT}/phone_a_필기메모창.png")

    shot(b, "phone_a_필기", 390, 844, "tab=home&demo=draw", after=draw)
    try:
        ctx = b.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="ko-KR", timezone_id="Asia/Seoul")
        pg = ctx.new_page()
        pg.goto(f"{URL}?all=1&tab=memo", wait_until="networkidle", timeout=90000)
        time.sleep(9)
        pg.screenshot(path=f"{OUT}/phone_d_탭숨김.png")
        pg.mouse.click(390 - 12, 400)
        time.sleep(1)
        pg.screenshot(path=f"{OUT}/phone_d_탭다시나옴.png")
        pg.mouse.click(390 - 28, 96 + 50 + 82 * 2 + 38)
        time.sleep(1.5)
        pg.screenshot(path=f"{OUT}/phone_d_탭누른뒤.png")
        time.sleep(3)
        pg.screenshot(path=f"{OUT}/phone_d_다시숨음.png")
        ctx.close()
    except Exception as e:
        log.append(f"[탭숨김] 오류: {e}")
    b.close()
open(f"{OUT}/log.txt", "w", encoding="utf-8").write("\n".join(log))
print("\n".join(log))
