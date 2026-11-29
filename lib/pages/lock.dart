// 잠금 — 비밀번호(숫자 네 자리)로 앱 전체 또는 기능별(일기·가계부처럼 남이 보면 곤란한 것)로 잠근다.
// 풀어 둔 것은 앱을 내려놓으면(다른 앱으로 가거나 화면을 끄면) 다시 잠긴다.
// 비밀번호는 이 기기에만 있다. 잊어버리면 찾아 줄 방법이 없다 (로그인이 생기면 그때 되찾기를 붙인다).
import 'package:flutter/material.dart';

import '../core/feature.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// 숫자 네 자리 누르는 판. [onDone] 이 false 를 돌려주면 틀린 것으로 보고 다시 받는다.
class PinPad extends StatefulWidget {
  final String title;
  final String sub;
  final bool Function(String pin) onDone;
  final VoidCallback? onCancel;
  const PinPad({super.key, required this.title, this.sub = '', required this.onDone, this.onCancel});
  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _in = '';
  bool _bad = false;

  void _tap(String d) {
    if (_in.length >= 4) return;
    setState(() {
      _in += d;
      _bad = false;
    });
    if (_in.length == 4) {
      final pin = _in;
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        final ok = widget.onDone(pin);
        if (mounted) {
          setState(() {
            _in = '';
            _bad = !ok;
          });
        }
      });
    }
  }

  @override
  void didUpdateWidget(PinPad old) {
    super.didUpdateWidget(old);
    if (old.title != widget.title) _bad = false;
  }

  Widget _key(String d, {IconData? icon, VoidCallback? onTap}) => Expanded(
        child: GestureDetector(
          onTap: onTap ?? () => _tap(d),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 62,
            child: Center(child: icon != null ? Icon(icon, size: 24, color: kSub) : Text(d, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 27, fontWeight: FontWeight.w400, color: kInk))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.lock_outline_rounded, size: 30, color: kInk),
            const SizedBox(height: 14),
            Text(widget.title, textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.5)),
            const SizedBox(height: 6),
            Text(_bad ? tr('비밀번호가 달라요. 다시 눌러 주세요') : widget.sub, textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13, height: 1.4, color: _bad ? kRed : kSub, fontWeight: FontWeight.w300)),
            const SizedBox(height: 22),
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 4; i++)
                Container(
                  width: 13,
                  height: 13,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(color: i < _in.length ? kInk : null, shape: BoxShape.circle, border: Border.all(color: i < _in.length ? kInk : kMute, width: 1)),
                ),
            ]),
            const SizedBox(height: 22),
            for (final r in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9']
            ])
              Row(children: [for (final d in r) _key(d)]),
            Row(children: [
              widget.onCancel == null ? const Expanded(child: SizedBox()) : _key('', icon: Icons.close_rounded, onTap: widget.onCancel),
              _key('0'),
              _key('', icon: Icons.backspace_outlined, onTap: () => setState(() => _in = _in.isEmpty ? '' : _in.substring(0, _in.length - 1))),
            ]),
          ]),
        ),
      );
}

/// 기능 화면 앞의 문: 잠긴 기능이면 비밀번호를 먼저 받는다
class LockGate extends StatelessWidget {
  final String id;
  final Widget child;
  const LockGate({super.key, required this.id, required this.child});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.hidden(id)) return child;
          return PinPad(
            title: tr('잠긴 {0}', [tr(featOf(id).name)]),
            sub: tr('비밀번호 네 자리를 눌러 주세요'),
            onDone: (p) {
              if (!store.checkPin(p)) return false;
              store.unlock(id);
              return true;
            },
          );
        },
      );
}

/// 앱 전체 잠금 화면
class AppLock extends StatelessWidget {
  const AppLock({super.key});
  @override
  Widget build(BuildContext context) => Material(
        color: kPaper,
        child: SafeArea(
          child: PinPad(
            title: tr(kAppName),
            sub: tr('비밀번호 네 자리를 눌러 주세요'),
            onDone: (p) {
              if (!store.checkPin(p)) return false;
              store.unlockAll();
              return true;
            },
          ),
        ),
      );
}

Future<T?> _pinRoute<T>(BuildContext context, Widget Function(BuildContext) body) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(fullscreenDialog: true, builder: (c) => Scaffold(backgroundColor: kPaper, body: SafeArea(child: body(c)))));

/// 지금 비밀번호를 물어 맞으면 true (잠금을 풀거나 바꾸기 전에)
Future<bool> askPin(BuildContext context) async {
  if (!store.hasPin) return true;
  final ok = await _pinRoute<bool>(
      context,
      (c) => PinPad(
            title: tr('비밀번호 확인'),
            sub: tr('지금 비밀번호 네 자리를 눌러 주세요'),
            onCancel: () => Navigator.pop(c, false),
            onDone: (p) {
              if (!store.checkPin(p)) return false;
              Navigator.pop(c, true);
              return true;
            },
          ));
  return ok == true;
}

/// 새 비밀번호 정하기 (두 번 눌러 맞춰 본다). 정했으면 true
Future<bool> setupPin(BuildContext context) async {
  final ok = await _pinRoute<bool>(context, (c) => const _Setup());
  return ok == true;
}

class _Setup extends StatefulWidget {
  const _Setup();
  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  String? _first;
  @override
  Widget build(BuildContext context) => PinPad(
        title: _first == null ? tr('새 비밀번호') : tr('한 번 더'),
        sub: _first == null ? tr('숫자 네 자리를 정해 주세요') : tr('같은 번호를 한 번 더 눌러 주세요'),
        onCancel: () => Navigator.pop(context, false),
        onDone: (p) {
          if (_first == null) {
            setState(() => _first = p);
            return true;
          }
          if (p != _first) {
            setState(() => _first = null);
            return false;
          }
          store.setPin(p);
          Navigator.pop(context, true);
          return true;
        },
      );
}

/// 설정의 잠금 부분
class LockSettings extends StatefulWidget {
  const LockSettings({super.key});
  @override
  State<LockSettings> createState() => _LockSettingsState();
}

class _LockSettingsState extends State<LockSettings> {
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('잠금'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(height: 3),
        Text(
            ka(store.hasPin
                ? tr('잠근 것은 비밀번호를 눌러야 보입니다. 앱을 내려놓으면 다시 잠겨요. 비밀번호는 이 기기에만 있어서, 잊으면 찾아 드릴 수 없어요.')
                : tr('비밀번호를 정하면 앱 전체나, 일기·가계부처럼 고른 기능만 잠글 수 있어요.')),
            style: TextStyle(fontSize: 11.5, height: 1.4, color: kMute, fontWeight: FontWeight.w300)),
        const SizedBox(height: 8),
        if (!store.hasPin)
          Align(
            alignment: Alignment.centerLeft,
            child: Act(Icons.lock_outline_rounded, tr('비밀번호 정하기'), onTap: () async {
              await setupPin(context);
              if (mounted) setState(() {});
            }),
          )
        else ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            Act(store.lockAll ? Icons.lock_rounded : Icons.lock_open_rounded, tr('앱 전체'), on: store.lockAll, onTap: () async {
              // 푸는 쪽은 비밀번호를 다시 묻는다
              if (store.lockAll && !await askPin(context)) return;
              store.setLockAll(!store.lockAll);
              if (mounted) setState(() {});
            }),
            for (final f in kFeats.where((f) => f.id != 'home' && store.uses(f.id)))
              Act(store.lockIds.contains(f.id) ? Icons.lock_rounded : f.icon, tr(f.name), on: store.lockIds.contains(f.id), onTap: () async {
                if (store.lockIds.contains(f.id) && !await askPin(context)) return;
                store.toggleLock(f.id);
                if (mounted) setState(() {});
              }),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Act(Icons.password_rounded, tr('비밀번호 바꾸기'), onTap: () async {
              if (!await askPin(context) || !context.mounted) return;
              if (await setupPin(context) && context.mounted) toast(context, tr('비밀번호를 바꿨어요'));
            }),
            Act(Icons.no_encryption_outlined, tr('잠금 없애기'), onTap: () async {
              if (!await askPin(context)) return;
              store.clearPin();
              if (mounted) setState(() {});
            }),
          ]),
        ],
      ]);
}
