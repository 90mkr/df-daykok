// 데이콕 자료 — 지금은 이 기기 안에만 저장한다 (PC·휴대폰 맞추기는 다음 단계)
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── 날짜 도우미
const kWeek = ['월', '화', '수', '목', '금', '토', '일'];
String two(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
DateTime parseYmd(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String wk(DateTime d) => kWeek[d.weekday - 1];
String hm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 오늘·어제·내일, 아니면 「11월 27일」 (해가 다르면 해도)
String dayLabel(DateTime d, DateTime now) {
  final diff = dayOnly(d).difference(dayOnly(now)).inDays;
  if (diff == 0) return '오늘';
  if (diff == -1) return '어제';
  if (diff == 1) return '내일';
  return d.year == now.year ? '${d.month}월 ${d.day}일' : '${d.year}년 ${d.month}월 ${d.day}일';
}

/// 한글이 낱말 중간에서 줄바꿈되지 않게 (낱말 안 글자 사이에 「붙임표」를 넣음). 화면에 보여 줄 때만 쓴다.
/// 주소·키처럼 아주 긴 낱말은 그대로 둔다 (칸을 넘치지 않게).
String ka(String s) => s.replaceAllMapped(RegExp(r'\S+'), (m) {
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
  Memo({required this.id, required this.text, required this.at, this.pin = false});
  DateTime get time => DateTime.fromMillisecondsSinceEpoch(at);
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'at': at, 'pin': pin};
  static Memo from(Map<String, dynamic> j) =>
      Memo(id: '${j['id']}', text: '${j['text'] ?? ''}', at: (j['at'] as num?)?.toInt() ?? 0, pin: j['pin'] == true);
}

class Todo {
  String id;
  String text;
  bool done;
  int at;
  int doneAt;
  Todo({required this.id, required this.text, required this.at, this.done = false, this.doneAt = 0});
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done, 'at': at, 'doneAt': doneAt};
  static Todo from(Map<String, dynamic> j) => Todo(
      id: '${j['id']}',
      text: '${j['text'] ?? ''}',
      at: (j['at'] as num?)?.toInt() ?? 0,
      done: j['done'] == true,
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

class Store extends ChangeNotifier {
  static const _key = 'dk_data_v1';
  final memos = <Memo>[];
  final todos = <Todo>[];
  final plans = <Plan>[];
  final shelves = <Shelf>[];
  SharedPreferences? _sp;
  int _seq = 0;
  bool sky = false; // 바탕: 하늘·구름 (기본은 흰색)

  void setSky(bool v) {
    sky = v;
    try {
      _sp?.setBool('dk_sky', v);
    } catch (_) {}
    notifyListeners();
  }

  String newId() => '${DateTime.now().millisecondsSinceEpoch}_${_seq++}';
  int get now => DateTime.now().millisecondsSinceEpoch;

  Future<void> load() async {
    try {
      _sp = await SharedPreferences.getInstance();
      sky = _sp!.getBool('dk_sky') ?? false;
      final raw = _sp!.getString(_key);
      if (raw == null || raw.isEmpty) {
        _seed();
        _save();
      } else {
        _read(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      }
    } catch (_) {
      if (memos.isEmpty && shelves.isEmpty) _seed();
    }
    notifyListeners();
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
  }

  Map<String, dynamic> dump() => {
        'app': 'daykok',
        'v': 1,
        'memos': [for (final e in memos) e.toJson()],
        'todos': [for (final e in todos) e.toJson()],
        'plans': [for (final e in plans) e.toJson()],
        'shelves': [for (final e in shelves) e.toJson()],
      };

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
  }

  // ── 메모
  Memo addMemo(String text) {
    final m = Memo(id: newId(), text: text.trim(), at: now);
    memos.add(m);
    changed();
    return m;
  }

  void removeMemo(Memo m) {
    memos.removeWhere((e) => e.id == m.id);
    changed();
  }

  // ── 할 일
  void addTodo(String text) {
    todos.add(Todo(id: newId(), text: text.trim(), at: now));
    changed();
  }

  void toggleTodo(Todo t) {
    t.done = !t.done;
    t.doneAt = t.done ? now : 0;
    changed();
  }

  void removeTodo(Todo t) {
    todos.removeWhere((e) => e.id == t.id);
    changed();
  }

  // ── 일정
  void addPlan(String title, String day, [String time = '']) {
    plans.add(Plan(id: newId(), title: title.trim(), day: day, time: time));
    changed();
  }

  void removePlan(Plan p) {
    plans.removeWhere((e) => e.id == p.id);
    changed();
  }

  List<Plan> plansOn(String day) {
    final l = plans.where((p) => p.day == day).toList();
    // 시간 없는 것(하루 일정) 먼저, 그다음 시간순
    l.sort((a, b) => a.time.compareTo(b.time));
    return l;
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
      Memo(id: newId(), text: '데이콕에 오신 걸 환영해요.\n떠오르는 것을 위 칸에 탁 적으면 여기에 쌓입니다.', at: t - 3 * 60000, pin: true),
      Memo(id: newId(), text: '메모를 누르면 고치거나, 할 일·일정·보관함으로 보낼 수 있어요.', at: t - 2 * 60000),
      Memo(id: newId(), text: '오른쪽 색인 탭으로 할 일, 일정, 보관함을 오갑니다.', at: t - 60000),
    ]);
    todos.addAll([
      Todo(id: newId(), text: '첫 메모 적어 보기', at: t - 3000),
      Todo(id: newId(), text: '보관함에 자주 꺼내 보는 것 넣기', at: t - 2000),
      Todo(id: newId(), text: '데이콕 설치하기', at: t - 4000, done: true, doneAt: t - 1000),
    ]);
    plans.addAll([
      Plan(id: newId(), title: '데이콕 쓰기 시작한 날', day: ymd(n)),
    ]);
    shelves.addAll([
      Shelf(id: newId(), name: '자주 꺼내 보는 것', items: [
        Keep(id: newId(), title: '이렇게 써 보세요', body: '지우지 않고 계속 두고 볼 것을 넣는 곳입니다.\n오른쪽 단추를 누르면 내용이 바로 복사돼요.', at: t),
      ]),
      Shelf(id: newId(), name: '번호·계정'),
    ]);
  }
}

final store = Store();
