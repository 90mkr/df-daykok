// 글자마다 모양을 입히는 적는 칸 (대표님 12-12: 고른 글자만 색·크기·굵기 — 참고 앱처럼 「골라서 누르면 바로」)
// 글은 평범한 글자 그대로 두고, 글자마다 「모양 번호」를 따로 들고 다닌다.
// 저장: [[글자 수, {모양}], ...] — 같은 모양이 이어진 곳은 한 묶음.
import 'package:flutter/material.dart';

import 'deco.dart';

/// 글자 모양 하나. 0·'' 은 「기본」
@immutable
class Sty {
  final int lv; // 0 본문 · 1 제목1 · 2 제목2
  final int fs; // 글자 크기 (0 = 단계 기본)
  final bool b, i, u, s;
  final int c; // 글자색 ARGB (0 = 기본)
  final int hl; // 형광펜 ARGB (0 = 없음)
  final String f; // 글꼴 id (deco.dart kPens)
  const Sty({this.lv = 0, this.fs = 0, this.b = false, this.i = false, this.u = false, this.s = false, this.c = 0, this.hl = 0, this.f = ''});

  static const plain = Sty();

  Sty copy({int? lv, int? fs, bool? b, bool? i, bool? u, bool? s, int? c, int? hl, String? f}) =>
      Sty(lv: lv ?? this.lv, fs: fs ?? this.fs, b: b ?? this.b, i: i ?? this.i, u: u ?? this.u, s: s ?? this.s, c: c ?? this.c, hl: hl ?? this.hl, f: f ?? this.f);

  /// 단계(본문·제목)에 따른 기본 크기
  static double baseSize(int lv) => lv == 1 ? 24 : (lv == 2 ? 20 : 16.5);
  double get size => fs > 0 ? fs.toDouble() : baseSize(lv);

  TextStyle apply(TextStyle t) {
    final pen = kPens.firstWhere((p) => p.$1 == f, orElse: () => kPens.first);
    final deco = <TextDecoration>[if (u) TextDecoration.underline, if (s) TextDecoration.lineThrough];
    return t.copyWith(
      fontSize: size * pen.$4,
      fontWeight: (b || lv > 0) ? FontWeight.w700 : null,
      fontStyle: i ? FontStyle.italic : null,
      color: c != 0 ? Color(c) : null,
      backgroundColor: hl != 0 ? Color(hl) : null,
      decoration: deco.isEmpty ? null : TextDecoration.combine(deco),
      decorationColor: c != 0 ? Color(c) : t.color,
      fontFamily: pen.$3,
      height: lv > 0 ? 1.4 : null,
    );
  }

  Map<String, dynamic> toJson() => {if (lv != 0) 'lv': lv, if (fs != 0) 'fs': fs, if (b) 'b': 1, if (i) 'i': 1, if (u) 'u': 1, if (s) 's': 1, if (c != 0) 'c': c, if (hl != 0) 'hl': hl, if (f.isNotEmpty) 'f': f};
  static Sty from(Map j) => Sty(
      lv: (j['lv'] as num?)?.toInt() ?? 0,
      fs: (j['fs'] as num?)?.toInt() ?? 0,
      b: j['b'] != null,
      i: j['i'] != null,
      u: j['u'] != null,
      s: j['s'] != null,
      c: (j['c'] as num?)?.toInt() ?? 0,
      hl: (j['hl'] as num?)?.toInt() ?? 0,
      f: '${j['f'] ?? ''}');

  @override
  bool operator ==(Object o) => o is Sty && o.lv == lv && o.fs == fs && o.b == b && o.i == i && o.u == u && o.s == s && o.c == c && o.hl == hl && o.f == f;
  @override
  int get hashCode => Object.hash(lv, fs, b, i, u, s, c, hl, f);
}

class RichCtl extends TextEditingController {
  /// 글자마다 모양 (text 와 길이가 같다)
  List<Sty> sty;

  /// 이제 적을 글자의 모양 (모양을 고른 뒤 바로 적으면 이것으로)
  Sty typing = Sty.plain;
  int _typingAt = -1; // typing 을 고른 자리 — 커서가 다른 데로 가면 앞 글자 모양을 따름

  RichCtl({String text = '', List? runs}) : sty = _unpack(text.length, runs), super(text: text);

  static List<Sty> _unpack(int n, List? runs) {
    final out = <Sty>[];
    for (final r in runs ?? const []) {
      if (r is! List || r.length < 2) continue;
      final k = (r[0] as num).toInt();
      final s = r[1] is Map ? Sty.from(r[1] as Map) : Sty.plain;
      for (var j = 0; j < k && out.length < n; j++) {
        out.add(s);
      }
    }
    while (out.length < n) {
      out.add(Sty.plain);
    }
    return out;
  }

  /// 저장할 모양 묶음 (모두 기본이면 null)
  List? get runs {
    if (sty.every((s) => s == Sty.plain)) return null;
    final out = [];
    var i = 0;
    while (i < sty.length) {
      var j = i;
      while (j < sty.length && sty[j] == sty[i]) {
        j++;
      }
      out.add([j - i, sty[i].toJson()]);
      i = j;
    }
    return out;
  }

  Sty _before(int at) => at > 0 && at <= sty.length ? sty[at - 1] : (sty.isNotEmpty && at == 0 ? sty.first : Sty.plain);

  @override
  set value(TextEditingValue v) {
    final old = text, nt = v.text;
    if (old != nt) {
      // 바뀐 곳만 찾아 그 자리의 모양을 고쳐 끼운다 (한글 조합 중에도 같은 방식)
      var a = 0;
      final m = old.length < nt.length ? old.length : nt.length;
      while (a < m && old.codeUnitAt(a) == nt.codeUnitAt(a)) {
        a++;
      }
      var b = 0;
      while (b < m - a && old.codeUnitAt(old.length - 1 - b) == nt.codeUnitAt(nt.length - 1 - b)) {
        b++;
      }
      final add = nt.length - a - b;
      final use = _typingAt == a || _typingAt == old.length - b ? typing : _before(a);
      if (sty.length != old.length) sty = _unpack(old.length, runs);
      sty.replaceRange(a, old.length - b, List.filled(add < 0 ? 0 : add, use));
      if (_typingAt >= 0 && add > 0) _typingAt = a + add; // 이어서 적어도 고른 모양 그대로
    } else if (v.selection != selection && v.selection.isCollapsed && v.selection.baseOffset != _typingAt) {
      // 커서만 옮겼다: 앞 글자 모양을 따라 적는다
      _typingAt = -1;
      typing = _before(v.selection.baseOffset);
    }
    super.value = v;
  }

  /// 고른 곳(없으면 앞으로 적을 글자)에 모양을 입힌다
  void restyle(Sty Function(Sty) f) {
    final sel = selection;
    if (sel.isValid && !sel.isCollapsed) {
      for (var k = sel.start; k < sel.end && k < sty.length; k++) {
        sty[k] = f(sty[k]);
      }
    }
    typing = f(sel.isValid && !sel.isCollapsed ? _before(sel.end) : typing);
    _typingAt = sel.isValid ? sel.end : text.length;
    notifyListeners();
  }

  /// 지금 고른 곳(또는 적을 곳)의 모양 — 도구 판에 불 켜기용
  Sty get here {
    final sel = selection;
    if (sel.isValid && !sel.isCollapsed && sel.start < sty.length) return sty[sel.start];
    return typing;
  }

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final base = style ?? const TextStyle();
    if (sty.length != text.length) sty = _unpack(text.length, runs);
    final comp = withComposing && value.isComposingRangeValid ? value.composing : TextRange.empty;
    final kids = <TextSpan>[];
    var i = 0;
    while (i < text.length) {
      var j = i + 1;
      bool inC(int k) => k >= comp.start && k < comp.end;
      while (j < text.length && sty[j] == sty[i] && inC(j) == inC(i)) {
        j++;
      }
      var t = sty[i].apply(base);
      if (inC(i)) t = t.copyWith(decoration: TextDecoration.underline);
      kids.add(TextSpan(text: text.substring(i, j), style: t));
      i = j;
    }
    return TextSpan(style: base, children: kids);
  }
}
