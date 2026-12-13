// 아임노트 자료 — 지금은 이 기기 안에만 저장한다 (PC·휴대폰 맞추기는 다음 단계)
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'att.dart';
import 'cur.dart';
import 'l10n.dart';
import 'lunar.dart';
import 'skin.dart';

export 'cur.dart';
export 'l10n.dart';

// ── 날짜 도우미
const kWeek = ["월", "화", "수", "목", "금", "토", "일"]; // 보여 줄 때는 wk()·t() 로 바꿔 쓴다
String two(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
DateTime parseYmd(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String wk(DateTime d) => tr(kWeek[d.weekday - 1]);
String hm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 오늘·어제·내일, 아니면 「11월 27일」 (해가 다르면 해도)
String dayLabel(DateTime d, DateTime now) {
  final diff = dayOnly(d).difference(dayOnly(now)).inDays;
  if (diff == 0) return tr('오늘');
  if (diff == -1) return tr('어제');
  if (diff == 1) return tr('내일');
  return d.year == now.year ? tr('{0}월 {1}일', [d.month, d.day]) : tr('{0}년 {1}월 {2}일', [d.year, d.month, d.day]);
}

/// 한글이 낱말 중간에서 줄바꿈되지 않게 (낱말 안 글자 사이에 「붙임표」를 넣음). 화면에 보여 줄 때만 쓴다.
/// 주소·키처럼 아주 긴 낱말은 그대로 둔다 (칸을 넘치지 않게).
String ka(String s) => !isKo
    ? s
    : s.replaceAllMapped(RegExp(r'\S+'), (m) {
      final w = m[0]!;
      final r = w.runes.toList();
      if (r.length < 2 || r.length > 16) return w;
      return r.map(String.fromCharCode).join('\u2060');
    });

/// 첫 줄
String firstLine(String s) {
  final t = s.trim();
  final i = t.indexOf('\n');
  return i < 0 ? t : t.substring(0, i).trim();
}

/// 첫 줄 뺀 나머지
String restLines(String s) {
  final t = s.trim();
  final i = t.indexOf('\n');
  return i < 0 ? '' : t.substring(i + 1).trim();
}

// ── 자료 모양
class Memo {
  String id;
  String text;
  int at; // 적은 때
  bool pin;
  List<String> atts; // 붙인 사진·필기 이름 (파일은 따로 보관)
  String font; // 꾸미기: 글꼴 id ('' 기본, deco.dart)
  int ink; // 꾸미기: 글자색 번호 (0 기본)
  String name; // 노트 제목 (대표님 12-12: 글로 쓰는 노트)
  String bg; // 노트 배경 「무늬|색값」 ('' 기본)
  List<Map<String, dynamic>> stk; // 글 위에 얹은 스티커
  List? rich; // 글자마다 모양 (rich.dart, null = 모두 기본)
  int ord; // 끌어서 바꾼 자리 (0 = 적은 때 순서) — 대표님 12-13 밤
  Memo({required this.id, required this.text, required this.at, this.pin = false, List<String>? atts, this.font = '', this.ink = 0, this.name = '', this.bg = '', List<Map<String, dynamic>>? stk, this.rich, this.ord = 0})
      : atts = atts ?? [],
        stk = stk ?? [];

  /// 목록에 보일 첫 줄 (글이 없으면 붙인 것으로 알려 줌)
  String get title => name.isNotEmpty ? name : firstLine(text).isNotEmpty ? firstLine(text) : (atts.isEmpty ? '' : (atts.every((a) => a.startsWith('d')) ? tr('필기 메모') : tr('사진 메모')));
  DateTime get time => DateTime.fromMillisecondsSinceEpoch(at);
  int get key => ord != 0 ? ord : at; // 목록 순서 (큰 것이 위)
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'at': at, 'pin': pin, if (ord != 0) 'ord': ord, if (atts.isNotEmpty) 'atts': atts, if (font.isNotEmpty) 'font': font, if (ink != 0) 'ink': ink, if (name.isNotEmpty) 'name': name, if (bg.isNotEmpty) 'bg': bg, if (stk.isNotEmpty) 'stk': stk, if (rich != null) 'rich': rich};
  static Memo from(Map<String, dynamic> j) => Memo(
      id: '${j['id']}',
      text: '${j['text'] ?? ''}',
      at: (j['at'] as num?)?.toInt() ?? 0,
      pin: j['pin'] == true,
      atts: [for (final a in (j['atts'] as List? ?? const [])) '$a'],
      font: '${j['font'] ?? ''}',
      ink: (j['ink'] as num?)?.toInt() ?? 0,
      name: '${j['name'] ?? ''}',
      bg: '${j['bg'] ?? ''}',
      stk: [for (final e in (j['stk'] as List? ?? const [])) if (e is Map) Map<String, dynamic>.from(e)],
      rich: j['rich'] as List?,
      ord: (j['ord'] as num?)?.toInt() ?? 0);
}

/// 일기: 하루에 한 편
class Diary {
  String id;
  String day; // 2026-11-29
  String text;
  int mood; // 0 없음 · 1 아주 좋음 … 5 힘듦 · 6 설렘 · 7 피곤 · 8 화남 (diary.dart kMoods)
  int at;
  List<String> atts;
  String font; // 꾸미기: 글꼴 id ('' 기본)
  int ink; // 꾸미기: 글자색 번호 (0 기본)
  Diary({required this.id, required this.day, required this.text, this.mood = 0, required this.at, List<String>? atts, this.font = '', this.ink = 0}) : atts = atts ?? [];
  Map<String, dynamic> toJson() => {'id': id, 'day': day, 'text': text, 'mood': mood, 'at': at, if (atts.isNotEmpty) 'atts': atts, if (font.isNotEmpty) 'font': font, if (ink != 0) 'ink': ink};
  static Diary from(Map<String, dynamic> j) => Diary(
      id: '${j['id']}', day: '${j['day'] ?? ''}', text: '${j['text'] ?? ''}', mood: (j['mood'] as num?)?.toInt() ?? 0, at: (j['at'] as num?)?.toInt() ?? 0, atts: [for (final a in (j['atts'] as List? ?? const [])) '$a'], font: '${j['font'] ?? ''}', ink: (j['ink'] as num?)?.toInt() ?? 0);
}

/// 내 명함
class MyCard {
  String name;
  String title;
  String company;
  String phone;
  String email;
  String addr;
  List<String> links; // 홈페이지·SNS 주소
  int look; // 디자인 번호
  String logo; // 로고 그림 (붙임 이름, 없으면 빈 글)
  MyCard({this.name = '', this.title = '', this.company = '', this.phone = '', this.email = '', this.addr = '', List<String>? links, this.look = 0, this.logo = ''}) : links = links ?? [];
  Map<String, dynamic> toJson() => {'name': name, 'title': title, 'company': company, 'phone': phone, 'email': email, 'addr': addr, 'links': links, 'look': look, 'logo': logo};
  static MyCard from(Map<String, dynamic> j) => MyCard(
      name: '${j['name'] ?? ''}',
      title: '${j['title'] ?? ''}',
      company: '${j['company'] ?? ''}',
      phone: '${j['phone'] ?? ''}',
      email: '${j['email'] ?? ''}',
      addr: '${j['addr'] ?? ''}',
      links: [for (final l in (j['links'] as List? ?? const [])) '$l'],
      look: (j['look'] as num?)?.toInt() ?? 0,
      logo: '${j['logo'] ?? ''}');
}

/// 장보기 한 줄
class Shop {
  String id;
  String text;
  bool done;
  int at;
  Shop({required this.id, required this.text, this.done = false, required this.at});
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done, 'at': at};
  static Shop from(Map<String, dynamic> j) => Shop(id: '${j['id']}', text: '${j['text'] ?? ''}', done: j['done'] == true, at: (j['at'] as num?)?.toInt() ?? 0);
}

/// 가계부 한 줄
class Money {
  String id;
  String day; // 2026-11-29
  int amount;
  bool income; // 들어온 돈
  String cat; // 분류 (한국어 이름)
  String memo;
  int at;
  String pay; // 결제 수단 (카드·현금·계좌, 없으면 빈칸)
  String fx; // 고정 지출에서 자동으로 들어온 것이면 그 고정 지출 id
  Money({required this.id, required this.day, required this.amount, required this.income, required this.cat, required this.memo, required this.at, this.pay = '', this.fx = ''});
  Map<String, dynamic> toJson() => {'id': id, 'day': day, 'amount': amount, 'income': income, 'cat': cat, 'memo': memo, 'at': at, if (pay.isNotEmpty) 'pay': pay, if (fx.isNotEmpty) 'fx': fx};
  static Money from(Map<String, dynamic> j) => Money(
      id: '${j['id']}',
      day: '${j['day'] ?? ''}',
      amount: (j['amount'] as num?)?.toInt() ?? 0,
      income: j['income'] == true,
      cat: '${j['cat'] ?? '기타'}',
      memo: '${j['memo'] ?? ''}',
      at: (j['at'] as num?)?.toInt() ?? 0,
      pay: '${j['pay'] ?? ''}',
      fx: '${j['fx'] ?? ''}');
}

/// 고정 지출·수입: 매달 정한 날에 가계부에 자동으로 들어간다
class Fixed {
  String id;
  String memo;
  int amount;
  bool income;
  String cat;
  String pay;
  int day; // 1~31 (그 달에 없는 날이면 말일)
  Fixed({required this.id, required this.memo, required this.amount, this.income = false, required this.cat, this.pay = '', this.day = 1});
  Map<String, dynamic> toJson() => {'id': id, 'memo': memo, 'amount': amount, 'income': income, 'cat': cat, 'pay': pay, 'day': day};
  static Fixed from(Map<String, dynamic> j) => Fixed(
      id: '${j['id']}', memo: '${j['memo'] ?? ''}', amount: (j['amount'] as num?)?.toInt() ?? 0, income: j['income'] == true, cat: '${j['cat'] ?? '기타'}', pay: '${j['pay'] ?? ''}', day: (j['day'] as num?)?.toInt() ?? 1);
}

class Todo {
  String id;
  String text;
  bool done;
  int at;
  int doneAt;
  String day; // 할 날 2026-12-13 ('' = 날짜 없음) — 대표님 12-13: 할 일도 달력과 이어짐
  Todo({required this.id, required this.text, required this.at, this.done = false, this.doneAt = 0, this.day = ''});
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done, 'at': at, 'doneAt': doneAt, if (day.isNotEmpty) 'day': day};
  static Todo from(Map<String, dynamic> j) => Todo(
      id: '${j['id']}',
      text: '${j['text'] ?? ''}',
      at: (j['at'] as num?)?.toInt() ?? 0,
      done: j['done'] == true,
      day: '${j['day'] ?? ''}',
      doneAt: (j['doneAt'] as num?)?.toInt() ?? 0);
}

class Plan {
  String id;
  String title;
  String day; // 2026-11-29
  String time; // 14:30, 없으면 빈 글
  Plan({required this.id, required this.title, required this.day, this.time = ''});
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'day': day, 'time': time};
  static Plan from(Map<String, dynamic> j) =>
      Plan(id: '${j['id']}', title: '${j['title'] ?? ''}', day: '${j['day'] ?? ''}', time: '${j['time'] ?? ''}');
}

class Keep {
  String id;
  String title;
  String body;
  int at;
  Keep({required this.id, required this.title, required this.body, required this.at});
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'at': at};
  static Keep from(Map<String, dynamic> j) =>
      Keep(id: '${j['id']}', title: '${j['title'] ?? ''}', body: '${j['body'] ?? ''}', at: (j['at'] as num?)?.toInt() ?? 0);
}

/// 날짜 글에서 월·일만 (음력 2월 30일처럼 달력에 없는 날도 그대로 읽어야 해서 따로 둔다)
(int, int) mdOf(String day) {
  final p = day.split('-');
  return (p.length < 3 ? 1 : int.tryParse(p[1]) ?? 1, p.length < 3 ? 1 : int.tryParse(p[2]) ?? 1);
}

/// 기념일: 매년 돌아오는 날(생일 등) 또는 한 번뿐인 날(디데이)
class Anniv {
  String id;
  String title;
  String day; // 2026-12-25 (매년이면 해는 처음 정한 해)
  bool yearly;
  bool lunar; // 음력으로 지내는 날 (day 의 월·일이 음력, 매년 돌아옴)
  Anniv({required this.id, required this.title, required this.day, this.yearly = true, this.lunar = false});
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'day': day, 'yearly': yearly, if (lunar) 'lunar': true};
  static Anniv from(Map<String, dynamic> j) =>
      Anniv(id: '${j['id']}', title: '${j['title'] ?? ''}', day: '${j['day'] ?? ''}', yearly: j['yearly'] != false, lunar: j['lunar'] == true);

  DateTime get date => parseYmd(day);

  /// 다음에 돌아오는 날 (한 번뿐인 날은 그 날 그대로)
  DateTime next(DateTime now) {
    final d = date;
    final t = dayOnly(now);
    if (lunar) {
      for (final y in [t.year - 1, t.year, t.year + 1]) {
        final s = lunarToSolar(y, mdOf(day).$1, mdOf(day).$2);
        if (s != null && !s.isBefore(t)) return s;
      }
    }
    if (!yearly) return d;
    var n = DateTime(t.year, d.month, d.day);
    if (n.isBefore(t)) n = DateTime(t.year + 1, d.month, d.day);
    return n;
  }

  /// 남은 날 수 (0 = 오늘, 음수 = 지남)
  int left(DateTime now) => dayOnly(next(now)).difference(dayOnly(now)).inDays;

  bool on(DateTime d) {
    if (lunar) {
      for (final y in [d.year - 1, d.year]) {
        final s = lunarToSolar(y, mdOf(day).$1, mdOf(day).$2);
        if (s != null && ymd(s) == ymd(d)) return true;
      }
      return false;
    }
    return yearly ? (date.month == d.month && date.day == d.day) : day == ymd(d);
  }
}

/// 「D-12」「오늘」「D+3」
String dLabel(int left) => left == 0 ? tr('오늘') : (left > 0 ? 'D-$left' : 'D+${-left}');

/// 알람: 요일(1=월 … 7=일)이 비어 있으면 매일
class Alarm {
  String id;
  int hour;
  int min;
  String label;
  List<int> days;
  bool on;
  Alarm({required this.id, required this.hour, required this.min, this.label = '', List<int>? days, this.on = true}) : days = days ?? [];
  Map<String, dynamic> toJson() => {'id': id, 'hour': hour, 'min': min, 'label': label, 'days': days, 'on': on};
  static Alarm from(Map<String, dynamic> j) => Alarm(
      id: '${j['id']}',
      hour: (j['hour'] as num?)?.toInt() ?? 7,
      min: (j['min'] as num?)?.toInt() ?? 0,
      label: '${j['label'] ?? ''}',
      days: [for (final d in (j['days'] as List? ?? const [])) (d as num).toInt()],
      on: j['on'] != false);

  String get time => '${two(hour)}:${two(min)}';
  String get daysText => (days.isEmpty || days.length == 7) ? tr('매일') : (List<int>.from(days)..sort()).map((d) => tr(kWeek[d - 1])).join(' ');

  /// 다음에 울릴 때
  DateTime nextAt(DateTime now) {
    for (var i = 0; i < 8; i++) {
      final d = DateTime(now.year, now.month, now.day + i, hour, min);
      if (!d.isAfter(now)) continue;
      if (days.isEmpty || days.contains(d.weekday)) return d;
    }
    return DateTime(now.year, now.month, now.day + 1, hour, min);
  }
}

/// 북마크(처음 이름 즐겨찾기) — 자주 가는 사이트 (대표님 12-01: 브라우저마다 다르고 찾기 번거로워 앱에 모아 한 번에 열기)
class Fav {
  String id;
  String name;
  String url;
  String grp; // 분류 이름 (빈 글 = 분류 없음)
  int at;
  Fav({required this.id, required this.name, required this.url, this.grp = '', required this.at});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'url': url, 'grp': grp, 'at': at};
  static Fav from(Map<String, dynamic> j) => Fav(
      id: '${j['id']}', name: '${j['name'] ?? ''}', url: '${j['url'] ?? ''}', grp: '${j['grp'] ?? ''}', at: (j['at'] as num?)?.toInt() ?? 0);

  /// 주소에서 사이트 이름 (www. 뺀 도메인)
  String get host {
    final u = Uri.tryParse(url);
    final h = (u?.host.isNotEmpty ?? false) ? u!.host : url;
    return h.startsWith('www.') ? h.substring(4) : h;
  }
}

/// 적은 주소를 열 수 있는 꼴로 (앞에 https:// 가 없으면 붙인다)
String fixUrl(String t) {
  t = t.trim();
  if (t.isEmpty) return t;
  if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(t)) t = 'https://$t';
  return t;
}

/// 글 안의 첫 인터넷 주소 (붙여 넣은 글에서 찾기)
String? urlIn(String t) {
  final m = RegExp(r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.(com|net|org|kr|co\.kr|io|me|app|dev|shop|info|biz)(/[^\s]*)?)').firstMatch(t);
  return m?.group(0);
}

/// 보관함 분류 (날짜 없이 계속 쌓아 두고 꺼내 보는 것)
class Shelf {
  String id;
  String name;
  List<Keep> items;
  Shelf({required this.id, required this.name, List<Keep>? items}) : items = items ?? [];
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'items': [for (final k in items) k.toJson()]};
  static Shelf from(Map<String, dynamic> j) => Shelf(
      id: '${j['id']}',
      name: '${j['name'] ?? ''}',
      items: [for (final k in (j['items'] as List? ?? const [])) Keep.from(Map<String, dynamic>.from(k as Map))]);
}

/// 나의 관리 하루치 (대표님 12-03): 공복 몸무게 · 아침·점심·저녁 · 오운완(운동한 종목·시간)
class CareDay {
  String day; // 2026-12-03
  int w; // 공복 몸무게 (0.1kg 단위 정수, 0 = 안 적음)
  String b, l, d; // 아침 · 점심 · 저녁
  List<CareEx> ex;
  Map<String, String> ph; // 끼니 사진: b·l·d → 붙임 이름 (끼니마다 한 장)
  CareDay({required this.day, this.w = 0, this.b = '', this.l = '', this.d = '', List<CareEx>? ex, Map<String, String>? ph})
      : ex = ex ?? [],
        ph = ph ?? {};
  bool get empty => w == 0 && b.isEmpty && l.isEmpty && d.isEmpty && ex.isEmpty && ph.isEmpty;
  /// 끼니를 먹은 것으로 칠까 (글이나 사진이 있으면)
  bool ate(String k) => meal(k).isNotEmpty || (ph[k] ?? '').isNotEmpty;
  int get exMin => ex.fold<int>(0, (n, e) => n + e.min);
  String meal(String k) => k == 'b' ? b : (k == 'l' ? l : d);
  void setMeal(String k, String v) => k == 'b' ? b = v : (k == 'l' ? l = v : d = v);
  Map<String, dynamic> toJson() => {'day': day, if (w > 0) 'w': w, if (b.isNotEmpty) 'b': b, if (l.isNotEmpty) 'l': l, if (d.isNotEmpty) 'd': d, if (ex.isNotEmpty) 'ex': [for (final e in ex) e.toJson()], if (ph.isNotEmpty) 'ph': ph};
  static CareDay from(Map<String, dynamic> j) => CareDay(
      day: '${j['day'] ?? ''}',
      w: (j['w'] as num?)?.toInt() ?? 0,
      b: '${j['b'] ?? ''}',
      l: '${j['l'] ?? ''}',
      d: '${j['d'] ?? ''}',
      ex: [for (final e in (j['ex'] as List? ?? const [])) CareEx.from(Map<String, dynamic>.from(e as Map))],
      ph: {for (final e in ((j['ph'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'});
}

/// 운동 한 줄: 종목 + 분
class CareEx {
  String id;
  String name;
  int min;
  CareEx({required this.id, required this.name, this.min = 0});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'min': min};
  static CareEx from(Map<String, dynamic> j) => CareEx(id: '${j['id']}', name: '${j['name'] ?? ''}', min: (j['min'] as num?)?.toInt() ?? 0);
}

/// 다이어트 식단 레시피 (날짜 없이 쌓아 두고 꺼내 봄)
class Recipe {
  String id;
  String title;
  String body; // 재료 · 만드는 법
  int at;
  Recipe({required this.id, required this.title, this.body = '', required this.at});
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'at': at};
  static Recipe from(Map<String, dynamic> j) => Recipe(id: '${j['id']}', title: '${j['title'] ?? ''}', body: '${j['body'] ?? ''}', at: (j['at'] as num?)?.toInt() ?? 0);
}

class Store extends ChangeNotifier {
  static const _key = 'dk_data_v1';
  final memos = <Memo>[];
  final todos = <Todo>[];
  final plans = <Plan>[];
  final shelves = <Shelf>[];
  final links = <Fav>[];
  List<String> linkGrps = []; // 북마크 분류 (순서대로)
  final annivs = <Anniv>[];
  final diaries = <Diary>[];
  final shops = <Shop>[];
  final shopHist = <String, int>{}; // 산 적 있는 것: 이름 → 횟수
  final moneys = <Money>[];
  MyCard card = MyCard();
  final fixeds = <Fixed>[];
  // ── 나의 관리 (대표님 12-03)
  final cares = <String, CareDay>{}; // 날짜 → 하루치
  final recipes = <Recipe>[];
  int careGoal = 0; // 목표 몸무게 (0.1kg, 0 = 안 정함)
  String careUnit = 'kg'; // kg · lb (보여 줄 때만 바꿈, 저장은 늘 kg)
  bool careRemind = false; // 아침 몸무게 알림 (재지 않은 날만)
  int careRemindAt = 420; // 그 시각 (자정부터 분, 기본 7:00)
  String curCode = guessCur(); // 통화 (cur.dart). 처음에는 휴대폰 지역으로 짐작

  /// 통화 바꾸기. 소수 자리가 다르면 이미 적은 금액의 자릿수를 맞춘다 (8000원 → 8000.00달러가 아니라 숫자는 그대로 8,000)
  void setCur(String code) {
    final from = gCur;
    final to = curOf(code);
    if (from.code == to.code) return;
    int conv(int v) => to.unit >= from.unit ? v * (to.unit ~/ from.unit) : v ~/ (from.unit ~/ to.unit);
    for (final m in moneys) {
      m.amount = conv(m.amount);
    }
    for (final f in fixeds) {
      f.amount = conv(f.amount);
    }
    budget = conv(budget);
    curCode = code;
    gCur = to;
    changed();
  }

  int budget = 0; // 한 달 예산 (0 = 안 정함)
  String lastPay = ''; // 마지막에 고른 결제 수단 (다음에 적을 때 그대로)
  static const defaultOutCats = ['식비', '카페·간식', '장보기', '교통', '생활', '쇼핑', '병원·약', '문화·여가', '기타'];
  List<String> outCats = [...defaultOutCats]; // 지출 분류 (고칠 수 있음)
  static const defaultInCats = ['월급', '용돈', '기타'];
  List<String> inCats = [...defaultInCats]; // 수입 분류
  static const defaultPays = ['카드', '현금', '계좌'];
  List<String> pays = [...defaultPays]; // 결제 수단
  Map<String, String> catIcons = {}; // 분류 이름 → 그림 이름 (고른 것만)

  /// 분류 이름 바꾸기: 이미 적은 내용·고정 지출도 함께 바뀐다
  void renameCat(bool income, String from, String to) {
    final l = income ? inCats : outCats;
    final i = l.indexOf(from);
    if (i < 0 || to.isEmpty || l.contains(to)) return;
    l[i] = to;
    for (final m in moneys.where((m) => m.income == income && m.cat == from)) {
      m.cat = to;
    }
    for (final f in fixeds.where((f) => f.income == income && f.cat == from)) {
      f.cat = to;
    }
    final ic = catIcons.remove(from);
    if (ic != null) catIcons[to] = ic;
    changed();
  }
  final alarms = <Alarm>[];

  // 아래 막대(대표님 12-13: 오른쪽 색인 탭을 버리고 아래 막대 + 옆 메뉴로): 자주 쓰는 것만 골라 이 순서대로, 다섯 개까지.
  // 다섯째 칸은 늘 「메뉴」 — 누르면 옆에서 모든 기능이 나온다. 이름(tabs)은 예전 그대로 둔다.
  static const maxTabs = 4; // 대표님 12-13 밤: 메뉴는 오른쪽 위로 → 아래는 기능 넷 + 가운데 ＋ = 다섯 칸
  static const defaultTabs = ['memo', 'cal', 'keep', 'todo'];
  static const defaultIcons = ['diary', 'shop', 'money'];
  List<String> tabs = List.of(defaultTabs);

  // 날씨 볼 지역
  String placeName = "서울";
  double placeLat = 37.5665;
  double placeLng = 126.9780;

  /// 자료가 바뀔 때마다 부를 것 (알림 다시 맞추기) — main 에서 넣는다
  void Function()? onChanged;
  SharedPreferences? _sp;
  int _seq = 0;
  String skin = 'gray'; // 테마 (skin.dart 의 id)

  void setSkin(String v) {
    skin = v;
    gSkin = skinOf(v);
    try {
      _sp?.setString('dk_skin', v);
    } catch (_) {}
    notifyListeners();
  }

  String lang = 'auto'; // 언어: auto(휴대폰 따라) · ko · en
  String? skinOverride; // 화면 확인용 (?skin=leather)
  String? langOverride; // 화면 확인용 (?lang=en)

  void setLang(String v) {
    lang = v;
    gLang = resolveLang(v);
    try {
      _sp?.setString('dk_lang', v);
    } catch (_) {}
    notifyListeners();
  }

  // ── 알림 (대표님 11-30): 아침 보고 · 미리 챙기기
  bool brief = true; // 아침 보고
  int briefAt = 480; // 아침 보고 시각 (자정부터 분)
  int planLead = 60; // 일정 몇 분 전에 미리 알릴지 (0 = 제시간에만)
  int annivLead = 3; // 기념일 며칠 전에 미리 알릴지 (0 = 그날만)

  void setNote({bool? brief, int? briefAt, int? planLead, int? annivLead}) {
    this.brief = brief ?? this.brief;
    this.briefAt = briefAt ?? this.briefAt;
    this.planLead = planLead ?? this.planLead;
    this.annivLead = annivLead ?? this.annivLead;
    try {
      _sp?.setBool('dk_brief', this.brief);
      _sp?.setInt('dk_briefat', this.briefAt);
      _sp?.setInt('dk_planlead', this.planLead);
      _sp?.setInt('dk_annivlead', this.annivLead);
    } catch (_) {}
    notifyListeners();
    onChanged?.call();
  }

  // ── 음성 안내 (대표님 11-30): 기본 꺼짐. 켠 사람만.
  bool voice = false;
  bool voiceBrief = false; // 아침 보고 읽기
  bool voiceAlarm = false; // 알람 내용 읽기
  int voiceRate = 1; // 0 느리게 · 1 보통 · 2 빠르게
  // 사진 저장 크기 (대표님 12-05: 카톡처럼 기본은 줄여서, 원하면 원본) 0 원본 · 1 보통(긴 변 1400) · 2 작게(1000)
  int photoSize = 1;
  int? get photoMax => const [null, 1400, 1000][photoSize.clamp(0, 2)];
  void setPhotoSize(int v) {
    photoSize = v;
    try {
      _sp?.setInt('dk_photosz', v);
    } catch (_) {}
    notifyListeners();
  }

  // 매주 자동 파일 백업 (대표님 12-05: 2중·3중으로) — 사진까지 든 백업 파일을 「다운로드/ImNote」에 저절로. 앱을 지워도 남음
  bool autoFile = true;
  int autoFileAt = 0;
  void setAutoFile(bool on) {
    autoFile = on;
    try {
      _sp?.setBool('dk_autofile', on);
    } catch (_) {}
    notifyListeners();
  }

  void markAutoFile() {
    autoFileAt = DateTime.now().millisecondsSinceEpoch;
    try {
      _sp?.setInt('dk_autofileat', autoFileAt);
    } catch (_) {}
  }
  String voiceName = ''; // 고른 목소리 이름 (비우면 휴대폰 기본)
  String voiceLocale = ''; // 고른 목소리 언어
  String briefRead = ''; // 아침 보고를 읽어 준 날

  void setVoice({bool? on, bool? brief, bool? alarm, int? rate, String? name, String? locale}) {
    voice = on ?? voice;
    voiceBrief = brief ?? voiceBrief;
    voiceAlarm = alarm ?? voiceAlarm;
    voiceRate = rate ?? voiceRate;
    voiceName = name ?? voiceName;
    voiceLocale = locale ?? voiceLocale;
    try {
      _sp?.setBool('dk_voice', voice);
      _sp?.setBool('dk_vbrief', voiceBrief);
      _sp?.setBool('dk_valarm', voiceAlarm);
      _sp?.setInt('dk_vrate', voiceRate);
      _sp?.setString('dk_vname', voiceName);
      _sp?.setString('dk_vloc', voiceLocale);
    } catch (_) {}
    notifyListeners();
    onChanged?.call();
  }

  void markBriefRead(String day) {
    briefRead = day;
    try {
      _sp?.setString('dk_vread', day);
    } catch (_) {}
  }

  bool memoGrid = true; // 메모를 쪽지 모양으로 (끄면 줄 목록) — 대표님 11-30
  void setMemoGrid(bool v) {
    memoGrid = v;
    try {
      _sp?.setBool('dk_memogrid', v);
    } catch (_) {}
    notifyListeners();
  }

  double font = 1.0; // 글자 크기 배율

  /// 화면만 다시 그리기 (저장하지 않음)
  void refresh() => notifyListeners();

  void setFont(double v) {
    font = v;
    try {
      _sp?.setDouble('dk_font', v);
    } catch (_) {}
    notifyListeners();
  }

  String newId() => '${DateTime.now().millisecondsSinceEpoch}_${_seq++}';
  int get now => DateTime.now().millisecondsSinceEpoch;

  Future<void> load() async {
    try {
      _sp = await SharedPreferences.getInstance();
      lang = langOverride ?? _sp!.getString('dk_lang') ?? 'auto';
      gCur = curOf(curCode);
      gLang = resolveLang(lang); // 처음 넣는 안내 글도 이 언어로 들어간다
      // 대표님 12-13 밤: 기본은 회색(꾸밈 없음) — 예전에 고른 테마도 한 번은 기본으로 돌림
      if ((_sp!.getInt('dk_skinv') ?? 1) < 2) {
        _sp!.setString('dk_skin', 'gray');
        _sp!.setInt('dk_skinv', 2);
      }
      skin = skinOverride ?? _sp!.getString('dk_skin') ?? 'gray';
      gSkin = skinOf(skin);
      font = _sp!.getDouble('dk_font') ?? 1.0;
      // 기본 배율을 1.4 → 1.12 로 낮췄으니, 전에 정해 둔 크기는 화면에서 그대로 보이도록 한 번만 바꿔 적는다
      if ((_sp!.getInt('dk_fontv') ?? 1) < 2) {
        if (_sp!.containsKey('dk_font')) {
          font = (font * 1.25).clamp(0.8, 1.75).toDouble();
          if ((font - 1.0).abs() < 0.03) font = 1.0;
          _sp!.setDouble('dk_font', font);
        }
        _sp!.setInt('dk_fontv', 2);
      }
      brief = _sp!.getBool('dk_brief') ?? true;
      memoGrid = _sp!.getBool('dk_memogrid') ?? true;
      voice = _sp!.getBool('dk_voice') ?? false;
      voiceBrief = _sp!.getBool('dk_vbrief') ?? false;
      voiceAlarm = _sp!.getBool('dk_valarm') ?? false;
      voiceRate = _sp!.getInt('dk_vrate') ?? 1;
      photoSize = _sp!.getInt('dk_photosz') ?? 1;
      autoFile = _sp!.getBool('dk_autofile') ?? true;
      autoFileAt = _sp!.getInt('dk_autofileat') ?? 0;
      voiceName = _sp!.getString('dk_vname') ?? '';
      voiceLocale = _sp!.getString('dk_vloc') ?? '';
      briefRead = _sp!.getString('dk_vread') ?? '';
      briefAt = _sp!.getInt('dk_briefat') ?? 480;
      planLead = _sp!.getInt('dk_planlead') ?? 60;
      annivLead = _sp!.getInt('dk_annivlead') ?? 3;
      _pin = _sp!.getString('dk_pin') ?? '';
      _rcode = _sp!.getString('dk_rcode') ?? '';
      lastBackup = _sp!.getInt('dk_lastbak') ?? 0;
      backupSnooze = _sp!.getInt('dk_baksnooze') ?? 0;
      lockAll = _sp!.getBool('dk_lockall') ?? false;
      bio = _sp!.getBool('dk_bio') ?? false;
      lockIds = _sp!.getStringList('dk_locks') ?? [];
      // 아래 막대는 새 열쇠(dk_bar) — 예전 색인 탭 설정은 쓰지 않음 (대표님 12-13: 기존 것 무시)
      final tl = _sp!.getStringList('dk_bar');
      if (tl != null) {
        tabs = [for (final t in tl) if (t != 'home') t];
        if (tabs.length > maxTabs) tabs = tabs.sublist(0, maxTabs);
        icons = [for (final i in (_sp!.getStringList('dk_icons') ?? const <String>[])) if (!tabs.contains(i)) i];
      } else {
        icons = [for (final i in defaultIcons) if (!tabs.contains(i)) i];
      }
      placeName = _sp!.getString('dk_place') ?? placeName;
      placeLat = _sp!.getDouble('dk_lat') ?? placeLat;
      placeLng = _sp!.getDouble('dk_lng') ?? placeLng;
      final raw = _sp!.getString(_key);
      if (raw == null || raw.isEmpty) {
        _seed();
        _save();
      } else {
        _read(Map<String, dynamic>.from(jsonDecode(raw) as Map));
        _autoSnap();
        _sweepTrash();
      }
    } catch (_) {
      if (memos.isEmpty && shelves.isEmpty) _seed();
    }
    notifyListeners();
  }

  // ── 폰 자동 백업 (대표님 12-01): 하루 한 번, 그날 처음 앱을 열 때 지금 자료를 이 폰에 한 벌 남긴다. 글 자료만 (가볍게).
  // 대표님 12-05: 7일만 두면 지운 줄 모르고 8일이 지나면 되돌릴 수 없음 →
  //   최근 7일은 날마다 + 그 전 4주는 주마다 한 벌 + 그 전 3달은 달마다 한 벌.
  //   전날보다 적은 것이 크게 줄면 줄기 전 백업을 90일 따로 지키고(`dk_snappin`), 홈에 한 줄로 알림(`DropNudge`).
  // 앱을 지우면 같이 지워지지만, 안드로이드 자체 백업(구글 계정)이 이 칸까지 함께 올려 둔다.
  List<String> get snapDays => [...(_sp?.getStringList('dk_snaps') ?? const <String>[])]..sort((a, b) => b.compareTo(a));
  String? snapOf(String day) => _sp?.getString('dk_snap_$day');
  List<String> get _snapPins => _sp?.getStringList('dk_snappin') ?? const <String>[];

  /// 자동 백업의 종류: '' 날마다 · 'w' 주마다 · 'm' 달마다 · 'p' 크게 줄기 전
  String snapKind(String day) {
    if (_snapPins.contains(day)) return 'p';
    final i = snapDays.indexOf(day);
    if (i >= 0 && i < 7) return '';
    final d = DateTime.tryParse(day);
    if (d == null) return '';
    return DateTime.now().difference(d).inDays > 35 ? 'm' : 'w';
  }

  int _snapCount(String day) {
    try {
      final j = Map<String, dynamic>.from(jsonDecode(snapOf(day) ?? '') as Map);
      int n(String k) => (j[k] as List?)?.length ?? 0;
      var shelf = 0;
      for (final s in (j['shelves'] as List? ?? const [])) {
        shelf += ((s as Map)['items'] as List?)?.length ?? 0;
      }
      return n('memos') + n('todos') + n('plans') + n('diaries') + n('moneys') + n('recipes') + n('annivs') + n('links') + shelf;
    } catch (_) {
      return -1;
    }
  }

  /// 크게 줄었을 때 홈 알림: (전, 지금, 그 백업 날짜) — 없으면 null
  (int, int, String)? get dropInfo {
    final r = _sp?.getString('dk_drop');
    if (r == null || r.isEmpty) return null;
    final p = r.split(',');
    if (p.length < 3) return null;
    return (int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0, p[2]);
  }

  void dismissDrop() {
    _sp?.remove('dk_drop');
    notifyListeners();
  }

  void _autoSnap() {
    try {
      final now = DateTime.now();
      final day = ymd(now);
      final days = snapDays;
      if (days.contains(day) || itemCount == 0) return;
      // 전 백업보다 크게 줄었나 (5건 이상이면서 20% 이상)
      if (days.isNotEmpty) {
        final before = _snapCount(days.first);
        final memoNow = itemCount - cares.values.where((c) => !c.empty).length;
        if (before > 0 && before - memoNow >= 5 && (before - memoNow) >= before * 0.2) {
          _sp!.setStringList('dk_snappin', {..._snapPins, days.first}.toList());
          _sp!.setString('dk_drop', '$before,$memoNow,${days.first}');
        }
      }
      _sp!.setString('dk_snap_$day', jsonEncode(dump()));
      days.insert(0, day);
      // 남길 것 고르기
      final keep = <String>{...days.take(7)};
      final weeks = <String>{}, months = <String>{};
      for (final d in days.skip(7)) {
        final t = DateTime.tryParse(d);
        if (t == null) continue;
        final age = now.difference(t).inDays;
        final monday = ymd(t.subtract(Duration(days: t.weekday - 1)));
        final month = d.substring(0, 7);
        if (age <= 35 && weeks.length < 4 && !weeks.contains(monday)) {
          weeks.add(monday);
          keep.add(d);
        } else if (age > 35 && age <= 130 && months.length < 3 && !months.contains(month)) {
          months.add(month);
          keep.add(d);
        }
      }
      final pins = [
        for (final d in _snapPins)
          if (DateTime.tryParse(d) != null && now.difference(DateTime.parse(d)).inDays <= 90) d
      ];
      keep.addAll(pins);
      for (final d in days) {
        if (!keep.contains(d)) _sp!.remove('dk_snap_$d');
      }
      _sp!.setStringList('dk_snaps', [for (final d in days) if (keep.contains(d)) d]);
      _sp!.setStringList('dk_snappin', pins);
    } catch (_) {}
  }

  void _read(Map<String, dynamic> j) {
    List<Map<String, dynamic>> rows(String k) => [for (final e in (j[k] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
    final m = rows('memos').map(Memo.from).toList();
    final t = rows('todos').map(Todo.from).toList();
    final p = rows('plans').map(Plan.from).toList();
    final s = rows('shelves').map(Shelf.from).toList();
    memos
      ..clear()
      ..addAll(m);
    todos
      ..clear()
      ..addAll(t);
    plans
      ..clear()
      ..addAll(p);
    shelves
      ..clear()
      ..addAll(s);
    final lk = rows('links').map(Fav.from).toList();
    links
      ..clear()
      ..addAll(lk);
    linkGrps = [for (final g in (j['linkGrps'] as List? ?? const [])) '$g'];
    final an = rows('annivs').map(Anniv.from).toList();
    final al = rows('alarms').map(Alarm.from).toList();
    final di = rows('diaries').map(Diary.from).toList();
    final sh = rows('shops').map(Shop.from).toList();
    final mo = rows('moneys').map(Money.from).toList();
    shops
      ..clear()
      ..addAll(sh);
    moneys
      ..clear()
      ..addAll(mo);
    card = MyCard.from(Map<String, dynamic>.from((j['card'] as Map?) ?? const {}));
    final fx = rows('fixeds').map(Fixed.from).toList();
    fixeds
      ..clear()
      ..addAll(fx);
    final ms = Map<String, dynamic>.from((j['moneySet'] as Map?) ?? const {});
    curCode = '${ms['cur'] ?? (moneys.isEmpty && fixeds.isEmpty ? guessCur() : 'KRW')}';
    gCur = curOf(curCode);
    budget = (ms['budget'] as num?)?.toInt() ?? 0;
    lastPay = '${ms['lastPay'] ?? ''}';
    final oc = [for (final c in (ms['outCats'] as List? ?? const [])) '$c'];
    outCats = oc.isEmpty ? [...defaultOutCats] : oc;
    final ic = [for (final c in (ms['inCats'] as List? ?? const [])) '$c'];
    inCats = ic.isEmpty ? [...defaultInCats] : ic;
    final ps = ms['pays'] as List?;
    pays = ps == null ? [...defaultPays] : [for (final c in ps) '$c'];
    catIcons = {for (final e in ((ms['catIcons'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};
    shopHist
      ..clear()
      ..addAll({for (final e in ((j['shopHist'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num?)?.toInt() ?? 0});
    diaries
      ..clear()
      ..addAll(di);
    final cr = rows('cares').map(CareDay.from).toList();
    cares
      ..clear()
      ..addAll({for (final c in cr) if (c.day.isNotEmpty) c.day: c});
    final rc = rows('recipes').map(Recipe.from).toList();
    recipes
      ..clear()
      ..addAll(rc);
    final cs = Map<String, dynamic>.from((j['careSet'] as Map?) ?? const {});
    careGoal = (cs['goal'] as num?)?.toInt() ?? 0;
    careUnit = cs['unit'] == 'lb' ? 'lb' : 'kg';
    careRemind = cs['remind'] == true;
    careRemindAt = (cs['remindAt'] as num?)?.toInt() ?? 420;
    annivs
      ..clear()
      ..addAll(an);
    alarms
      ..clear()
      ..addAll(al);
    trash
      ..clear()
      ..addAll(rows('trash'));
  }

  /// 붙여 둔 그림 이름 모두 (메모·일기의 사진·필기, 명함 로고)
  List<String> allAtts() => {
        for (final m in memos) ...m.atts,
        for (final t in trash) ..._attsOf(t), // 휴지통 것도 백업에 같이
        for (final d in diaries) ...d.atts,
        if (card.logo.isNotEmpty) card.logo,
        for (final c in cares.values) ...c.ph.values,
      }.toList();

  Map<String, dynamic> dump() => {
        'app': 'daykok',
        'v': 1,
        'at': DateTime.now().millisecondsSinceEpoch,
        'memos': [for (final e in memos) e.toJson()],
        'trash': trash,
        'todos': [for (final e in todos) e.toJson()],
        'plans': [for (final e in plans) e.toJson()],
        'shelves': [for (final e in shelves) e.toJson()],
        'links': [for (final e in links) e.toJson()],
        'linkGrps': linkGrps,
        'annivs': [for (final e in annivs) e.toJson()],
        'alarms': [for (final e in alarms) e.toJson()],
        'diaries': [for (final e in diaries) e.toJson()],
        'shops': [for (final e in shops) e.toJson()],
        'shopHist': shopHist,
        'moneys': [for (final e in moneys) e.toJson()],
        'card': card.toJson(),
        'fixeds': [for (final e in fixeds) e.toJson()],
        'cares': [for (final e in cares.values) if (!e.empty) e.toJson()],
        'recipes': [for (final e in recipes) e.toJson()],
        'careSet': {'goal': careGoal, 'unit': careUnit, 'remind': careRemind, 'remindAt': careRemindAt},
        'moneySet': {'cur': curCode, 'budget': budget, 'lastPay': lastPay, 'outCats': outCats, 'inCats': inCats, 'pays': pays, 'catIcons': catIcons},
      };

  // ── 백업 (대표님 11-30: 이 앱은 자료 저장·복구가 가장 중요)
  int lastBackup = 0; // 마지막으로 백업 파일을 만든 때 (ms)
  int backupSnooze = 0; // 홈의 「백업하세요」 줄을 이때까지 숨김 (ms)

  /// 적어 둔 것이 몇 건인가 (백업 권유·미리 보기에 쓴다)
  int get itemCount => memos.length + todos.length + plans.length + diaries.length + moneys.length + cares.values.where((c) => !c.empty).length + recipes.length + annivs.length + links.length + shelves.fold<int>(0, (n, s) => n + s.items.length);

  void markBackup() {
    lastBackup = DateTime.now().millisecondsSinceEpoch;
    try {
      _sp?.setInt('dk_lastbak', lastBackup);
    } catch (_) {}
    notifyListeners();
  }

  void snoozeBackup(int days) {
    backupSnooze = DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch;
    try {
      _sp?.setInt('dk_baksnooze', backupSnooze);
    } catch (_) {}
    notifyListeners();
  }

  /// 홈에 「백업하세요」를 띄울 때인가: 적은 것이 5건 이상이고, 7일 넘게(또는 한 번도) 백업을 안 했을 때
  bool get needBackup {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < backupSnooze || itemCount < 5) return false;
    return lastBackup == 0 || now - lastBackup > const Duration(days: 7).inMilliseconds;
  }

  /// 복구 직전의 자료를 이 기기에 한 벌 남겨 둔다 (잘못 복구했을 때 되돌리기)
  void keepSafety() {
    try {
      _sp?.setString('dk_safety', jsonEncode(dump()));
      _sp?.setInt('dk_safetyat', DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  String? get safety => _sp?.getString('dk_safety');
  int get safetyAt => _sp?.getInt('dk_safetyat') ?? 0;

  /// 내보낸 글을 다시 넣기. 모양이 맞지 않으면 false (기존 자료는 그대로)
  bool restore(String text) {
    try {
      final j = Map<String, dynamic>.from(jsonDecode(text.trim()) as Map);
      if (j['app'] != 'daykok') return false;
      _read(j);
      changed();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _save() {
    try {
      _sp?.setString(_key, jsonEncode(dump()));
    } catch (_) {}
  }

  /// 무엇이든 바꾼 뒤 부른다: 화면 다시 그리기 + 저장
  void changed() {
    notifyListeners();
    _save();
    onChanged?.call();
  }

  // ── 잠금 (대표님 11-29): 비밀번호 네 자리. 앱 전체, 또는 기능별(일기처럼 남이 보면 곤란한 것).
  String _pin = ''; // 비밀번호를 그대로 두지 않고 섞은 값만 둔다
  String _rcode = ''; // 복구 코드도 섞은 값만 (비밀번호를 잊었을 때 푸는 열쇠 — 대표님 11-30)
  bool lockAll = false;
  List<String> lockIds = [];
  bool _openAll = false; // 이번에 푼 것 (앱을 내려놓으면 다시 잠김)
  final _open = <String>{};

  bool get hasPin => _pin.isNotEmpty;
  bool bio = false; // 지문으로도 풀기 (대표님 12-06)
  void setBio(bool v) {
    bio = v;
    try {
      _sp?.setBool('dk_bio', v);
    } catch (_) {}
    notifyListeners();
  }

  static String _mix(String pin) {
    var h = 0x811c9dc5;
    for (final c in 'daykok:$pin:lock:$pin'.codeUnits) {
      h = ((h ^ c) * 16777619) & 0x7fffffff;
    }
    return h.toRadixString(16);
  }

  bool checkPin(String pin) => hasPin && _mix(pin) == _pin;

  static String _norm(String code) => code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  bool get hasRecovery => _rcode.isNotEmpty;
  bool checkRecovery(String code) => hasRecovery && _mix('rc:${_norm(code)}') == _rcode;
  void setRecovery(String code) {
    _rcode = _mix('rc:${_norm(code)}');
    try {
      _sp?.setString('dk_rcode', _rcode);
    } catch (_) {}
  }

  void _saveLock() {
    try {
      _sp?.setString('dk_pin', _pin);
      _sp?.setBool('dk_lockall', lockAll);
      _sp?.setStringList('dk_locks', lockIds);
    } catch (_) {}
    notifyListeners();
  }

  void setPin(String pin) {
    _pin = _mix(pin);
    _openAll = true; // 방금 정한 사람은 풀린 상태로
    _saveLock();
  }

  void clearPin() {
    _pin = '';
    _rcode = '';
    bio = false;
    try {
      _sp?.setBool('dk_bio', false);
    } catch (_) {}
    try {
      _sp?.remove('dk_rcode');
    } catch (_) {}
    lockAll = false;
    lockIds = [];
    _saveLock();
  }

  void setLockAll(bool v) {
    lockAll = v;
    _openAll = true;
    _saveLock();
  }

  void toggleLock(String id) {
    lockIds.contains(id) ? lockIds.remove(id) : lockIds.add(id);
    _open.add(id); // 방금 잠근 사람은 이번에는 그대로 본다
    _saveLock();
  }

  /// 앱 전체가 지금 잠겨 있나
  bool get appLocked => hasPin && lockAll && !_openAll;

  /// 이 기능이 지금 가려져 있나 (잠겼고 아직 안 풂)
  /// 잠가 둔 기능인가 (지금 풀려 있어도) — 알림에 내용을 적지 않으려고 본다
  bool lockedCfg(String id) => hasPin && (lockAll || lockIds.contains(id));
  bool hidden(String id) => hasPin && lockIds.contains(id) && !_open.contains(id);

  void unlockAll() {
    _openAll = true;
    notifyListeners();
  }

  void unlock(String id) {
    _open.add(id);
    notifyListeners();
  }

  /// 다시 잠그기 (앱을 내려놓을 때)
  void relock() {
    if (!hasPin) return;
    _openAll = false;
    _open.clear();
    notifyListeners();
  }

  // ── 기능 놓는 곳: 탭(오른쪽 색인) · 홈(홈 화면 아이콘) · 끔  (대표님 11-29)
  List<String> icons = []; // 홈 화면에 아이콘으로 둔 기능
  bool hasTab(String id) => tabs.contains(id);

  /// 쓰는 기능인가 (탭이든 홈 아이콘이든)
  bool uses(String id) => id == 'home' || tabs.contains(id) || icons.contains(id);

  /// 홈 화면에 그 기능의 내용을 보여도 되나 (쓰는 기능이고, 잠겨 가려진 것이 아님)
  bool shows(String id) => uses(id) && !hidden(id);

  /// tab · icon · off
  String placeOf(String id) => tabs.contains(id) ? 'tab' : (icons.contains(id) ? 'icon' : 'off');

  /// 놓는 곳 바꾸기. 탭 개수 제한에 걸리면 false
  bool setPlaceOf(String id, String where) {
    if (id == 'home' || placeOf(id) == where) return true;
    if (where == 'tab' && tabs.length >= maxTabs) return false;
    tabs.remove(id);
    icons.remove(id);
    if (where == 'tab') tabs.add(id);
    if (where == 'icon') icons.add(id);
    try {
      _sp?.setStringList('dk_icons', icons);
    } catch (_) {}
    _saveTabs();
    return true;
  }

  void _saveTabs() {
    try {
      _sp?.setStringList('dk_bar', tabs);
      _sp?.setStringList('dk_icons', icons);
    } catch (_) {}
    notifyListeners();
  }

  /// 켜기/끄기. 개수 제한에 걸리면 false
  bool toggleTab(String id) {
    if (id == 'home') return true;
    if (tabs.contains(id)) {
      tabs.remove(id);
    } else {
      if (tabs.length >= maxTabs) return false;
      tabs.add(id);
    }
    _saveTabs();
    return true;
  }

  /// 홈 아이콘 순서 바꾸기
  void moveIcon(String id, int by) {
    final i = icons.indexOf(id);
    final j = i + by;
    if (i < 0 || j < 0 || j >= icons.length) return;
    final t = icons.removeAt(i);
    icons.insert(j, t);
    try {
      _sp?.setStringList('dk_icons', icons);
    } catch (_) {}
    notifyListeners();
  }

  /// 기능 놓는 곳을 처음 상태로
  void resetPlaces() {
    tabs = List.of(defaultTabs);
    icons = List.of(defaultIcons);
    try {
      _sp?.setStringList('dk_icons', icons);
    } catch (_) {}
    _saveTabs();
  }

  void moveTab(String id, int by) {
    final i = tabs.indexOf(id);
    final j = i + by;
    if (i < 0 || j < 0 || j >= tabs.length) return;
    final t = tabs.removeAt(i);
    tabs.insert(j, t);
    _saveTabs();
  }

  void setPlace(String name, double lat, double lng) {
    placeName = name;
    placeLat = lat;
    placeLng = lng;
    try {
      _sp?.setString('dk_place', name);
      _sp?.setDouble('dk_lat', lat);
      _sp?.setDouble('dk_lng', lng);
    } catch (_) {}
    notifyListeners();
  }

  // ── 장보기
  // ── 나의 관리
  /// 그날 하루치 (없으면 빈 것을 만들어 둔다 — 비어 있으면 저장할 때 빠짐)
  CareDay careOf(String day) => cares.putIfAbsent(day, () => CareDay(day: day));

  /// 몸무게 적은 날들 (오래된 순)
  List<CareDay> get weighed => cares.values.where((c) => c.w > 0).toList()..sort((a, b) => a.day.compareTo(b.day));

  /// 그날까지 이어서 운동한 날 수 (그날 안 했으면 전날부터 센다)
  int exStreak(String day) {
    var d = parseYmd(day);
    if ((cares[day]?.ex ?? const []).isEmpty) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while ((cares[ymd(d)]?.ex ?? const []).isNotEmpty) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// 자주 한 운동 (그날 이미 한 것은 빼고, 많이 한 순 여섯 개)
  List<String> exOften(String day) {
    final now = {for (final e in cares[day]?.ex ?? const <CareEx>[]) e.name};
    final n = <String, int>{};
    for (final c in cares.values) {
      for (final e in c.ex) {
        n[e.name] = (n[e.name] ?? 0) + 1;
      }
    }
    final l = n.entries.where((e) => !now.contains(e.key)).toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in l.take(6)) e.key];
  }

  void setCareSet({int? goal, String? unit, bool? remind, int? remindAt}) {
    careGoal = goal ?? careGoal;
    careUnit = unit ?? careUnit;
    careRemind = remind ?? careRemind;
    careRemindAt = remindAt ?? careRemindAt;
    changed();
  }

  void addRecipe(Recipe r) {
    recipes.add(r);
    changed();
  }

  void removeRecipe(Recipe r) {
    recipes.remove(r);
    changed();
  }

  void addShop(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    // 이미 살 것에 있으면 또 넣지 않는다
    if (shops.any((s) => !s.done && s.text == t)) return;
    shops.add(Shop(id: newId(), text: t, at: DateTime.now().millisecondsSinceEpoch));
    changed();
  }

  void toggleShop(Shop s) {
    s.done = !s.done;
    if (s.done) shopHist[s.text] = (shopHist[s.text] ?? 0) + 1;
    changed();
  }

  void removeShop(Shop s) {
    shops.remove(s);
    changed();
  }

  void clearShopDone() {
    shops.removeWhere((s) => s.done);
    changed();
  }

  /// 자주 사는 것 (지금 살 것에 없는 것만, 많이 산 순으로 여덟 개)
  List<String> shopOften() {
    final open = {for (final s in shops.where((s) => !s.done)) s.text};
    final l = shopHist.entries.where((e) => !open.contains(e.key)).toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in l.take(8)) e.key];
  }

  // ── 가계부
  void addMoney(Money m) {
    moneys.add(m);
    changed();
  }

  void removeMoney(Money m) {
    moneys.remove(m);
    changed();
  }

  /// 고정 지출·수입을 이번 달 가계부에 넣기 (정한 날이 됐고 아직 안 들어간 것만). 화면을 열 때 부른다.
  void applyFixed() {
    final now = DateTime.now();
    final key = '${now.year}-${two(now.month)}';
    final last = DateTime(now.year, now.month + 1, 0).day;
    var added = false;
    for (final f in fixeds) {
      final d = f.day.clamp(1, last);
      if (now.day < d) continue;
      if (moneys.any((m) => m.fx == f.id && m.day.startsWith(key))) continue;
      moneys.add(Money(id: newId(), day: '$key-${two(d)}', amount: f.amount, income: f.income, cat: f.cat, memo: f.memo, at: now.millisecondsSinceEpoch, pay: f.pay, fx: f.id));
      added = true;
    }
    if (added) changed();
  }

  /// 그 달 1일부터 [untilDay]일까지 쓴 돈
  int spentUntil(DateTime month, int untilDay) {
    final key = '${month.year}-${two(month.month)}';
    return moneys.where((m) => !m.income && m.day.startsWith(key) && (int.tryParse(m.day.substring(8)) ?? 99) <= untilDay).fold<int>(0, (s, m) => s + m.amount);
  }

  /// 그 달에 쓴 돈
  int spentIn(DateTime month) {
    final key = '${month.year}-${two(month.month)}';
    return moneys.where((m) => !m.income && m.day.startsWith(key)).fold<int>(0, (s, m) => s + m.amount);
  }

  // ── 일기 (하루에 한 편)
  Diary? diaryOn(String day) {
    for (final d in diaries) {
      if (d.day == day) return d;
    }
    return null;
  }

  void putDiary(Diary d) {
    if (!diaries.contains(d)) diaries.add(d);
    changed();
  }

  void removeDiary(Diary d) {
    if (diaries.contains(d) && (d.text.trim().isNotEmpty || d.atts.isNotEmpty)) _toTrash('diary', d.toJson());
    diaries.remove(d);
    changed();
  }

  // ── 기념일
  List<Anniv> annivsOn(DateTime d) => annivs.where((a) => a.on(d)).toList();

  /// 다가오는 순 (지난 한 번뿐인 날은 뒤로)
  List<Anniv> annivsSorted(DateTime now) {
    final l = List<Anniv>.from(annivs);
    int key(Anniv a) {
      final n = a.left(now);
      return n >= 0 ? n : 100000 - n;
    }

    l.sort((a, b) => key(a).compareTo(key(b)));
    return l;
  }

  // ── 메모
  Memo addMemo(String text, [List<String>? atts]) {
    final m = Memo(id: newId(), text: text.trim(), at: now, atts: atts);
    memos.add(m);
    changed();
    return m;
  }

  void removeMemo(Memo m) {
    final had = memos.any((e) => e.id == m.id);
    memos.removeWhere((e) => e.id == m.id);
    // 빈 노트(쓰다 만 것)는 휴지통에 넣지 않음
    final blank = m.text.trim().isEmpty && m.name.trim().isEmpty && m.atts.isEmpty && m.stk.isEmpty;
    if (had && !blank) _toTrash('memo', m.toJson());
    changed();
  }

  /// 메모를 끌어 다른 메모 자리로 (같은 묶음 — 고정끼리, 나머지끼리). 순서 값만 서로 나눠 가짐
  void moveMemo(Memo a, Memo to) {
    if (a.id == to.id || a.pin != to.pin) return;
    final list = memos.where((m) => m.pin == a.pin).toList()..sort((x, y) => y.key.compareTo(x.key));
    final keys = [for (final m in list) m.key];
    final i = list.indexWhere((m) => m.id == to.id);
    list.removeWhere((m) => m.id == a.id);
    list.insert(i, a);
    for (var n = 0; n < list.length; n++) {
      list[n].ord = keys[n];
    }
    changed();
  }

  // ── 휴지통 (대표님 12-13 밤): 지운 메모·할 일·일정·일기를 30일 두었다가 되살림. 붙인 그림은 비울 때 지움.
  static const trashDays = 30;
  final List<Map<String, dynamic>> trash = []; // {k: memo|todo|plan|diary, at: 지운 때, d: 자료}

  void _toTrash(String k, Map<String, dynamic> d) {
    trash.insert(0, {'k': k, 'at': now, 'd': d});
  }

  List<String> _attsOf(Map<String, dynamic> t) => [for (final a in ((t['d'] as Map)['atts'] as List? ?? const [])) '$a'];

  /// 되살리기 — 같은 날 일기가 이미 있으면 글을 뒤에 이어 붙임
  void restoreTrash(Map<String, dynamic> t) {
    final d = Map<String, dynamic>.from(t['d'] as Map);
    switch (t['k']) {
      case 'memo':
        memos.add(Memo.from(d));
      case 'todo':
        todos.add(Todo.from(d));
      case 'plan':
        plans.add(Plan.from(d));
      case 'diary':
        final x = Diary.from(d);
        final have = diaryOn(x.day);
        if (have == null) {
          diaries.add(x);
        } else {
          have.text = [have.text, x.text].where((e) => e.trim().isNotEmpty).join('\n\n');
          have.atts = [...have.atts, ...x.atts];
        }
    }
    trash.remove(t);
    changed();
  }

  /// 영영 지우기 (붙인 그림까지)
  void purgeTrash(Map<String, dynamic> t) {
    for (final a in _attsOf(t)) {
      if (!allAtts().contains(a)) dropAtt(a);
    }
    trash.remove(t);
    changed();
  }

  void emptyTrash() {
    for (final t in [...trash]) {
      purgeTrash(t);
    }
  }

  /// 30일 지난 것은 앱을 열 때 비움
  void _sweepTrash() {
    final old = [for (final t in trash) if (now - ((t['at'] as num?)?.toInt() ?? 0) > trashDays * 86400000) t];
    for (final t in old) {
      purgeTrash(t);
    }
  }

  // ── 할 일
  void addTodo(String text, [String day = '']) {
    todos.add(Todo(id: newId(), text: text.trim(), at: now, day: day));
    changed();
  }

  void toggleTodo(Todo t) {
    t.done = !t.done;
    t.doneAt = t.done ? now : 0;
    changed();
  }

  void removeTodo(Todo t) {
    if (todos.any((e) => e.id == t.id) && t.text.trim().isNotEmpty) _toTrash('todo', t.toJson());
    todos.removeWhere((e) => e.id == t.id);
    changed();
  }

  // ── 일정
  void addPlan(String title, String day, [String time = '']) {
    plans.add(Plan(id: newId(), title: title.trim(), day: day, time: time));
    changed();
  }

  void removePlan(Plan p) {
    if (plans.any((e) => e.id == p.id)) _toTrash('plan', p.toJson());
    plans.removeWhere((e) => e.id == p.id);
    changed();
  }

  List<Plan> plansOn(String day) {
    final l = plans.where((p) => p.day == day).toList();
    // 시간 없는 것(하루 일정) 먼저, 그다음 시간순
    l.sort((a, b) => a.time.compareTo(b.time));
    return l;
  }

  // ── 북마크
  void addLink(String name, String url, String grp) {
    links.add(Fav(id: newId(), name: name.trim(), url: fixUrl(url), grp: grp, at: now));
    changed();
  }

  /// 북마크 순서 옮기기 (d = -1 앞으로, 1 뒤로)
  void moveLink(Fav l, int d) {
    final i = links.indexOf(l);
    final j = i + d;
    if (i < 0 || j < 0 || j >= links.length) return;
    links.removeAt(i);
    links.insert(j, l);
    changed();
  }

  // ── 보관함
  Shelf addShelf(String name) {
    final s = Shelf(id: newId(), name: name.trim());
    shelves.add(s);
    changed();
    return s;
  }

  void addKeep(Shelf s, String title, String body) {
    s.items.insert(0, Keep(id: newId(), title: title.trim(), body: body.trim(), at: now));
    changed();
  }

  // ── 처음 깔았을 때 보이는 안내
  void _seed() {
    final n = DateTime.now();
    final t = n.millisecondsSinceEpoch;
    memos.addAll([
      Memo(id: newId(), text: tr('아임노트에 오신 걸 환영해요.\n떠오르는 것을 위 칸에 탁 적으면 여기에 쌓입니다.'), at: t - 3 * 60000, pin: true),
      Memo(id: newId(), text: tr('메모를 누르면 고치거나, 할 일·일정·보관함으로 보낼 수 있어요.'), at: t - 2 * 60000),
      Memo(id: newId(), text: tr('아래 막대와 오른쪽 위 메뉴(≡)로 다른 기능을 오갑니다.'), at: t - 60000),
    ]);
    todos.addAll([
      Todo(id: newId(), text: tr('첫 메모 적어 보기'), at: t - 3000),
      Todo(id: newId(), text: tr('보관함에 자주 꺼내 보는 것 넣기'), at: t - 2000),
      Todo(id: newId(), text: tr('아임노트 설치하기'), at: t - 4000, done: true, doneAt: t - 1000),
    ]);
    plans.addAll([
      Plan(id: newId(), title: tr('아임노트 쓰기 시작한 날'), day: ymd(n)),
    ]);
    annivs.addAll([
      Anniv(id: newId(), title: tr('아임노트 시작한 날'), day: ymd(n), yearly: true),
      Anniv(id: newId(), title: tr('새해 첫날'), day: '${n.year + 1}-01-01', yearly: true),
      Anniv(id: newId(), title: tr('설날'), day: '2000-01-01', yearly: true, lunar: true),
    ]);
    alarms.addAll([
      Alarm(id: newId(), hour: 7, min: 0, label: tr('아침'), days: [1, 2, 3, 4, 5], on: false),
    ]);
    shelves.addAll([
      Shelf(id: newId(), name: tr('자주 꺼내 보는 것'), items: [
        Keep(id: newId(), title: tr('이렇게 써 보세요'), body: tr('지우지 않고 계속 두고 볼 것을 넣는 곳입니다.\n오른쪽 단추를 누르면 내용이 바로 복사돼요.'), at: t),
      ]),
      Shelf(id: newId(), name: tr('번호·계정')),
    ]);
  }
}

final store = Store();
