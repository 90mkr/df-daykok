// 즐겨찾기 — 자주 가는 사이트를 모아 한 번 눌러 열기 (대표님 12-01: 브라우저마다 다르고 찾기 번거로움).
// 사이트는 칸(바둑판)으로: 사이트 그림(파비콘) + 이름. 누르면 열고, 길게 누르면 고치기·옮기기·주소 복사.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// 사이트 열기 (휴대폰 기본 브라우저)
Future<void> openFav(BuildContext context, Fav f) async {
  final u = Uri.tryParse(fixUrl(f.url));
  var ok = false;
  if (u != null) {
    try {
      ok = await launchUrl(u, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('이 주소를 열 수 없어요'))));
  }
}

class LinkPage extends StatefulWidget {
  const LinkPage({super.key});
  @override
  State<LinkPage> createState() => _LinkPageState();
}

class _LinkPageState extends State<LinkPage> {
  String _grp = ''; // 보고 있는 분류 ('' = 전체)

  Future<void> _addGrp() async {
    final name = await askText(context, tr('새 분류'), hint: tr('예: 업무, 관리자, 생활'));
    if (name == null || name.trim().isEmpty) return;
    final n = name.trim();
    if (!store.linkGrps.contains(n)) store.linkGrps.add(n);
    store.changed();
    setState(() => _grp = n);
  }

  Future<void> _editGrp(String g) async {
    final r = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('「$g」', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(c, 'name'), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('이름 바꾸기'), style: TextStyle(fontSize: 15, color: kInk))),
          SimpleDialogOption(onPressed: () => Navigator.pop(c, 'left'), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('앞으로 옮기기'), style: TextStyle(fontSize: 15, color: kInk))),
          SimpleDialogOption(onPressed: () => Navigator.pop(c, 'del'), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('분류 지우기'), style: TextStyle(fontSize: 15, color: kRed))),
        ],
      ),
    );
    if (!mounted || r == null) return;
    final gs = store.linkGrps;
    if (r == 'name') {
      final name = await askText(context, tr('분류 이름'), init: g);
      if (name == null || name.trim().isEmpty || name.trim() == g) return;
      final n = name.trim();
      final i = gs.indexOf(g);
      if (gs.contains(n)) {
        gs.remove(g);
      } else if (i >= 0) {
        gs[i] = n;
      }
      for (final f in store.links) {
        if (f.grp == g) f.grp = n;
      }
      store.changed();
      if (mounted) setState(() => _grp = n);
    } else if (r == 'left') {
      final i = gs.indexOf(g);
      if (i > 0) {
        gs.removeAt(i);
        gs.insert(i - 1, g);
        store.changed();
      }
    } else {
      // 분류만 지우고 사이트는 「전체」에 남긴다
      if (!await confirm(context, tr('「{0}」 분류를 지울까요?\n안에 든 사이트는 지우지 않고 「전체」에 남아요.', [g]))) return;
      gs.remove(g);
      for (final f in store.links) {
        if (f.grp == g) f.grp = '';
      }
      store.changed();
      if (mounted) setState(() => _grp = '');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final gs = store.linkGrps;
          if (_grp.isNotEmpty && !gs.contains(_grp)) _grp = '';
          final list = _grp.isEmpty ? store.links : store.links.where((f) => f.grp == _grp).toList();
          final names = ['', ...gs];

          Widget chip(int i) {
            final g = names[i];
            final on = g == _grp;
            final n = g.isEmpty ? store.links.length : store.links.where((f) => f.grp == g).length;
            return GestureDetector(
              onTap: () => setState(() => _grp = g),
              onLongPress: g.isEmpty ? null : () => _editGrp(g),
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 38,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: on ? kInk : kField,
                  border: Border(
                    top: BorderSide(color: on ? kInk : kLineDark, width: 1),
                    bottom: BorderSide(color: on ? kInk : kLineDark, width: 1),
                    right: BorderSide(color: on ? kInk : kLineDark, width: 1),
                    left: i == 0 ? BorderSide(color: on ? kInk : kLineDark, width: 1) : BorderSide.none,
                  ),
                ),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: g.isEmpty ? tr('전체') : g),
                  TextSpan(text: '  $n', style: TextStyle(fontWeight: FontWeight.w300, color: on ? kOnInk.withValues(alpha: 0.7) : kMute)),
                ]), style: TextStyle(fontSize: 13, fontWeight: on ? FontWeight.w700 : FontWeight.w400, color: on ? kOnInk : kInk, letterSpacing: -0.3)),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('즐겨찾기'), thin: tr('{0}개', [store.links.length])),
              const SizedBox(height: 6),
              Text(tr('자주 가는 사이트, 한 번 눌러 바로 열기'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w300, color: headSub(context), letterSpacing: -0.2)),
              const SizedBox(height: 20),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < names.length; i++) chip(i),
                  GestureDetector(
                    onTap: _addGrp,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 38,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: kField,
                        border: Border(top: BorderSide(color: kLineDark, width: 1), bottom: BorderSide(color: kLineDark, width: 1), right: BorderSide(color: kLineDark, width: 1)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.add_rounded, size: 15, color: kSub),
                        const SizedBox(width: 3),
                        Text(tr('분류'), style: TextStyle(fontSize: 13, color: kSub)),
                      ]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => openSheet(context, FavSheet(grp: _grp)),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(children: [
                    Icon(Icons.add_rounded, size: 18, color: kInk),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_grp.isEmpty ? tr('사이트 추가') : tr('「{0}」에 사이트 추가', [_grp]), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                Empty(tr('아직 넣은 사이트가 없어요.\n주소를 복사해 두고 「사이트 추가」를 누르면 바로 들어가요.'))
              else
                // 한 줄에 네 칸 (넓은 화면은 여섯 칸)
                LayoutBuilder(builder: (context, box) {
                  final per = box.maxWidth >= 600 ? 6 : 4;
                  final w = box.maxWidth / per;
                  return Wrap(children: [for (final f in list) SizedBox(width: w, child: _FavTile(f))]);
                }),
              if (list.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(tr('길게 누르면 고치기·순서 옮기기·주소 복사'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: kMute, letterSpacing: -0.2)),
                ),
            ],
          );
        },
      );
}

/// 사이트 칸: 그림 + 이름
class _FavTile extends StatelessWidget {
  final Fav f;
  const _FavTile(this.f);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openFav(context, f),
        onLongPress: () => openSheet(context, FavSheet(f: f)),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(3, 6, 3, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine, width: 1), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)]),
              child: FavIcon(f, size: 26),
            ),
            const SizedBox(height: 6),
            Text(f.name.isEmpty ? f.host : f.name,
                maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, height: 1.25, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3)),
          ]),
        ),
      );
}

/// 사이트 그림(파비콘). 못 받으면 이름 첫 글자
class FavIcon extends StatelessWidget {
  final Fav f;
  final double size;
  const FavIcon(this.f, {super.key, this.size = 26});
  @override
  Widget build(BuildContext context) {
    final letter = Text((f.name.isEmpty ? f.host : f.name).characters.firstOrNull?.toUpperCase() ?? '?',
        style: TextStyle(fontSize: size * 0.72, height: 1, fontWeight: FontWeight.w600, color: kSub));
    final h = f.host;
    if (h.isEmpty) return letter;
    return Image.network('https://www.google.com/s2/favicons?domain=$h&sz=64',
        width: size, height: size, fit: BoxFit.contain, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => letter);
  }
}

/// 사이트 넣기 · 고치기
class FavSheet extends StatefulWidget {
  final Fav? f;
  final String grp;
  const FavSheet({super.key, this.f, this.grp = ''});
  @override
  State<FavSheet> createState() => _FavSheetState();
}

class _FavSheetState extends State<FavSheet> {
  late final _u = TextEditingController(text: widget.f?.url ?? '');
  late final _n = TextEditingController(text: widget.f?.name ?? '');
  late String _g = widget.f?.grp ?? widget.grp;

  @override
  void initState() {
    super.initState();
    // 새로 넣을 때: 복사해 둔 주소가 있으면 미리 넣어 둔다
    if (widget.f == null) {
      Clipboard.getData('text/plain').then((d) {
        final u = urlIn(d?.text ?? '');
        if (u != null && mounted && _u.text.isEmpty) setState(() => _u.text = u);
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _u.dispose();
    _n.dispose();
    super.dispose();
  }

  void _save() {
    final u = _u.text.trim();
    if (u.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final f = widget.f;
    if (f == null) {
      store.addLink(_n.text, u, _g);
    } else {
      f.url = fixUrl(u);
      f.name = _n.text.trim();
      f.grp = _g;
      store.changed();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.f;
    final gs = store.linkGrps;
    return SheetBody(title: tr('즐겨찾기'), thin: f == null ? tr('사이트 추가') : null, children: [
      Field(controller: _u, hint: tr('주소 (예: naver.com)'), autofocus: f == null),
      const SizedBox(height: 8),
      Field(controller: _n, hint: tr('이름 (비우면 주소로)'), bold: true),
      if (gs.isNotEmpty) ...[
        const SizedBox(height: 14),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final g in ['', ...gs])
            GestureDetector(
              onTap: () => setState(() => _g = g),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: _g == g ? kInk : kField, borderRadius: BorderRadius.circular(20), border: Border.all(color: _g == g ? kInk : kLineDark, width: 1)),
                child: Text(g.isEmpty ? tr('분류 없음') : g, style: TextStyle(fontSize: 13, fontWeight: _g == g ? FontWeight.w700 : FontWeight.w400, color: _g == g ? kOnInk : kInk)),
              ),
            ),
        ]),
      ],
      if (f != null) ...[
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: InkBtn(tr('앞으로'), line: true, onTap: () => store.moveLink(f, -1))),
          const SizedBox(width: 10),
          Expanded(child: InkBtn(tr('뒤로'), line: true, onTap: () => store.moveLink(f, 1))),
          const SizedBox(width: 10),
          Expanded(child: InkBtn(tr('주소 복사'), line: true, onTap: () => copyText(context, f.url, tr('주소를 복사했어요')))),
        ]),
      ],
      const SizedBox(height: 18),
      Row(children: [
        if (f != null) ...[
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () async {
            if (!await confirm(context, tr('「{0}」을(를) 지울까요?', [f.name.isEmpty ? f.host : f.name]))) return;
            store.links.removeWhere((e) => e.id == f.id);
            store.changed();
            if (context.mounted) Navigator.pop(context);
          }),
          const SizedBox(width: 10),
        ],
        Expanded(child: InkBtn(tr('저장'), onTap: _save)),
      ]),
    ]);
  }
}
