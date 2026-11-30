// 할 일 — 적고, 누르면 끝. 끝낸 일은 아래로 접어 둔다.
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});
  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  bool _showDone = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, todoPending]),
        builder: (ctx, _) {
          final open = store.todos.where((t) => !t.done).toList()..sort((a, b) => b.at.compareTo(a.at));
          final done = store.todos.where((t) => t.done).toList()..sort((a, b) => b.doneAt.compareTo(a.doneAt));
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('할 일'), thin: open.isEmpty ? tr('모두 끝냈어요') : tr('{0}개 남음', [open.length])),
              const SizedBox(height: 22),
              QuickInput(hint: tr('할 일 적기'), onSubmit: (t) => store.addTodo(t)),
              const SizedBox(height: 14),
              if (open.isEmpty && done.isEmpty) Empty(tr('할 일이 없어요.\n위 칸에 적으면 여기에 쌓입니다.')),
              for (final t in open) _TodoRow(t),
              if (done.isNotEmpty) ...[
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () => setState(() => _showDone = !_showDone),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(text: tr('끝낸 일 '), style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                        TextSpan(text: '${done.length}', style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                      ]), style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(width: 4),
                      Icon(_showDone ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 18, color: kSub),
                      const SizedBox(width: 8),
                      Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
                    ]),
                  ),
                ),
                if (_showDone) for (final t in done) _TodoRow(t),
              ],
            ],
          );
        },
      );
}

/// 끝냄으로 누른 뒤 목록에서 빠지기 전까지 기다리는 것 (id → 타이머).
/// 누르면 바로 체크·줄긋기만 되고 1.5초 뒤에 빠진다 — 그 사이 한 번 더 누르면 취소 (대표님 11-30: 잘못 눌러도 사라져 버림)
final _pending = <String, Timer>{};
final todoPending = ValueNotifier<int>(0);
bool todoChecked(Todo t) => t.done || _pending.containsKey(t.id);

void tapTodo(BuildContext context, Todo t) {
  final m = ScaffoldMessenger.maybeOf(context);
  // 이미 끝낸 일은 바로 되살린다
  if (t.done) {
    store.toggleTodo(t);
    return;
  }
  // 빠지기 전에 한 번 더 누르면 취소
  final old = _pending.remove(t.id);
  if (old != null) {
    old.cancel();
    todoPending.value++;
    return;
  }
  _pending[t.id] = Timer(const Duration(milliseconds: 1500), () {
    _pending.remove(t.id);
    todoPending.value++;
    if (t.done) return;
    store.toggleTodo(t);
    // 빠진 뒤에도 4초 동안 「되돌리기」
    if (m == null) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      content: Text(tr('끝냈어요 · {0}', [t.text]), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Pretendard', fontSize: 13.5, color: kOnInk)),
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.fromLTRB(20, 0, 70, 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      action: SnackBarAction(
        label: tr('되돌리기'),
        textColor: kOnInk,
        onPressed: () {
          if (t.done) store.toggleTodo(t);
        },
      ),
    ));
  });
  todoPending.value++;
}

class _TodoRow extends StatelessWidget {
  final Todo t;
  const _TodoRow(this.t);
  @override
  Widget build(BuildContext context) {
    final on = todoChecked(t);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: () => tapTodo(context, t),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 14, 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: on ? kInk : kField,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: on ? kInk : kMute, width: 1),
              ),
              child: on ? Icon(Icons.check_rounded, size: 15, color: kOnInk) : null,
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => openSheet(context, TodoSheet(t)),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                ka(t.text),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  letterSpacing: -0.3,
                  fontWeight: on ? FontWeight.w400 : FontWeight.w500,
                  color: on ? kMute : kInk,
                  decoration: on ? TextDecoration.lineThrough : null,
                  decorationColor: kMute,
                ),
              ),
            ),
          ),
        ),
      ]);
  }
}

class TodoSheet extends StatefulWidget {
  final Todo t;
  const TodoSheet(this.t, {super.key});
  @override
  State<TodoSheet> createState() => _TodoSheetState();
}

class _TodoSheetState extends State<TodoSheet> {
  late final _c = TextEditingController(text: widget.t.text);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return SheetBody(title: tr('할 일'), thin: t.done ? tr('끝낸 일') : null, children: [
      Field(controller: _c, minLines: 1, maxLines: 4, hint: tr('할 일')),
      const SizedBox(height: 18),
      Row(children: [
        InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
          store.removeTodo(t);
          Navigator.pop(context);
        }),
        const SizedBox(width: 10),
        Expanded(
          child: InkBtn(tr('저장'), onTap: () {
            final v = _c.text.trim();
            if (v.isEmpty) {
              store.removeTodo(t);
            } else {
              t.text = v;
              store.changed();
            }
            Navigator.pop(context);
          }),
        ),
      ]),
    ]);
  }
}
