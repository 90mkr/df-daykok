// 휴지통 (대표님 12-13 밤): 지운 메모·할 일·일정·일기를 30일 두고 되살림.
// 테두리 없이 — 줄 사이 여백과 옅은 채움으로만 나눔.
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

Future<void> openTrash(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrashPage()));

class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  static String kindName(String k) => switch (k) {
        'memo' => tr('메모'),
        'todo' => tr('할 일'),
        'plan' => tr('일정'),
        'diary' => tr('일기'),
        _ => '',
      };

  static String preview(Map<String, dynamic> t) {
    final d = Map<String, dynamic>.from(t['d'] as Map);
    String s(String k) => '${d[k] ?? ''}'.trim();
    switch (t['k']) {
      case 'memo':
        final name = s('name'), text = s('text');
        if (name.isNotEmpty) return text.isEmpty ? name : '$name\n$text';
        if (text.isNotEmpty) return text;
        return (d['atts'] as List? ?? const []).isNotEmpty ? tr('사진·그림 메모') : tr('(빈 메모)');
      case 'todo':
        return s('text');
      case 'plan':
        final day = s('day'), time = s('time');
        return '${s('title')}\n${day.length >= 10 ? '${int.parse(day.substring(5, 7))}.${int.parse(day.substring(8, 10))}' : day}${time.isEmpty ? '' : ' $time'}';
      case 'diary':
        final day = s('day'), text = s('text');
        final head = day.length >= 10 ? tr('{0}월 {1}일 일기', [int.parse(day.substring(5, 7)), int.parse(day.substring(8, 10))]) : tr('일기');
        return text.isEmpty ? head : '$head\n$text';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kPaper,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final list = store.trash;
              return ListView(padding: const EdgeInsets.fromLTRB(kPad, 4, kPadR, 40), children: [
                Row(children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back_rounded, size: 24, color: kInk),
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                  ),
                  const Spacer(),
                  if (list.isNotEmpty)
                    GestureDetector(
                      onTap: () async {
                        if (await confirm(context, tr('휴지통을 비울까요?\n비우면 되살릴 수 없어요.'), yes: tr('비우기'))) store.emptyTrash();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 2, 8),
                        child: Text(tr('모두 비우기'), style: TextStyle(fontSize: 12, color: kRed, fontWeight: FontWeight.w500)),
                      ),
                    ),
                ]),
                const SizedBox(height: 4),
                Head(tr('휴지통'), thin: list.isEmpty ? '' : '${list.length}'),
                const SizedBox(height: 6),
                Text(tr('지운 것은 {0}일 동안 여기 있다가 저절로 비워져요.', [Store.trashDays]), style: TextStyle(fontSize: 10.5, color: kMute, height: 1.4)),
                const SizedBox(height: 18),
                if (list.isEmpty) Empty(tr('휴지통이 비어 있어요.')),
                for (final t in list) _Row(t),
              ]);
            },
          ),
        ),
      );
}

class _Row extends StatelessWidget {
  final Map<String, dynamic> t;
  const _Row(this.t);

  @override
  Widget build(BuildContext context) {
    final at = (t['at'] as num?)?.toInt() ?? 0;
    final gone = DateTime.fromMillisecondsSinceEpoch(at).add(const Duration(days: Store.trashDays));
    final left = (gone.difference(DateTime.now()).inHours / 24).ceil().clamp(0, Store.trashDays);
    final text = TrashPage.preview(t);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
      decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(TrashPage.kindName('${t['k']}'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: kSub)),
              const SizedBox(width: 6),
              Text(tr('{0}일 뒤 사라짐', [left]), style: TextStyle(fontSize: 10, color: kMute)),
            ]),
            const SizedBox(height: 3),
            Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: kInk, height: 1.35)),
          ]),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            store.restoreTrash(t);
            toast(context, tr('{0}(으)로 되살렸어요', [TrashPage.kindName('${t['k']}')]));
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16), boxShadow: kShadow),
            child: Text(tr('되살리기'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kInk)),
          ),
        ),
        IconButton(
          onPressed: () async {
            if (await confirm(context, tr('영영 지울까요?\n되살릴 수 없어요.'), yes: tr('지우기'))) store.purgeTrash(t);
          },
          icon: Icon(Icons.close_rounded, size: 18, color: kMute),
          visualDensity: VisualDensity.compact,
        ),
      ]),
    );
  }
}
