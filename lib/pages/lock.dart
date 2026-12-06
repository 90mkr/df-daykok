// 잠금 — 비밀번호(숫자 네 자리)로 앱 전체 또는 기능별(일기·가계부처럼 남이 보면 곤란한 것)로 잠근다.
// 풀어 둔 것은 앱을 내려놓으면(다른 앱으로 가거나 화면을 끄면) 다시 잠긴다.
// 비밀번호는 이 기기에만 있다. 처음 정할 때 안내 페이지 + 「복구 코드」(12자리)를 한 번 보여 주고 적어 두게 한다 (대표님 11-30).
// 비밀번호를 잊으면 복구 코드로 새로 정한다. 메일로 받기는 로그인·서버가 생기면 붙인다.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/bio.dart';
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
  final VoidCallback? onForgot; // 「비밀번호를 잊었어요」
  final Future<void> Function()? onBio; // 지문으로 풀기 (켜 둔 사람만, 처음 뜰 때 한 번 저절로 묻는다)
  const PinPad({super.key, required this.title, this.sub = '', required this.onDone, this.onCancel, this.onForgot, this.onBio});
  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _in = '';
  bool _bad = false;

  @override
  void initState() {
    super.initState();
    if (widget.onBio != null) WidgetsBinding.instance.addPostFrameCallback((_) => widget.onBio!());
  }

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
              widget.onCancel != null
                  ? _key('', icon: Icons.close_rounded, onTap: widget.onCancel)
                  : (widget.onBio != null ? _key('', icon: Icons.fingerprint_rounded, onTap: () => widget.onBio!()) : const Expanded(child: SizedBox())),
              _key('0'),
              _key('', icon: Icons.backspace_outlined, onTap: () => setState(() => _in = _in.isEmpty ? '' : _in.substring(0, _in.length - 1))),
            ]),
            if (widget.onForgot != null)
              GestureDetector(
                onTap: widget.onForgot,
                behavior: HitTestBehavior.opaque,
                child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 6), child: Text(tr('비밀번호를 잊었어요'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13, color: kSub, decoration: TextDecoration.underline, decorationColor: kMute))),
              ),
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
            onForgot: () => forgotPin(context),
            onBio: store.bio
                ? () async {
                    if (await bioAuth()) store.unlock(id);
                  }
                : null,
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
            onForgot: () => forgotPin(context),
            onBio: store.bio
                ? () async {
                    if (await bioAuth()) store.unlockAll();
                  }
                : null,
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
            onForgot: () async {
              if (await forgotPin(c) && c.mounted) Navigator.pop(c, true);
            },
          ));
  return ok == true;
}

/// 새 비밀번호 정하기 (두 번 눌러 맞춰 본다). 정했으면 true.
/// 처음 정할 때는 안내 페이지를 먼저 보여 주고, 다 정하면 복구 코드를 만들어 보여 준다.
Future<bool> setupPin(BuildContext context) async {
  final first = !store.hasPin;
  if (first) {
    final go = await Navigator.of(context).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const _PinGuide()));
    if (go != true || !context.mounted) return false;
  }
  final ok = await _pinRoute<bool>(context, (c) => const _Setup());
  if (ok == true && !store.hasRecovery && context.mounted) await showRecovery(context);
  return ok == true;
}

/// 비밀번호를 잊었을 때: 복구 코드를 받아 맞으면 새 비밀번호를 정한다. 풀렸으면 true
Future<bool> forgotPin(BuildContext context) async {
  if (!store.hasRecovery) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(tr('복구 코드가 없어요'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        content: Text(
            ka(tr('이 폰에는 복구 코드가 만들어져 있지 않아 비밀번호를 풀 수 없어요. 비밀번호는 이 폰에만 있어 아임노트도 알 수 없습니다.\n\n앱을 지웠다 다시 깔면 잠금이 풀리지만 자료도 함께 지워집니다. 백업 파일이 있다면 다시 깐 뒤 「복구하기」로 되살릴 수 있어요.')),
            style: TextStyle(fontSize: 13.5, height: 1.5, color: kInk)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('확인'), style: TextStyle(color: kInk, fontWeight: FontWeight.w700)))],
      ),
    );
    return false;
  }
  final code = await askText(context, tr('복구 코드 넣기'), hint: 'XXXX-XXXX-XXXX');
  if (code == null || code.isEmpty || !context.mounted) return false;
  if (!store.checkRecovery(code)) {
    toast(context, tr('복구 코드가 달라요'));
    return false;
  }
  final ok = await _pinRoute<bool>(context, (c) => const _Setup());
  if (ok != true) return false;
  store.unlockAll();
  for (final id in store.lockIds) {
    store.unlock(id);
  }
  if (context.mounted) toast(context, tr('새 비밀번호로 바꿨어요'));
  return true;
}

const _abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // 헷갈리는 0·O·1·I 는 뺌

/// 복구 코드를 새로 만들어 저장하고 보여 준다 (예전 코드는 못 쓰게 됨)
Future<void> showRecovery(BuildContext context) async {
  final r = Random.secure();
  final raw = [for (var i = 0; i < 12; i++) _abc[r.nextInt(_abc.length)]].join();
  final code = '${raw.substring(0, 4)}-${raw.substring(4, 8)}-${raw.substring(8)}';
  store.setRecovery(code);
  await Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => _RecoveryPage(code)));
}

Widget _guideLine(String n, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1, right: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(5)),
          child: Text(n, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3)),
            const SizedBox(height: 3),
            Text(ka(body), style: TextStyle(fontSize: 13, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
          ]),
        ),
      ]),
    );

Widget _bigBtn(String label, VoidCallback? onTap) => GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: onTap == null ? kOff : kBlue, borderRadius: BorderRadius.circular(9)),
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.3)),
      ),
    );

/// 비밀번호를 처음 정하기 전 안내 페이지
class _PinGuide extends StatelessWidget {
  const _PinGuide();
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kPaper,
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 30), children: [
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(onTap: () => Navigator.pop(context, false), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.fromLTRB(0, 8, 16, 8), child: Icon(Icons.close_rounded, size: 24, color: kInk))),
            ),
            const SizedBox(height: 6),
            Icon(Icons.lock_outline_rounded, size: 30, color: kBlue),
            const SizedBox(height: 10),
            Text(tr('잠금 비밀번호를 정하기 전에'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.7)),
            const SizedBox(height: 6),
            Text(ka(tr('비밀번호는 이 폰에만 저장되고, 아임노트도 알 수 없어요. 그래서 잊었을 때를 미리 준비해 두어야 합니다.')), style: TextStyle(fontSize: 13.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
            const SizedBox(height: 22),
            _guideLine('1', tr('숫자 네 자리를 두 번 누릅니다'), tr('생일·1234처럼 남이 짐작하기 쉬운 번호는 피하세요.')),
            _guideLine('2', tr('복구 코드를 꼭 적어 둡니다'), tr('정하고 나면 12자리 복구 코드가 한 번 나옵니다. 비밀번호를 잊었을 때 이 코드로 새로 정할 수 있어요. 캡처하거나 수첩에 적어 두세요.')),
            _guideLine('3', tr('백업도 해 둡니다'), tr('비밀번호와 복구 코드를 모두 잊으면 앱을 다시 깔아야 하고, 그때 자료가 지워집니다. 백업 파일이 있으면 되살릴 수 있어요.')),
            Container(
              margin: const EdgeInsets.only(top: 6, bottom: 22),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(color: kRed.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(9), border: Border.all(color: kRed.withValues(alpha: 0.25), width: 1)),
              child: Text(ka(tr('비밀번호를 메일로 받는 기능은 아직 없어요. 로그인 기능이 생기면 함께 붙일 예정입니다.')), style: TextStyle(fontSize: 12.5, height: 1.45, color: kInk)),
            ),
            _bigBtn(tr('알겠어요, 비밀번호 정하기'), () => Navigator.pop(context, true)),
          ]),
        ),
      );
}

/// 복구 코드를 보여 주는 페이지 — 적어 뒀다고 표시해야 닫힌다
class _RecoveryPage extends StatefulWidget {
  final String code;
  const _RecoveryPage(this.code);
  @override
  State<_RecoveryPage> createState() => _RecoveryPageState();
}

class _RecoveryPageState extends State<_RecoveryPage> {
  bool _saved = false;
  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _saved,
        child: Scaffold(
          backgroundColor: kPaper,
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(22, 30, 22, 30), children: [
              Icon(Icons.key_rounded, size: 30, color: kBlue),
              const SizedBox(height: 10),
              Text(tr('복구 코드'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.7)),
              const SizedBox(height: 6),
              Text(ka(tr('비밀번호를 잊었을 때 이 코드로 새 비밀번호를 정할 수 있어요. 지금 한 번만 보여 드립니다.')), style: TextStyle(fontSize: 13.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 22),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kBlue, width: 1), boxShadow: kShadow),
                child: SelectableText(widget.code, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk, letterSpacing: 2, fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.center,
                child: Act(Icons.copy_rounded, tr('복사하기'), onTap: () async {
                  await Clipboard.setData(ClipboardData(text: widget.code));
                  if (context.mounted) toast(context, tr('복구 코드를 복사했어요. 메모장 등 다른 곳에 붙여 두세요.'));
                }),
              ),
              const SizedBox(height: 18),
              for (final l in [
                tr('화면을 캡처하거나 수첩에 적어 두세요.'),
                tr('이 앱 안(메모·보관함)에만 적어 두면, 잠겼을 때 볼 수 없어요.'),
                tr('복구 코드는 설정 → 잠금에서 새로 만들 수 있어요. 새로 만들면 예전 코드는 못 씁니다.'),
              ])
                Padding(padding: const EdgeInsets.only(bottom: 5), child: Text('· ${ka(l)}', style: TextStyle(fontSize: 13, height: 1.45, color: kInk))),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => setState(() => _saved = !_saved),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(color: _saved ? kBlue : kField, borderRadius: BorderRadius.circular(5), border: Border.all(color: _saved ? kBlue : kMute, width: 1)),
                      child: _saved ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tr('복구 코드를 안전한 곳에 적어 두었어요'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kInk))),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              _bigBtn(tr('확인'), _saved ? () => Navigator.pop(context) : null),
            ]),
          ),
        ),
      );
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
                ? tr('잠근 것은 비밀번호를 눌러야 보입니다. 앱을 내려놓으면 다시 잠겨요. 비밀번호를 잊으면 복구 코드로 새로 정할 수 있어요.')
                : tr('비밀번호를 정하면 앱 전체나, 일기·입출금처럼 고른 기능만 잠글 수 있어요.')),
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
          // 지문으로 풀기 (휴대폰에 지문이 등록돼 있을 때만 보임)
          FutureBuilder<bool>(
            future: bioAvailable(),
            builder: (context, snap) {
              if (snap.data != true) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Act(Icons.fingerprint_rounded, store.bio ? tr('지문으로 풀기 켜짐') : tr('지문으로도 풀기'), on: store.bio, onTap: () async {
                  if (store.bio) {
                    store.setBio(false);
                  } else {
                    // 켤 때 한 번 지문을 대 보게 한다
                    if (!await bioAuth()) return;
                    store.setBio(true);
                  }
                  if (mounted) setState(() {});
                }),
              );
            },
          ),
          if (!store.hasRecovery) ...[
            const SizedBox(height: 10),
            Text(ka(tr('복구 코드가 아직 없어요. 비밀번호를 잊으면 풀 수 없으니 「복구 코드 만들기」를 꼭 눌러 주세요.')), style: TextStyle(fontSize: 12, height: 1.4, color: kRed, fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Act(Icons.password_rounded, tr('비밀번호 바꾸기'), onTap: () async {
              if (!await askPin(context) || !context.mounted) return;
              if (await setupPin(context) && context.mounted) toast(context, tr('비밀번호를 바꿨어요'));
            }),
            Act(Icons.key_rounded, store.hasRecovery ? tr('복구 코드 새로 만들기') : tr('복구 코드 만들기'), color: store.hasRecovery ? null : kRed, onTap: () async {
              if (!await askPin(context) || !context.mounted) return;
              await showRecovery(context);
              if (mounted) setState(() {});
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
