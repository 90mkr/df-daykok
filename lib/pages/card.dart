// 명함 — 내 명함을 한 번 적어 두고, 디자인을 골라 문자·카톡·메일 등으로 보낸다.
// 보내는 방법 세 가지: 그림(명함 모양 그대로) · 글(전화·주소가 눌리게) · 연락처 파일(받는 사람이 주소록에 바로 저장).
// 간단하게 (대표님 11-29): 디자인 몇 가지 중 고르고, 내 정보와 홈페이지·SNS 몇 개만.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../core/att.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// 명함 디자인 (색은 테마와 상관없이 명함 자체의 것)
class CardLook {
  final String name;
  final Color bg;
  final Color fg;
  final Color sub;
  final Color accent;
  final bool band; // 왼쪽 색 띠
  final bool center; // 가운데 정렬
  const CardLook(this.name, this.bg, this.fg, this.sub, this.accent, {this.band = false, this.center = false});
}

const kCardLooks = <CardLook>[
  CardLook('깔끔', Color(0xFFFFFFFF), Color(0xFF1B2437), Color(0xFF6B7385), Color(0xFF2456E6)),
  CardLook('남색', Color(0xFF1D2B4F), Color(0xFFFFFFFF), Color(0xFFB9C4DD), Color(0xFFE2B45C)),
  CardLook('띠', Color(0xFFFFFFFF), Color(0xFF1B2437), Color(0xFF6B7385), Color(0xFF2F74D0), band: true),
  CardLook('크림', Color(0xFFFBF3E4), Color(0xFF3A2317), Color(0xFF8A7767), Color(0xFFB0794A), center: true),
];

/// 명함 그림 (가로 9 : 세로 5.2). 너비에 맞춰 글자 크기가 따라간다.
class CardView extends StatelessWidget {
  final MyCard c;
  const CardView(this.c, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        final u = w / 100;
        final k = kCardLooks[c.look.clamp(0, kCardLooks.length - 1)];
        TextStyle st(double size, FontWeight wt, Color col, {double ls = -0.2}) => TextStyle(fontFamily: 'Pretendard', fontSize: size * u, fontWeight: wt, color: col, letterSpacing: ls * u * 0.1, height: 1.25, decoration: TextDecoration.none);
        final role = [c.title, c.company].where((e) => e.isNotEmpty).join(' · ');
        Widget line(int i, String t) => Padding(
              padding: EdgeInsets.only(top: 1.3 * u),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                CustomPaint(size: Size(3.6 * u, 3.6 * u), painter: _Mark(i, k.accent)),
                SizedBox(width: 1.8 * u),
                Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: st(3.5, FontWeight.w400, k.fg))),
              ]),
            );
        final contacts = <Widget>[
          if (c.phone.isNotEmpty) line(0, fmtPhone(c.phone)),
          if (c.email.isNotEmpty) line(1, c.email),
          if (c.addr.isNotEmpty) line(2, c.addr),
          for (final l in c.links.where((e) => e.isNotEmpty).take(2)) line(3, l.replaceFirst(RegExp(r'^https?://'), '')),
        ];
        final hasLogo = c.logo.isNotEmpty;
        final head = Column(crossAxisAlignment: k.center ? CrossAxisAlignment.center : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(c.name.isEmpty ? tr('이름') : c.name, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: st(8.2, FontWeight.w700, c.name.isEmpty ? k.sub : k.fg, ls: -3)),
          if (role.isNotEmpty) Padding(padding: EdgeInsets.only(top: 0.8 * u), child: Text(role, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: st(3.7, FontWeight.w300, k.sub))),
        ]);
        return AspectRatio(
          aspectRatio: 9 / 5.2,
          child: Container(
            decoration: BoxDecoration(color: k.bg, borderRadius: BorderRadius.circular(2.2 * u)),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              Positioned.fill(
                child: Row(children: [
                  if (k.band) Container(width: 3.2 * u, color: k.accent),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(7.5 * u, 7 * u, 7 * u, 6.5 * u),
                      child: Column(crossAxisAlignment: k.center ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
                        // 로고가 있으면 이름이 로고와 겹치지 않게 자리를 비운다
                        Padding(padding: EdgeInsets.only(right: hasLogo && !k.center ? 27 * u : 0, left: 0).add(EdgeInsets.symmetric(horizontal: hasLogo && k.center ? 22 * u : 0)), child: head),
                        const Spacer(),
                        if (!k.band && !k.center) Container(width: 9 * u, height: 0.5 * u, color: k.accent, margin: EdgeInsets.only(bottom: 1.6 * u)),
                        ...contacts,
                      ]),
                    ),
                  ),
                ]),
              ),
              // 로고 (오른쪽 위)
              if (hasLogo) Positioned(top: 6.5 * u, right: 7 * u, width: 24 * u, height: 12 * u, child: _Logo(c.logo)),
            ]),
          ),
        );
      });
}

/// 전화번호를 보기 좋게 끊는다 (숫자만 적은 한국 번호일 때만 · 그 밖은 적은 그대로)
String fmtPhone(String s) {
  final t = s.trim();
  if (!RegExp(r'^\d{8,11}$').hasMatch(t)) return t;
  String cut(int a, int b) => '${t.substring(0, a)}-${t.substring(a, b)}-${t.substring(b)}';
  if (t.length == 8 && RegExp(r'^1[5-8]').hasMatch(t)) return '${t.substring(0, 4)}-${t.substring(4)}';
  if (t.startsWith('02')) {
    if (t.length == 9) return cut(2, 5);
    if (t.length == 10) return cut(2, 6);
    return t;
  }
  if (t.startsWith('0')) {
    if (t.length == 10) return cut(3, 6);
    if (t.length == 11) return cut(3, 7);
  }
  return t;
}

/// 명함의 작은 그림 (가는 선으로 직접 그린다 — 그림으로 보낼 때도 빠지지 않게). 0 전화 · 1 메일 · 2 위치 · 3 홈페이지
class _Mark extends CustomPainter {
  final int kind;
  final Color color;
  const _Mark(this.kind, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset o(double x, double y) => Offset(w * x, w * y);
    switch (kind) {
      case 0: // 휴대폰
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(w * 0.27, w * 0.08, w * 0.73, w * 0.92), Radius.circular(w * 0.1)), p);
        canvas.drawLine(o(0.44, 0.76), o(0.56, 0.76), p);
        break;
      case 1: // 봉투
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(w * 0.08, w * 0.2, w * 0.92, w * 0.8), Radius.circular(w * 0.07)), p);
        canvas.drawPath(Path()..moveTo(w * 0.12, w * 0.28)..lineTo(w * 0.5, w * 0.56)..lineTo(w * 0.88, w * 0.28), p);
        break;
      case 2: // 위치 핀
        canvas.drawPath(
            Path()
              ..moveTo(w * 0.5, w * 0.94)
              ..cubicTo(w * 0.3, w * 0.7, w * 0.18, w * 0.56, w * 0.18, w * 0.4)
              ..arcToPoint(o(0.82, 0.4), radius: Radius.circular(w * 0.32))
              ..cubicTo(w * 0.82, w * 0.56, w * 0.7, w * 0.7, w * 0.5, w * 0.94)
              ..close(),
            p);
        canvas.drawCircle(o(0.5, 0.4), w * 0.1, p);
        break;
      default: // 지구 (홈페이지)
        canvas.drawCircle(o(0.5, 0.5), w * 0.41, p);
        canvas.drawLine(o(0.09, 0.5), o(0.91, 0.5), p);
        canvas.drawOval(Rect.fromLTRB(w * 0.32, w * 0.09, w * 0.68, w * 0.91), p);
    }
  }

  @override
  bool shouldRepaint(_Mark old) => old.kind != kind || old.color != color;
}

/// 명함 로고 (칸 안에서 오른쪽 위에 맞춰, 잘리지 않게)
class _Logo extends StatefulWidget {
  final String id;
  const _Logo(this.id);
  @override
  State<_Logo> createState() => _LogoState();
}

class _LogoState extends State<_Logo> {
  late Future<Uint8List?> _f = getAtt(widget.id);
  @override
  void didUpdateWidget(_Logo old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _f = getAtt(widget.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _f,
        builder: (c, s) {
          final b = s.data;
          if (b == null) return const SizedBox.shrink();
          return Image.memory(b, fit: BoxFit.contain, alignment: Alignment.topRight, gaplessPlayback: true, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => const SizedBox.shrink());
        },
      );
}

/// 화면 확인용 예시 로고
Future<String?> demoLogo() async {
  final r = ui.PictureRecorder();
  final cv = Canvas(r);
  cv.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 20, 120, 120), const Radius.circular(26)), Paint()..color = const Color(0xFF2456E6));
  cv.drawCircle(const Offset(60, 80), 30, Paint()..color = const Color(0xFFFFFFFF));
  final tp = TextPainter(text: const TextSpan(text: 'MOA', style: TextStyle(fontSize: 86, fontWeight: FontWeight.w800, color: Color(0xFF1B2437), letterSpacing: -3)), textDirection: TextDirection.ltr)..layout();
  tp.paint(cv, const Offset(140, 26));
  final img = await r.endRecording().toImage(360, 160);
  final d = await img.toByteData(format: ui.ImageByteFormat.png);
  if (d == null) return null;
  return putAtt(d.buffer.asUint8List(), 'p');
}

/// 글로 보낼 때의 내용 (전화·주소가 눌린다)
String cardText(MyCard c) => [
      [c.name, if (c.title.isNotEmpty) c.title].join(' '),
      if (c.company.isNotEmpty) c.company,
      if (c.phone.isNotEmpty) fmtPhone(c.phone),
      if (c.email.isNotEmpty) c.email,
      if (c.addr.isNotEmpty) c.addr,
      ...c.links.where((e) => e.isNotEmpty),
    ].where((e) => e.trim().isNotEmpty).join('\n');

/// 연락처 파일 (받는 사람이 누르면 주소록에 저장)
String cardVcf(MyCard c) {
  String e(String s) => s.replaceAll('\\', '\\\\').replaceAll(',', '\\,').replaceAll(';', '\;').replaceAll('\n', ' ');
  return [
    'BEGIN:VCARD',
    'VERSION:3.0',
    'N:;${e(c.name)};;;',
    'FN:${e(c.name)}',
    if (c.company.isNotEmpty) 'ORG:${e(c.company)}',
    if (c.title.isNotEmpty) 'TITLE:${e(c.title)}',
    if (c.phone.isNotEmpty) 'TEL;TYPE=CELL:${c.phone}',
    if (c.email.isNotEmpty) 'EMAIL:${c.email}',
    if (c.addr.isNotEmpty) 'ADR:;;${e(c.addr)};;;;',
    for (final l in c.links.where((x) => x.isNotEmpty)) 'URL:$l',
    'END:VCARD',
    ''
  ].join('\r\n');
}

class CardPage extends StatefulWidget {
  const CardPage({super.key});
  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends State<CardPage> {
  final _shot = GlobalKey();
  bool _busy = false;

  Future<Uint8List?> _png() async {
    try {
      final o = _shot.currentContext?.findRenderObject();
      if (o is! RenderRepaintBoundary) return null;
      final img = await o.toImage(pixelRatio: 3.2);
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      return d?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _send(String how) async {
    final c = store.card;
    if (c.name.trim().isEmpty) {
      toast(context, tr('이름을 먼저 적어 주세요'));
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (how == 'text') {
        await Share.share(cardText(c));
      } else if (how == 'vcf') {
        await Share.shareXFiles([XFile.fromData(Uint8List.fromList(utf8.encode(cardVcf(c))), mimeType: 'text/vcard', name: '${c.name}.vcf')]);
      } else {
        final b = await _png();
        if (b == null) throw Exception('png');
        // 그림과 함께 글도 붙인다 (받는 앱이 받아 주면 전화·주소가 눌린다)
        await Share.shareXFiles([XFile.fromData(b, mimeType: 'image/png', name: 'card.png')], text: cardText(c));
      }
    } catch (_) {
      if (mounted) {
        // 공유 창을 못 여는 기기: 글을 복사해 둔다
        await copyText(context, cardText(c), tr('공유를 열 수 없어 명함 글을 복사했어요'));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final c = store.card;
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('명함'), thin: c.name.isEmpty ? '' : tr(kCardLooks[c.look.clamp(0, kCardLooks.length - 1)].name)),
              const SizedBox(height: 20),
              // 명함 (누르면 내용 고치기)
              GestureDetector(
                onTap: () => openSheet(context, const CardSheet()),
                child: Container(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1), boxShadow: kShadow),
                  clipBehavior: Clip.antiAlias,
                  child: RepaintBoundary(key: _shot, child: CardView(c)),
                ),
              ),
              const SizedBox(height: 14),
              // 디자인 고르기
              SizedBox(
                height: 46,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < kCardLooks.length; i++)
                    GestureDetector(
                      onTap: () {
                        c.look = i;
                        store.changed();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 78,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(color: kCardLooks[i].bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: c.look == i ? kBlue : kLineDark, width: 1)),
                        clipBehavior: Clip.antiAlias,
                        child: Row(children: [
                          if (kCardLooks[i].band) Container(width: 5, color: kCardLooks[i].accent),
                          Expanded(child: Center(child: Text(tr(kCardLooks[i].name), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: c.look == i ? FontWeight.w700 : FontWeight.w500, color: kCardLooks[i].fg)))),
                        ]),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 22),
              if (c.name.isEmpty) ...[
                Empty(tr('내 명함을 한 번 적어 두면\n문자·카톡·메일로 바로 보낼 수 있어요.')),
                Row(children: [Expanded(child: InkBtn(tr('내 명함 적기'), onTap: () => openSheet(context, const CardSheet())))]),
              ] else ...[
                Row(children: [Expanded(child: InkBtn(_busy ? tr('여는 중') : tr('명함 보내기'), onTap: () => _send('png')))]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Act(Icons.notes_rounded, tr('글로 보내기'), onTap: () => _send('text')),
                  Act(Icons.contact_page_outlined, tr('연락처 파일'), onTap: () => _send('vcf')),
                  Act(Icons.copy_rounded, tr('복사'), onTap: () => copyText(context, cardText(c))),
                  Act(Icons.edit_outlined, tr('내용 고치기'), onTap: () => openSheet(context, const CardSheet())),
                ]),
                const SizedBox(height: 14),
                Text(ka(tr('「명함 보내기」는 명함 그림을, 「글로 보내기」는 전화·주소가 눌리는 글을, 「연락처 파일」은 받는 사람이 주소록에 바로 저장할 수 있는 파일을 보냅니다.')), style: TextStyle(fontSize: 12, height: 1.45, color: kMute, fontWeight: FontWeight.w300)),
              ],
            ],
          );
        },
      );
}

class CardSheet extends StatefulWidget {
  const CardSheet({super.key});
  @override
  State<CardSheet> createState() => _CardSheetState();
}

class _CardSheetState extends State<CardSheet> {
  late final c = store.card;
  late final _name = TextEditingController(text: c.name);
  late final _title = TextEditingController(text: c.title);
  late final _company = TextEditingController(text: c.company);
  late final _phone = TextEditingController(text: c.phone);
  late final _email = TextEditingController(text: c.email);
  late final _addr = TextEditingController(text: c.addr);
  late final _links = [for (var i = 0; i < 4; i++) TextEditingController(text: i < c.links.length ? c.links[i] : '')];

  @override
  void dispose() {
    for (final t in [_name, _title, _company, _phone, _email, _addr, ..._links]) {
      t.dispose();
    }
    super.dispose();
  }

  void _save() {
    c
      ..name = _name.text.trim()
      ..title = _title.text.trim()
      ..company = _company.text.trim()
      ..phone = _phone.text.trim()
      ..email = _email.text.trim()
      ..addr = _addr.text.trim()
      ..links = [for (final l in _links) l.text.trim()].where((e) => e.isNotEmpty).toList();
    store.changed();
    Navigator.pop(context);
  }

  bool _picking = false;

  Future<void> _pickLogo() async {
    if (_picking) return;
    _picking = true;
    try {
      // 줄이기만 하고 다시 눌러 담지 않는다 (바탕이 투명한 로고가 그대로 남게)
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 900);
      final b = await x?.readAsBytes();
      if (b != null) {
        final id = await putAtt(b, 'p');
        if (!mounted) return;
        if (id == null) {
          toast(context, tr('저장하지 못했어요'));
        } else {
          final old = c.logo;
          setState(() => c.logo = id);
          store.changed();
          if (old.isNotEmpty) dropAtt(old);
        }
      }
    } catch (_) {
      if (mounted) toast(context, tr('사진을 불러오지 못했어요'));
    }
    _picking = false;
  }

  void _dropLogo() {
    final old = c.logo;
    setState(() => c.logo = '');
    store.changed();
    if (old.isNotEmpty) dropAtt(old);
  }

  @override
  Widget build(BuildContext context) => SheetBody(title: tr('명함'), thin: tr('내 정보'), children: [
        // 로고
        Row(children: [
          GestureDetector(
            onTap: _pickLogo,
            child: Container(
              width: 92,
              height: 52,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
              alignment: Alignment.center,
              child: c.logo.isEmpty ? Text(tr('로고'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w300, color: kMute)) : AttImage(c.logo, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 12),
          Act(Icons.image_outlined, c.logo.isEmpty ? tr('로고 넣기') : tr('로고 바꾸기'), onTap: _pickLogo),
          if (c.logo.isNotEmpty) ...[const SizedBox(width: 8), Act(Icons.close_rounded, tr('빼기'), onTap: _dropLogo)],
        ]),
        const SizedBox(height: 6),
        Text(tr('로고는 명함 오른쪽 위에 들어갑니다. 바탕이 투명한 그림이 가장 깔끔해요.'), style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w300, color: kMute)),
        const SizedBox(height: 14),
        Field(controller: _name, hint: tr('이름'), bold: true, autofocus: c.name.isEmpty),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Field(controller: _title, hint: tr('직함 (예: 대표)'))),
          const SizedBox(width: 8),
          Expanded(child: Field(controller: _company, hint: tr('회사·가게'))),
        ]),
        const SizedBox(height: 8),
        Field(controller: _phone, hint: tr('전화')),
        const SizedBox(height: 8),
        Field(controller: _email, hint: tr('메일')),
        const SizedBox(height: 8),
        Field(controller: _addr, hint: tr('주소')),
        const SizedBox(height: 16),
        Text(tr('홈페이지·SNS 주소 (네 개까지)'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: kSub)),
        const SizedBox(height: 6),
        for (var i = 0; i < _links.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Field(controller: _links[i], hint: i == 0 ? tr('예: https://내홈페이지.com') : (i == 1 ? tr('예: 인스타그램 주소') : ''))),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: InkBtn(tr('저장'), onTap: _save))]),
      ]);
}
