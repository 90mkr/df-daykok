// 날씨 — 고른 지역의 지금 · 시간별 · 이번 주
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/weather.dart';

/// 홈의 날씨 한 줄을 누르면 아래에서 올라오는 자세히 보기 (따로 탭을 두지 않는다 — 대표님 11-29)
void openWeather(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: const Color(0x551B2437),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (c) => SafeArea(top: false, child: SizedBox(height: MediaQuery.of(c).size.height * 0.84, child: const WeatherPage())),
    );

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  @override
  void initState() {
    super.initState();
    wx.load();
  }

  Future<void> _place() async {
    final p = await showDialog<(String, double, double)>(
      context: context,
      builder: (c) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(tr('어느 지역 날씨를 볼까요?'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        children: [
          for (final p in kPlaces)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, p),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
              child: Text(tr(p.$1), style: TextStyle(fontSize: 15, color: kInk, fontWeight: p.$1 == store.placeName ? FontWeight.w700 : FontWeight.w400)),
            ),
        ],
      ),
    );
    if (p == null) return;
    store.setPlace(p.$1, p.$2, p.$3);
    wx.load(force: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, wx]),
        builder: (ctx, _) {
          final w = wx.data;
          final now = DateTime.now();
          return MediaQuery(
            data: MediaQuery.of(ctx).copyWith(textScaler: const TextScaler.linear(1.2)),
            child: ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 26, kPad, 40),
            children: [
              Head(tr('날씨'),
                  right: GestureDetector(
                    onTap: _place,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 30,
                      padding: const EdgeInsets.only(left: 11, right: 6),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(tr(store.placeName), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: kInk)),
                        const Icon(Icons.expand_more_rounded, size: 17, color: kSub),
                      ]),
                    ),
                  )),
              if (w == null)
                Empty(wx.failed ? tr('날씨를 받아 오지 못했어요.\n인터넷 연결을 확인하고 지역을 다시 눌러 주세요.') : tr('날씨를 받아 오고 있어요…'))
              else ...[
                const SizedBox(height: 26),
                // 지금: 기온을 아주 크게, 나머지는 작게 (쏠림 배치)
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${w.temp.round()}°', textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 84, fontWeight: FontWeight.w700, color: kInk, height: 0.9, letterSpacing: -4)),
                  const SizedBox(width: 14),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(wxInfo(w.code).$2, size: 20, color: kInk),
                        const SizedBox(width: 6),
                        Text(wxInfo(w.code).$1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.5)),
                      ]),
                      const SizedBox(height: 4),
                      Text(tr('체감 {0}° · 습도 {1}% · 바람 {2}m/s', [w.feel.round(), w.humid, w.wind.toStringAsFixed(1)]), style: const TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300)),
                    ]),
                  ),
                ]),
                Sec(tr('시간별')),
                SizedBox(
                  height: 108,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final h in w.hours)
                      SizedBox(
                        width: 52,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(h.at.hour == now.hour && h.at.day == now.day ? tr('지금') : tr('{0}시', [h.at.hour]), style: const TextStyle(fontSize: 11.5, color: kSub)),
                          const SizedBox(height: 7),
                          Icon(wxInfo(h.code).$2, size: 19, color: kInk),
                          const SizedBox(height: 7),
                          Text('${h.temp.round()}°', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: kInk)),
                          Text(h.pop >= 30 ? '${h.pop}%' : ' ', style: const TextStyle(fontSize: 10.5, color: kBlue)),
                        ]),
                      ),
                  ]),
                ),
                Sec(tr('이번 주')),
                for (final d in w.days)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(children: [
                      SizedBox(
                        width: 64,
                        child: Text(ymd(d.day) == ymd(now) ? tr('오늘') : wkLong(d.day), style: TextStyle(fontSize: 13.5, fontWeight: ymd(d.day) == ymd(now) ? FontWeight.w700 : FontWeight.w400, color: kInk)),
                      ),
                      Icon(wxInfo(d.code).$2, size: 18, color: kInk),
                      const SizedBox(width: 8),
                      Expanded(child: Text(wxInfo(d.code).$1, style: const TextStyle(fontSize: 12.5, color: kSub))),
                      if (d.pop >= 30) Padding(padding: const EdgeInsets.only(right: 10), child: Text('${d.pop}%', style: const TextStyle(fontSize: 11.5, color: kBlue))),
                      Text('${d.lo.round()}°', style: const TextStyle(fontSize: 13.5, color: kMute)),
                      const SizedBox(width: 10),
                      SizedBox(width: 30, child: Text('${d.hi.round()}°', textAlign: TextAlign.right, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk))),
                    ]),
                  ),
              ],
            ],
          ),
          );
        },
      );
}
