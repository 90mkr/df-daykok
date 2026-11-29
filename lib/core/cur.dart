// 통화 — 가계부 금액을 나라에 맞게 읽고 쓴다.
// 금액은 「가장 작은 단위」의 정수로 저장한다 (원·엔은 1원·1엔, 달러·유로는 1센트). 소수로 저장하면 더할 때 끝자리가 틀어진다.
// 통화를 더하려면 kCurs 에 한 줄.
import 'dart:ui' show PlatformDispatcher;

class Cur {
  final String code;
  final String sym; // 기호
  final int dec; // 소수 자리 (원·엔 0, 달러·유로 2)
  final bool before; // 기호가 숫자 앞에 오나
  final bool comma; // 소수점을 쉼표로 쓰나 (1.234,50)
  final String name; // 한국어 이름 (보여 줄 때 tr)
  const Cur(this.code, this.sym, this.dec, this.name, {this.before = true, this.comma = false});

  int get unit {
    var u = 1;
    for (var i = 0; i < dec; i++) {
      u *= 10;
    }
    return u;
  }
}

const kCurs = <Cur>[
  Cur('KRW', '원', 0, '한국 원', before: false),
  Cur('USD', r'$', 2, '미국 달러'),
  Cur('JPY', '¥', 0, '일본 엔'),
  Cur('EUR', '€', 2, '유로', before: false, comma: true),
  Cur('GBP', '£', 2, '영국 파운드'),
  Cur('CAD', r'CA$', 2, '캐나다 달러'),
  Cur('AUD', r'A$', 2, '호주 달러'),
  Cur('TWD', r'NT$', 0, '대만 달러'),
  Cur('HKD', r'HK$', 2, '홍콩 달러'),
  Cur('SGD', r'S$', 2, '싱가포르 달러'),
];

/// 지금 통화
Cur gCur = kCurs.first;

Cur curOf(String code) => kCurs.firstWhere((c) => c.code == code, orElse: () => kCurs.first);

const _byCountry = <String, String>{
  'KR': 'KRW', 'US': 'USD', 'JP': 'JPY', 'GB': 'GBP', 'CA': 'CAD', 'AU': 'AUD', 'TW': 'TWD', 'HK': 'HKD', 'SG': 'SGD',
  // 유로를 쓰는 나라
  'DE': 'EUR', 'FR': 'EUR', 'ES': 'EUR', 'IT': 'EUR', 'NL': 'EUR', 'BE': 'EUR', 'AT': 'EUR', 'PT': 'EUR', 'IE': 'EUR', 'FI': 'EUR', 'GR': 'EUR',
};

/// 처음 켰을 때: 휴대폰 지역(없으면 언어)으로 통화를 짐작한다
String guessCur() {
  final l = PlatformDispatcher.instance.locale;
  final byC = _byCountry[l.countryCode ?? ''];
  if (byC != null) return byC;
  return switch (l.languageCode) { 'ko' => 'KRW', 'ja' => 'JPY', 'de' || 'fr' || 'es' || 'it' => 'EUR', _ => 'USD' };
}

String _group(String digits, String sep) {
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(sep);
    b.write(digits[i]);
  }
  return b.toString();
}

/// 숫자만: 1234567 → 1,234,567 / 123450(센트) → 1,234.50 / 유로식 1.234,50
String won(int n) {
  final c = gCur;
  final a = n.abs();
  final whole = _group((a ~/ c.unit).toString(), c.comma ? '.' : ',');
  final frac = c.dec == 0 ? '' : '${c.comma ? ',' : '.'}${(a % c.unit).toString().padLeft(c.dec, '0')}';
  return '${n < 0 ? '-' : ''}$whole$frac';
}

/// 기호까지: 8,000원 / $12.50 / 12,50 €
String cur(int n) {
  final c = gCur;
  if (c.before) return '${n < 0 ? '-' : ''}${c.sym}${won(n.abs())}';
  return c.code == 'KRW' ? '${won(n)}${c.sym}' : '${won(n)} ${c.sym}';
}

/// 고치는 칸에 넣을 글: 쉼표 없이 (12.50 / 12,50 / 8000)
String editAmt(int n) {
  if (n <= 0) return '';
  final c = gCur;
  if (c.dec == 0) return '$n';
  return '${n ~/ c.unit}${c.comma ? ',' : '.'}${(n % c.unit).toString().padLeft(c.dec, '0')}';
}

/// 적은 숫자 글을 가장 작은 단위 정수로. 못 읽으면 0.
///   소수 자리가 없는 통화: 숫자만 모은다 (8,000 → 8000)
///   있는 통화: 맨 뒤에서 처음 만나는 점·쉼표 뒤가 한두 자리면 소수점으로 본다 (1,234.5 → 123450 / 12,50 → 1250 / 1,200 → 120000)
int parseAmt(String raw) {
  final c = gCur;
  final s = raw.replaceAll(RegExp(r'[^0-9.,]'), '');
  if (s.isEmpty) return 0;
  if (c.dec == 0) return int.tryParse(s.replaceAll(RegExp(r'[.,]'), '')) ?? 0;
  final i = s.lastIndexOf(RegExp(r'[.,]'));
  var whole = s;
  var frac = '';
  if (i >= 0 && s.length - i - 1 <= c.dec && s.length - i - 1 > 0) {
    whole = s.substring(0, i);
    frac = s.substring(i + 1);
  }
  final w = int.tryParse(whole.replaceAll(RegExp(r'[.,]'), '')) ?? 0;
  final f = int.tryParse(frac.padRight(c.dec, '0')) ?? 0;
  return w * c.unit + f;
}
