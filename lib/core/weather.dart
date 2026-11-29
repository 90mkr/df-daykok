// 날씨 — 고른 지역의 지금·시간별·이번 주. (시험 단계: 오픈메테오 무료 자료. 유료 출시 전 기상청 자료로 바꾼다)
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'store.dart';

/// 날씨 번호(WMO) → 말·아이콘
(String, IconData) wxInfo(int c) {
  if (c == 0) return (tr('맑음'), Icons.wb_sunny_outlined);
  if (c == 1 || c == 2) return (tr('구름 조금'), Icons.wb_cloudy_outlined);
  if (c == 3) return (tr('흐림'), Icons.cloud_outlined);
  if (c == 45 || c == 48) return (tr('안개'), Icons.blur_on_rounded);
  if (c >= 51 && c <= 57) return (tr('이슬비'), Icons.water_drop_outlined);
  if (c >= 61 && c <= 67) return (tr('비'), Icons.water_drop_outlined);
  if (c >= 71 && c <= 77) return (tr('눈'), Icons.ac_unit_rounded);
  if (c >= 80 && c <= 82) return (tr('소나기'), Icons.water_drop_outlined);
  if (c == 85 || c == 86) return (tr('눈'), Icons.ac_unit_rounded);
  if (c >= 95) return (tr('천둥번개'), Icons.flash_on_outlined);
  return (tr('흐림'), Icons.cloud_outlined);
}

// ── 날씨를 보여 줄 곳 (대표님 11-30): 지금은 한국에서만, 전부 자동 (사용자가 켜거나 고를 것 없음).
// 나중에 해외 날씨 제공처를 붙이면 kWxRegions 에 나라를 더하고, load() 에서 wxRegion() 값에 따라 제공처를 가른다.
const kWxRegions = <String>{'KR'};
String? wxRegionOverride; // 화면 확인용 (?region=US)

/// 날씨를 보여 줄 나라 코드. 보여 주지 않을 곳이면 null.
/// 휴대폰 나라 설정을 먼저 보고, 한국 설정이어도 지금 시각대가 한국(+9시간)이 아니면 한국 밖에 있는 것으로 본다(위치 권한 없이).
String? wxRegion() {
  final o = wxRegionOverride;
  if (o != null) return kWxRegions.contains(o.toUpperCase()) ? o.toUpperCase() : null;
  final l = PlatformDispatcher.instance.locale;
  var c = (l.countryCode ?? '').toUpperCase();
  if (c.isEmpty && l.languageCode == 'ko') c = 'KR'; // 나라 없이 언어만 주는 기기
  if (!kWxRegions.contains(c)) return null;
  if (c == 'KR' && DateTime.now().timeZoneOffset.inMinutes != 540) return null;
  return c;
}

bool get wxOn => wxRegion() != null;

class WxHour {
  final DateTime at;
  final double temp;
  final int code;
  final int pop;
  const WxHour(this.at, this.temp, this.code, this.pop);
}

class WxDay {
  final DateTime day;
  final double hi;
  final double lo;
  final int code;
  final int pop;
  const WxDay(this.day, this.hi, this.lo, this.code, this.pop);
}

class Wx {
  final double temp;
  final double feel;
  final int code;
  final int humid;
  final double wind;
  final List<WxHour> hours;
  final List<WxDay> days;
  const Wx(this.temp, this.feel, this.code, this.humid, this.wind, this.hours, this.days);
}

const kPlaces = <(String, double, double)>[
  ("서울", 37.5665, 126.9780), ("인천", 37.4563, 126.7052), ("인천 송도", 37.3894, 126.6440), ("수원", 37.2636, 127.0286), ("성남", 37.4200, 127.1267),
  ("고양", 37.6584, 126.8320), ("용인", 37.2411, 127.1776), ("부천", 37.5034, 126.7660), ("안산", 37.3219, 126.8309), ("화성", 37.1995, 126.8312),
  ("평택", 36.9921, 127.1128), ("의정부", 37.7381, 127.0338), ("파주", 37.7600, 126.7800), ("춘천", 37.8813, 127.7298), ("원주", 37.3422, 127.9202),
  ("강릉", 37.7519, 128.8761), ("속초", 38.2070, 128.5918), ("대전", 36.3504, 127.3845), ("세종", 36.4800, 127.2890), ("청주", 36.6424, 127.4890),
  ("천안", 36.8151, 127.1139), ("충주", 36.9910, 127.9259), ("전주", 35.8242, 127.1480), ("군산", 35.9676, 126.7366), ("광주", 35.1595, 126.8526),
  ("목포", 34.8118, 126.3922), ("여수", 34.7604, 127.6622), ("순천", 34.9507, 127.4872), ("대구", 35.8714, 128.6014), ("포항", 36.0190, 129.3435),
  ("경주", 35.8562, 129.2247), ("안동", 36.5684, 128.7294), ("구미", 36.1195, 128.3446), ("부산", 35.1796, 129.0756), ("울산", 35.5384, 129.3114),
  ("창원", 35.2281, 128.6811), ("김해", 35.2285, 128.8894), ("양산", 35.3350, 129.0370), ("진주", 35.1800, 128.1076), ("거제", 34.8806, 128.6211),
  ("제주", 33.4996, 126.5312), ("서귀포", 33.2541, 126.5600), ("울릉도", 37.4844, 130.9057),
];

class WxStore extends ChangeNotifier {
  Wx? data;
  bool loading = false;
  bool failed = false;
  String _key = '';
  DateTime _at = DateTime(2000);

  /// 받아 오기 (같은 지역은 20분 안에 다시 받지 않음)
  Future<void> load({bool force = false}) async {
    if (!wxOn) return; // 날씨를 보여 주지 않는 곳에서는 받아 오지도 않는다
    final key = '${store.placeLat},${store.placeLng}';
    if (loading) return;
    if (!force && data != null && key == _key && DateTime.now().difference(_at).inMinutes < 20) return;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final u = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=${store.placeLat}&longitude=${store.placeLng}'
          '&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m'
          '&hourly=temperature_2m,weather_code,precipitation_probability'
          '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max'
          '&wind_speed_unit=ms&timezone=Asia%2FSeoul&forecast_days=7');
      final r = await http.get(u).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('http ${r.statusCode}');
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      double d(dynamic v) => (v as num?)?.toDouble() ?? 0;
      int n(dynamic v) => (v as num?)?.round() ?? 0;
      final c = j['current'] as Map<String, dynamic>;
      final h = j['hourly'] as Map<String, dynamic>;
      final dy = j['daily'] as Map<String, dynamic>;
      final now = DateTime.now();
      final hours = <WxHour>[];
      final ht = h['time'] as List;
      for (var i = 0; i < ht.length && hours.length < 24; i++) {
        final t = DateTime.parse('${ht[i]}');
        if (t.isBefore(now.subtract(const Duration(minutes: 59)))) continue;
        hours.add(WxHour(t, d((h['temperature_2m'] as List)[i]), n((h['weather_code'] as List)[i]), n((h['precipitation_probability'] as List)[i])));
      }
      final days = <WxDay>[];
      final dt = dy['time'] as List;
      for (var i = 0; i < dt.length; i++) {
        days.add(WxDay(DateTime.parse('${dt[i]}'), d((dy['temperature_2m_max'] as List)[i]), d((dy['temperature_2m_min'] as List)[i]), n((dy['weather_code'] as List)[i]),
            n((dy['precipitation_probability_max'] as List)[i])));
      }
      data = Wx(d(c['temperature_2m']), d(c['apparent_temperature']), n(c['weather_code']), n(c['relative_humidity_2m']), d(c['wind_speed_10m']), hours, days);
      _key = key;
      _at = DateTime.now();
    } catch (_) {
      failed = true;
    }
    loading = false;
    notifyListeners();
  }
}

final wx = WxStore();
