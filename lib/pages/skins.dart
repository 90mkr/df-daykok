// 테마 고르기 — 따로 열리는 창. 테마마다 작은 미리보기(썸네일)를 보고 골라 「적용」.
// 미리보기는 skin.dart 값으로 그리므로, 테마를 더하면 여기에도 저절로 나온다.
import 'package:flutter/material.dart';

import '../core/feature.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

Future<void> openSkins(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const SkinsPage()));

class SkinsPage extends StatefulWidget {
  const SkinsPage({super.key});
  @override
  State<SkinsPage> createState() => _SkinsPageState();
}

class _SkinsPageState extends State<SkinsPage> {
  String _pick = store.skin;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kPaper,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 10, 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(tr('테마'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -1.2, height: 1.1)),
                const SizedBox(width: 9),
                Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(tr('{0}가지', [kSkins.length]), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w300, color: kSub))),
                const Spacer(),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: kInk, size: 24)),
              ]),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width >= 700 ? 4 : 2,
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                mainAxisSpacing: 18,
                crossAxisSpacing: 14,
                childAspectRatio: 0.56,
                children: [
                  for (final k in kSkins)
                    GestureDetector(
                      onTap: () => setState(() => _pick = k.id),
                      behavior: HitTestBehavior.opaque,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: _pick == k.id ? kBlue : kLineDark, width: 1), boxShadow: kShadow),
                            child: SkinThumb(k),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Row(children: [
                          Icon(_pick == k.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, size: 17, color: _pick == k.id ? kBlue : kMute),
                          const SizedBox(width: 6),
                          Expanded(child: Text(tr(k.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: _pick == k.id ? FontWeight.w700 : FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                          if (store.skin == k.id) Text(tr('쓰는 중'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kSub)),
                        ]),
                      ]),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
              child: Row(children: [
                Expanded(
                  child: InkBtn(_pick == store.skin ? tr('닫기') : tr('이 테마 적용'), onTap: () {
                    if (_pick != store.skin) store.setSkin(_pick);
                    Navigator.pop(context);
                  }),
                ),
              ]),
            ),
          ]),
        ),
      );
}

/// 테마 미리보기: 겉장·종이·탭·글줄을 작게 그린 것
class SkinThumb extends StatelessWidget {
  final Skin k;
  const SkinThumb(this.k, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final u = w / 100; // 눈금
        final feats = kFeats.take(5).toList();
        Widget bar(double width, Color c, {double hgt = 2.4}) => Container(width: width * u, height: hgt * u, margin: EdgeInsets.only(bottom: 3.2 * u), decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2 * u)));
        return Container(
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [k.cover, k.coverTo ?? k.cover])),
          child: Stack(children: [
            if (k.board != null)
              Positioned(left: -10 * u, top: 3 * u, right: 12 * u, bottom: 3 * u, child: DecoratedBox(decoration: BoxDecoration(color: k.board, borderRadius: BorderRadius.circular(9 * u)))),
            // 탭
            Positioned(
              right: 3 * u,
              top: 26 * u,
              child: Column(children: [
                for (var i = 0; i < feats.length; i++)
                  Container(
                    width: 16 * u,
                    height: (i == 0 ? 9 : 13) * u,
                    margin: EdgeInsets.only(bottom: (k.tabGap * 0.4 + 0.6) * u),
                    decoration: BoxDecoration(color: i == 1 ? k.tabOn : (k.pastelTabs ? feats[i].color : k.tab), borderRadius: BorderRadius.horizontal(right: Radius.circular(k.tabR * 0.3 * u))),
                  ),
              ]),
            ),
            // 종이
            Positioned(
              left: -2,
              top: (k.board != null ? 6 : 4) * u,
              right: 17 * u,
              bottom: (k.board != null ? 7 : 4) * u,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: k.paper, borderRadius: BorderRadius.horizontal(right: Radius.circular(k.paperR * 0.3 * u)), border: Border.all(color: k.line, width: 1)),
                child: Stack(children: [
                  if (k.bandFrom != null) Positioned(top: 0, left: 0, right: 0, height: 30 * u, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [k.bandFrom!, k.bandTo ?? k.bandFrom!])))),
                  if (k.artTop != null) Positioned(top: 0, right: k.artTopRight * 0.26 * u, width: k.artTopW * 0.26 * u, child: Image.asset(k.artTop!, fit: BoxFit.fitWidth)),
                  if (k.artBottom != null) Positioned(bottom: 1 * u, right: 0, width: 46 * u, child: Image.asset(k.artBottom!, fit: BoxFit.fitWidth)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(9 * u, 9 * u, 7 * u, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('29', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 19 * u, fontWeight: FontWeight.w700, height: 1, letterSpacing: -1 * u, color: k.bandFrom != null ? (k.headInk ?? k.ink) : k.ink)),
                      SizedBox(height: 6 * u),
                      Container(height: 11 * u, decoration: BoxDecoration(color: k.field, borderRadius: BorderRadius.circular(3.5 * u), border: Border.all(color: k.lineDark, width: 1))),
                      SizedBox(height: 8 * u),
                      bar(14, k.ink, hgt: 2.8),
                      bar(56, k.ink.withValues(alpha: 0.75)),
                      bar(44, k.mute),
                      SizedBox(height: 4 * u),
                      bar(50, k.ink.withValues(alpha: 0.75)),
                      bar(30, k.mute),
                    ]),
                  ),
                ]),
              ),
            ),
            if (k.clip) Positioned(top: 2 * u, left: 34 * u, child: Container(width: 14 * u, height: 6 * u, decoration: BoxDecoration(color: const Color(0xFFD9B548), borderRadius: BorderRadius.circular(1.5 * u)))),
            if (k.ribbon) Positioned(top: 4 * u, right: 24 * u, child: Container(width: 6 * u, height: 12 * u, color: k.ribbonColor ?? k.red)),
            if (k.rings) Positioned(left: 0, top: 14 * u, bottom: 12 * u, width: 5 * u, child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 0; i < 9; i++) Container(height: 1.8 * u, decoration: BoxDecoration(color: const Color(0xFF9AA0AB), borderRadius: BorderRadius.circular(u)))])),
            SizedBox(width: w, height: h),
          ]),
        );
      });
}
