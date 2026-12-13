"""자동 제작 때 안드로이드 설정을 맞춘다: 인터넷 권한, 앱 이름, 고정 서명."""
import os
import re
import sys

path = "android/app/src/main/AndroidManifest.xml"
label = sys.argv[1] if len(sys.argv) > 1 else "아임노트"
s = open(path, encoding="utf-8").read()
if "android.permission.INTERNET" not in s:
    s = s.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
# 말로 적기: 마이크 권한 + 음성 인식 서비스 조회
if "android.permission.RECORD_AUDIO" not in s:
    s = s.replace("<application", '<uses-permission android:name="android.permission.RECORD_AUDIO"/>\n    <application', 1)
if "android.speech.RecognitionService" not in s:
    q = '\n        <intent>\n            <action android:name="android.speech.RecognitionService" />\n        </intent>'
    if "<queries>" in s:
        s = s.replace("<queries>", "<queries>" + q, 1)
    else:
        s = s.replace("</manifest>", "    <queries>" + q + "\n    </queries>\n</manifest>", 1)
# 음성 안내: 읽어 주기(TTS) 서비스 조회
if "android.intent.action.TTS_SERVICE" not in s:
    q = '\n        <intent>\n            <action android:name="android.intent.action.TTS_SERVICE" />\n        </intent>'
    if "<queries>" in s:
        s = s.replace("<queries>", "<queries>" + q, 1)
    else:
        s = s.replace("</manifest>", "    <queries>" + q + "\n    </queries>\n</manifest>", 1)
# 백업 보내기: 드라이브·MYBOX·카톡이 깔렸는지 알아보려면 이름을 적어 둬야 함 (안드로이드 11부터)
for pkg in ("com.google.android.apps.docs", "com.nhn.android.ndrive", "com.kakao.talk"):
    if f'android:name="{pkg}"' not in s:
        q = f'\n        <package android:name="{pkg}" />'
        if "<queries>" in s:
            s = s.replace("<queries>", "<queries>" + q, 1)
        else:
            s = s.replace("</manifest>", "    <queries>" + q + "\n    </queries>\n</manifest>", 1)
s = re.sub(r'android:label="[^"]*"', f'android:label="{label}"', s, count=1)
# 알림(flutter_local_notifications) · 시계 앱 알람: 권한·받개
for perm in ("POST_NOTIFICATIONS", "RECEIVE_BOOT_COMPLETED"):
    if f"android.permission.{perm}" not in s:
        s = s.replace("<application", f'<uses-permission android:name="android.permission.{perm}"/>\n    <application', 1)
# 사진첩 저장(gal): 안드로이드 9 이하만 쓰기 권한 필요
if "WRITE_EXTERNAL_STORAGE" not in s:
    s = s.replace("<application", '<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>\n    <application', 1)
if "requestLegacyExternalStorage" not in s:
    s = s.replace("<application", '<application android:requestLegacyExternalStorage="true"', 1)
if "com.android.alarm.permission.SET_ALARM" not in s:
    s = s.replace("<application", '<uses-permission android:name="com.android.alarm.permission.SET_ALARM"/>\n    <application', 1)
if "ScheduledNotificationReceiver" not in s:
    rec = """
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
"""
    s = s.replace("</application>", rec + "    </application>", 1)
if "android.intent.action.SET_ALARM" not in s and "<queries>" in s:
    s = s.replace("<queries>", """<queries>
        <intent>
            <action android:name="android.intent.action.SET_ALARM" />
        </intent>""", 1)
# 즐겨찾기: 사이트 주소를 브라우저로 열기 (url_launcher)
if '<data android:scheme="https"' not in s and "<queries>" in s:
    s = s.replace("<queries>", """<queries>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="http" />
        </intent>""", 1)
# 안드로이드 자체 백업(대표님 12-01): 앱 자료(설정·적은 것·사진·폰 자동 백업)를 구글 계정 드라이브에 알아서 올려 두고,
# 새 폰·다시 설치 때 되살린다. 기본값이 켜짐이지만 꺼지지 않게 분명히 적어 둔다.
if "android:allowBackup" not in s:
    s = s.replace("<application", '<application\n        android:allowBackup="true"', 1)
open(path, "w", encoding="utf-8").write(s)

# 알림 부품이 요구하는 desugaring
import glob
for g in glob.glob("android/app/build.gradle*"):
    t = open(g, encoding="utf-8").read()
    kts = g.endswith(".kts")
    if "CoreLibraryDesugaring" not in t and "coreLibraryDesugaring" not in t:
        flag = "        isCoreLibraryDesugaringEnabled = true\n" if kts else "        coreLibraryDesugaringEnabled true\n"
        if "compileOptions {" in t:
            t = t.replace("compileOptions {\n", "compileOptions {\n" + flag, 1)
        else:
            t = t.replace("android {\n", "android {\n    compileOptions {\n" + flag + "    }\n", 1)
        dep = 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")' if kts else "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'"
        if re.search(r"^dependencies \{", t, re.M):
            t = re.sub(r"^dependencies \{", "dependencies {\n    " + dep, t, count=1, flags=re.M)
        else:
            t += "\ndependencies {\n    " + dep + "\n}\n"
        open(g, "w", encoding="utf-8").write(t)

# 지문 잠금(local_auth)은 안드로이드 6(23) 이상 — 대표님 12-06
for g in glob.glob("android/app/build.gradle*"):
    t = open(g, encoding="utf-8").read()
    t2 = t.replace("minSdk = flutter.minSdkVersion", "minSdk = maxOf(23, flutter.minSdkVersion)").replace("minSdkVersion flutter.minSdkVersion", "minSdkVersion Math.max(23, flutter.minSdkVersion)")
    if t2 != t:
        open(g, "w", encoding="utf-8").write(t2)

# 출시용 만들 때 린트 검사 끄기 (부품의 린트 도구가 깨져 제작이 멈춤 — 멍냥캐슬과 같은 조치)
for gp, line in (("android/app/build.gradle.kts", "    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n"),
                 ("android/app/build.gradle", "    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n")):
    if os.path.exists(gp):
        g = open(gp, encoding="utf-8").read()
        if "checkReleaseBuilds" not in g:
            g = g.replace("android {\n", "android {\n" + line, 1)
            open(gp, "w", encoding="utf-8").write(g)

# 고정 서명: android/app/upload.jks 가 있으면 그 키로 (비밀번호는 KEY_PASS 환경 변수)
kts = "android/app/build.gradle.kts"
if os.path.exists(kts):
    g = open(kts, encoding="utf-8").read()
    if 'create("upload")' not in g:
        g = g.replace("    buildTypes {", """    signingConfigs {
        create("upload") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("KEY_PASS")
            keyAlias = "daykok"
            keyPassword = System.getenv("KEY_PASS")
        }
    }

    buildTypes {""", 1)
        g = g.replace('signingConfig = signingConfigs.getByName("debug")',
                      'signingConfig = if (file("upload.jks").exists()) signingConfigs.getByName("upload") else signingConfigs.getByName("debug")', 1)
        open(kts, "w", encoding="utf-8").write(g)
grv = "android/app/build.gradle"
if os.path.exists(grv):
    g = open(grv, encoding="utf-8").read()
    if "upload.jks" not in g:
        g = g.replace("    buildTypes {", """    signingConfigs {
        upload {
            storeFile file("upload.jks")
            storePassword System.getenv("KEY_PASS")
            keyAlias "daykok"
            keyPassword System.getenv("KEY_PASS")
        }
    }

    buildTypes {""", 1)
        g = g.replace("signingConfig signingConfigs.debug", 'signingConfig file("upload.jks").exists() ? signingConfigs.upload : signingConfigs.debug', 1)
        open(grv, "w", encoding="utf-8").write(g)
# 아임노트 전용 폴더(대표님 12-03): MainActivity 를 tool/native/MainActivity.kt 로 바꾼다 (패키지 이름은 만든 그대로)
for root, _, files in os.walk("android/app/src/main"):
    for f in files:
        if f == "MainActivity.kt":
            mp = os.path.join(root, f)
            old = open(mp, encoding="utf-8").read()
            m = re.search(r"^package\s+([\w.]+)", old, re.M)
            pkg = m.group(1) if m else "kr.designfeel.daykok"
            src = open("tool/native/MainActivity.kt", encoding="utf-8").read().replace("__PKG__", pkg)
            open(mp, "w", encoding="utf-8").write(src)
print("안드로이드 설정 완료")
