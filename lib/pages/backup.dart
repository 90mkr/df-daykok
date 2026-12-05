// 백업하기 · 복구하기 (대표님 11-30: 이 앱은 전부 개인 자료라 저장·복구가 가장 중요 — 슬쩍 누르는 단추가 아니라 페이지 하나로, 설명·주의를 꼼꼼히).
// 백업 = 적어 둔 것 전체 + 사진·필기·명함 로고를 파일 하나로 만들어 휴대폰 공유 창으로 넘긴다(드라이브·마이박스·카톡·내 파일).
// 복구 = 그 파일을 골라 미리 보고 되살린다. 되살리기 직전 지금 자료를 이 폰에 한 벌 남겨 되돌릴 수 있게 한다.
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/backup.dart';
import '../core/files.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'lock.dart';

Future<void> openBackup(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BackupPage()));
Future<void> openRestore(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RestorePage()));

String _when(int ms) {
  if (ms == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}.${two(d.month)}.${two(d.day)} ${hm(d)}';
}

/// 마지막 백업이 며칠 전인가 (오늘이면 0)
int backupDays() => store.lastBackup == 0 ? -1 : DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(store.lastBackup)).inDays;

// ── 공통 틀 ────────────────────────────────────────────

class _Page extends StatelessWidget {
  final String title;
  final String sub;
  final List<Widget> children;
  const _Page({required this.title, required this.sub, required this.children});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kPaper,
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                behavior: HitTestBehavior.opaque,
                child: Padding(padding: const EdgeInsets.fromLTRB(0, 8, 16, 8), child: Icon(Icons.arrow_back_rounded, size: 24, color: kInk)),
              ),
            ),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.8, height: 1.2)),
            const SizedBox(height: 4),
            Text(ka(sub), style: TextStyle(fontSize: 13.5, height: 1.4, color: kSub, fontWeight: FontWeight.w300)),
            const SizedBox(height: 18),
            ...children,
          ]),
        ),
      );
}

class _Card extends StatelessWidget {
  final Widget child;
  final Color? tint;
  final EdgeInsets pad;
  const _Card({required this.child, this.tint, this.pad = const EdgeInsets.fromLTRB(16, 14, 16, 14)});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: pad,
        decoration: BoxDecoration(
          color: tint ?? kField,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: tint != null ? tint!.withValues(alpha: 1) : kLineDark, width: 1),
          boxShadow: tint == null ? kShadow : null,
        ),
        child: child,
      );
}

/// 주의 상자 (옅은 빨강)
class _Warn extends StatelessWidget {
  final String title;
  final List<String> lines;
  const _Warn(this.title, this.lines);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: kRed.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(9), border: Border.all(color: kRed.withValues(alpha: 0.25), width: 1)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.error_outline_rounded, size: 18, color: kRed),
            const SizedBox(width: 7),
            Expanded(child: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kRed, letterSpacing: -0.3))),
          ]),
          const SizedBox(height: 8),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 7, right: 8, left: 2), child: Container(width: 3, height: 3, decoration: BoxDecoration(color: kSub, shape: BoxShape.circle))),
                Expanded(child: Text(ka(l), style: TextStyle(fontSize: 13, height: 1.45, color: kInk, fontWeight: FontWeight.w400))),
              ]),
            ),
        ]),
      );
}

class _Step extends StatelessWidget {
  final String n;
  final String title;
  const _Step(this.n, this.title);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(5)),
            child: Text(n, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 9),
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.4)),
        ]),
      );
}

class _BigBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  const _BigBtn(this.icon, this.label, this.onTap, {this.busy = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: busy ? null : onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: onTap == null ? kOff : kBlue, borderRadius: BorderRadius.circular(9)),
          child: busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 20, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.3)),
                ]),
        ),
      );
}

/// 가려 적는 칸 (비밀번호)
class _Secret extends StatelessWidget {
  final TextEditingController c;
  final String hint;
  final VoidCallback? onChanged;
  const _Secret(this.c, this.hint, {this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1)),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: TextField(
          controller: c,
          obscureText: true,
          onChanged: (_) => onChanged?.call(),
          style: TextStyle(fontSize: 15, color: kInk),
          decoration: InputDecoration(border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 14), hintText: hint, hintStyle: TextStyle(color: kMute)),
        ),
      );
}

// ── 백업하기 ────────────────────────────────────────────

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  // 0 구글 드라이브 · 1 네이버 MYBOX · 2 카톡 · 3 이 폰 (대표님 12-05: 고르면 그 앱이 바로 열리게 — 전에는 고르기만 하고 늘 같은 공유 창이 떠서 무엇이 되는지 몰랐음)
  int _where = 0;
  static const _pkgs = [kPkgDrive, kPkgMybox, kPkgKakao];
  Map<String, bool> _installed = const {};
  bool _sent = false; // 앱으로 바로 넘겼나
  bool _lock = false;
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  bool _busy = false;
  bool _done = false;
  bool _saved = false; // 아임노트 폴더에 저장됐나

  @override
  void initState() {
    super.initState();
    appsInstalled(_pkgs).then((m) {
      if (mounted) setState(() => _installed = m);
    });
  }

  @override
  void dispose() {
    _p1.dispose();
    _p2.dispose();
    super.dispose();
  }

  String? get _pkg => _where < 3 ? _pkgs[_where] : null;
  bool _missing(int i) => i < 3 && _installed[_pkgs[i]] == false;
  String get _appName => [tr('구글 드라이브'), tr('MYBOX'), tr('카카오톡')][_where.clamp(0, 2)];

  Future<void> _shareSheet(Uint8List bytes, String name) async {
    final r = await Share.shareXFiles([XFile.fromData(bytes, mimeType: 'application/json', name: name)], fileNameOverrides: [name]);
    // 공유 창에서 그냥 닫으면 백업한 것으로 치지 않는다
    if (r.status != ShareResultStatus.dismissed) {
      store.markBackup();
      if (mounted) setState(() => _done = true);
    }
  }

  String? get _pwProblem {
    if (!_lock) return null;
    if (_p1.text.length < 4) return tr('비밀번호는 4자 이상으로 정해 주세요');
    if (_p1.text != _p2.text) return tr('두 칸의 비밀번호가 달라요');
    return null;
  }

  Future<void> _make() async {
    if (_pwProblem != null) {
      toast(context, _pwProblem!);
      return;
    }
    // 잠금을 쓰는 사람은 백업 전에 비밀번호를 한 번 더 확인 (남이 폰을 들고 파일을 빼 가지 않게)
    if (store.hasPin && !await askPin(context)) return;
    setState(() => _busy = true);
    try {
      final bytes = await makeBackup(password: _lock ? _p1.text : null);
      final now = DateTime.now();
      // 이름만 보고 찾을 수 있게 앱 이름(한글)으로 시작 (대표님 12-01: 확장자를 모르는 사람은 못 찾음)
      final name = '${tr(kAppName)}${tr('백업')}_${now.year}-${two(now.month)}-${two(now.day)}${_lock ? '_${tr('잠금')}' : ''}.json';
      // 어디를 고르든 이 폰의 「다운로드/ImNote」 폴더에 한 벌 (대표님 12-03: 복구할 때 그 폴더가 바로 보이게)
      final uri = await saveToAppFolder(name, bytes);
      _saved = uri != null;
      _sent = false;
      if (_where == 3 && _saved) {
        store.markBackup();
        if (mounted) setState(() => _done = true);
      } else if (uri != null && _pkg != null && !_missing(_where) && await sendToApp(uri, _pkg!)) {
        // 고른 앱(드라이브·MYBOX·카톡)이 바로 열림
        _sent = true;
        store.markBackup();
        if (mounted) setState(() => _done = true);
      } else {
        if (_pkg != null && _missing(_where) && mounted) toast(context, tr('이 폰에 {0} 앱이 없어 공유 창을 열어요', [_appName]));
        await _shareSheet(bytes, name);
      }
    } catch (_) {
      if (mounted) toast(context, tr('백업 파일을 만들지 못했어요'));
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _opt(int i, String title, String body, {String? tag}) {
    final on = _where == i;
    final missing = _missing(i);
    return GestureDetector(
      onTap: () => setState(() => _where = i),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: on ? kBlue : kLineDark, width: 1), boxShadow: kShadow),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 1, right: 11),
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? kBlue : kMute, width: 1)),
              alignment: Alignment.center,
              child: on ? Container(width: 10, height: 10, decoration: BoxDecoration(color: kBlue, shape: BoxShape.circle)) : null,
            ),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.3))),
                if (tag != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.fromLTRB(7, 2, 7, 2),
                    decoration: BoxDecoration(color: kBlue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
                    child: Text(tag, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kBlue)),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(ka(body), style: TextStyle(fontSize: 12.5, height: 1.4, color: kSub, fontWeight: FontWeight.w300)),
              if (missing) ...[
                const SizedBox(height: 4),
                Text(tr('이 폰에 앱이 없어요 — 고르면 공유 창이 열려요'), style: TextStyle(fontSize: 11.5, color: kRed, fontWeight: FontWeight.w500)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = backupDays();
    final photos = store.allAtts().length;
    final app = hasAppFolder; // 휴대폰 앱이면 고른 앱이 바로 열림. 크롬 미리보기는 내려받기
    final tip = [
      app ? tr('누르면 구글 드라이브가 바로 열려요. 올릴 곳을 확인하고 「저장」을 누르면 끝.') : tr('이 미리보기(크롬)에서는 파일이 내려받기 폴더로 저장돼요. 드라이브·MYBOX·카톡으로 바로 보내기는 휴대폰 앱에서 됩니다.'),
      app ? tr('누르면 MYBOX가 바로 열려요. 올릴 폴더를 고르고 「올리기」를 누르면 끝.') : tr('이 미리보기(크롬)에서는 파일이 내려받기 폴더로 저장돼요. 드라이브·MYBOX·카톡으로 바로 보내기는 휴대폰 앱에서 됩니다.'),
      app ? tr('누르면 카카오톡이 열려요. 맨 위 「나와의 채팅」을 골라 보내면 끝.') : tr('이 미리보기(크롬)에서는 파일이 내려받기 폴더로 저장돼요. 드라이브·MYBOX·카톡으로 바로 보내기는 휴대폰 앱에서 됩니다.'),
      app ? tr('공유 창 없이 「다운로드 › {0}」 폴더에 바로 저장됩니다.', [kAppFolder]) : tr('공유 창이 뜨면 「내 파일에 저장」(또는 「파일」)을 고르고 「다운로드」 폴더에 두세요.'),
    ][_where];
    final btn = [tr('구글 드라이브에 올리기'), tr('MYBOX에 올리기'), tr('카카오톡으로 보내기'), tr('이 폰에 저장하기')][_where];
    return _Page(
      title: tr('백업하기'),
      sub: tr('적어 둔 것과 사진을 파일 하나로 만들어 안전한 곳에 보관합니다.'),
      children: [
        _Warn(tr('백업이 없으면 이럴 때 자료가 모두 사라져요'), [
          tr('아임노트의 자료는 서버가 아니라 이 폰 안에만 저장됩니다.'),
          tr('폰을 잃어버리거나 고장 났을 때'),
          tr('앱을 지웠다가 다시 깔았을 때'),
          tr('새 폰으로 바꿀 때'),
          tr('잠금 비밀번호와 복구 코드를 모두 잊었을 때'),
        ]),
        const SizedBox(height: 12),
        _Card(
          child: Row(children: [
            Icon(days < 0 ? Icons.cloud_off_outlined : Icons.cloud_done_outlined, size: 22, color: days < 0 || days > 7 ? kRed : kBlue),
            const SizedBox(width: 11),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('마지막 백업'), style: TextStyle(fontSize: 11.5, color: kSub)),
                const SizedBox(height: 2),
                Text(
                  days < 0 ? tr('아직 한 번도 하지 않았어요') : (days == 0 ? tr('오늘 · {0}', [_when(store.lastBackup)]) : tr('{0}일 전 · {1}', [days, _when(store.lastBackup)])),
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: days < 0 || days > 7 ? kRed : kInk),
                ),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(tr('지금 자료'), style: TextStyle(fontSize: 11.5, color: kSub)),
              const SizedBox(height: 2),
              Text(tr('{0}건 · 사진 {1}', [store.itemCount, photos]), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
            ]),
          ]),
        ),
        _Step('1', tr('어디에 보관할까요?')),
        _opt(0, tr('구글 드라이브'), tr('폰을 잃어버려도 남아 있어 가장 안전합니다. 새 폰에서도 바로 꺼낼 수 있어요.'), tag: tr('추천')),
        _opt(1, tr('네이버 MYBOX'), tr('네이버 아이디로 쓰는 저장 공간. 드라이브처럼 폰을 바꿔도 남아 있어요.'), tag: tr('추천')),
        _opt(2, tr('카카오톡 「나와의 채팅」'), tr('간편합니다. 다만 카톡에 올린 파일은 보관 기간이 지나면 지워질 수 있어, 오래 둘 백업으로는 맞지 않아요.')),
        hasAppFolder
            ? _opt(3, tr('이 폰의 아임노트 폴더'), tr('「내 파일 › 다운로드 › {0}」에 바로 저장돼 찾기 쉬워요. 다만 폰을 잃어버리면 같이 사라지니 드라이브에도 두세요.', [kAppFolder]))
            : _opt(3, tr('이 폰의 「내 파일」'), tr('폰을 잃어버리면 백업도 같이 사라집니다. 컴퓨터로 옮겨 둘 때만 쓰세요.')),
        _Step('2', tr('백업 파일에 비밀번호 걸기')),
        _Card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('비밀번호 걸기 (선택)'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: kInk)),
                  const SizedBox(height: 3),
                  Text(ka(tr('걸어 두면 누가 파일을 가져가도 내용을 읽을 수 없어요.')), style: TextStyle(fontSize: 12.5, height: 1.4, color: kSub, fontWeight: FontWeight.w300)),
                ]),
              ),
              const SizedBox(width: 10),
              Toggle(on: _lock, onTap: () => setState(() => _lock = !_lock)),
            ]),
            if (_lock) ...[
              const SizedBox(height: 12),
              _Secret(_p1, tr('파일 비밀번호 (4자 이상)'), onChanged: () => setState(() {})),
              const SizedBox(height: 8),
              _Secret(_p2, tr('한 번 더'), onChanged: () => setState(() {})),
              const SizedBox(height: 10),
              Text(
                ka(tr('이 비밀번호를 잊으면 아무도 — 아임노트도 — 백업을 열 수 없어요. 앱 잠금 번호와는 따로이니, 꼭 다른 곳에 적어 두세요.')),
                style: TextStyle(fontSize: 12.5, height: 1.45, color: kRed, fontWeight: FontWeight.w500),
              ),
            ],
          ]),
        ),
        _Step('3', tr('백업 파일 만들기')),
        Text(ka(tip), style: TextStyle(fontSize: 13, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
        const SizedBox(height: 12),
        _BigBtn(Icons.cloud_upload_outlined, btn, _make, busy: _busy),
        if (_done) ...[
          const SizedBox(height: 12),
          _Card(
            tint: kBlue.withValues(alpha: 0.08),
            child: Row(children: [
              Icon(Icons.check_circle_outline_rounded, size: 20, color: kBlue),
              const SizedBox(width: 9),
              Expanded(
                  child: Text(
                      ka(_where == 3 && _saved
                          ? tr('「내 파일 › 다운로드 › {0}」 폴더에 저장했어요.', [kAppFolder])
                          : _sent
                              ? tr('{0}에 백업 파일을 넘겼어요. 그 화면에서 「저장」(올리기·보내기)까지 눌러야 올라가요.', [_appName]) + (_saved ? '\n${tr('이 폰의 「다운로드 › {0}」 폴더에도 한 벌 남겼어요.', [kAppFolder])}' : '')
                              : tr('백업 파일을 넘겼어요. 고른 곳(드라이브·카톡 등)에 실제로 저장됐는지 한 번 확인해 주세요.') + (_saved ? '\n${tr('이 폰의 「다운로드 › {0}」 폴더에도 한 벌 남겼어요.', [kAppFolder])}' : '')),
                      style: TextStyle(fontSize: 13, height: 1.45, color: kInk))),
            ]),
          ),
        ],
        const SizedBox(height: 26),
        Divider(height: 1, thickness: 1, color: kLine),
        const SizedBox(height: 14),
        Text(tr('이렇게 하면 더 안전해요'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(height: 6),
        for (final l in [
          tr('일주일에 한 번은 백업하세요. 7일이 지나면 홈에서 알려 드려요.'),
          tr('이 폰 안에는 하루 한 번 저절로 백업돼요(최근 7일). 실수로 지웠을 때 「복구하기」에서 그날로 되돌릴 수 있어요.'),
          tr('폰을 바꾸기 전, 앱을 지우기 전에는 꼭 백업하세요.'),
          tr('백업 파일은 두 곳 이상(드라이브와 컴퓨터 등)에 두면 더 안전합니다.'),
        ])
          Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('· ${ka(l)}', style: TextStyle(fontSize: 12.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300))),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: () async {
            if (store.hasPin && !await askPin(context)) return;
            if (context.mounted) copyText(context, jsonEncode(store.dump()), tr('전체 자료를 글로 복사했어요 (사진은 빠져요)'));
          },
          behavior: HitTestBehavior.opaque,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(tr('글로 복사하기 (사진 제외, 예전 방식)'), style: TextStyle(fontSize: 12, color: kMute, decoration: TextDecoration.underline, decorationColor: kMute))),
        ),
      ],
    );
  }
}

// ── 복구하기 ────────────────────────────────────────────

class RestorePage extends StatefulWidget {
  const RestorePage({super.key});
  @override
  State<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends State<RestorePage> {
  Map<String, dynamic>? _data; // 연 백업
  DateTime? _at;
  bool _busy = false;
  List<FolderFile> _files = const []; // 아임노트 폴더의 백업 (대표님 12-03)

  @override
  void initState() {
    super.initState();
    listAppFolder().then((l) {
      if (mounted) setState(() => _files = [for (final f in l) if (f.name.toLowerCase().endsWith('.json')) f]);
    });
  }

  Future<String?> _askPw(String msg) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(tr('잠긴 백업 파일'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ka(msg), style: TextStyle(fontSize: 13, height: 1.45, color: kSub)),
          const SizedBox(height: 10),
          TextField(controller: c, autofocus: true, obscureText: true, style: TextStyle(fontSize: 15, color: kInk), decoration: InputDecoration(hintText: tr('파일 비밀번호'), hintStyle: TextStyle(color: kMute)), onSubmitted: (v) => Navigator.pop(ctx, v)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('취소'), style: TextStyle(color: kSub))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('열기'), style: TextStyle(color: kInk, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  // 파일 창에서 백업 파일 종류만 보이게 (대표님 12-01). 폰에 따라 종류를 못 알아 숨는 일이 있어 「모든 파일」도 둔다
  static const _only = [
    fs.XTypeGroup(label: 'backup', extensions: ['json'], mimeTypes: ['application/json'], uniformTypeIdentifiers: ['public.json']),
  ];

  Future<void> _pick({bool all = false}) async {
    // 안드로이드 앱: 파일 창이 「다운로드/ImNote」 폴더에서 바로 열린다 (대표님 12-03)
    if (!all && hasAppFolder) {
      final r = await pickFromAppFolder();
      if (r.$1) {
        if (r.$2 != null) await _open(r.$2!);
        return;
      }
    }
    try {
      final f = await fs.openFile(acceptedTypeGroups: all ? const [] : _only);
      if (f == null || !mounted) return;
      await _open(await f.readAsBytes());
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, tr('파일을 열지 못했어요'));
      }
    }
  }

  Future<void> _open(Uint8List bytes) async {
    if (!mounted) return;
    try {
      setState(() => _busy = true);
      final b = readBackup(bytes);
      if (!mounted) return;
      setState(() => _busy = false);
      if (b == null) {
        toast(context, tr('아임노트 백업 파일이 아니에요'));
        return;
      }
      Map<String, dynamic>? j = b.locked ? null : b.open();
      var msg = tr('백업할 때 정한 비밀번호를 넣어 주세요.');
      while (j == null && b.locked) {
        final pw = await _askPw(msg);
        if (pw == null || !mounted) return;
        setState(() => _busy = true);
        await Future.delayed(const Duration(milliseconds: 30));
        j = b.open(pw);
        if (mounted) setState(() => _busy = false);
        msg = tr('비밀번호가 달라요. 다시 넣어 주세요.');
      }
      if (j == null || !mounted) return;
      final at = j['at'] ?? b.head['at'];
      setState(() {
        _data = j;
        _at = at is num ? DateTime.fromMillisecondsSinceEpoch(at.toInt()) : null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, tr('파일을 열지 못했어요'));
      }
    }
  }

  Future<void> _apply(Map<String, dynamic> j, String ask) async {
    if (!await confirm(context, ask, yes: tr('복구하기'))) return;
    setState(() => _busy = true);
    final ok = await applyBackup(j);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      toast(context, tr('복구했어요'));
      Navigator.pop(context);
    } else {
      toast(context, tr('복구하지 못했어요. 지금 자료는 그대로입니다.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final safe = store.safety;
    final cnt = _data == null ? null : countOf(_data!);
    return _Page(
      title: tr('복구하기'),
      sub: tr('백업 파일로 자료를 되살립니다.'),
      children: [
        _Warn(tr('복구하기 전에 꼭 읽어 주세요'), [
          tr('지금 이 폰에 있는 자료는 백업 파일의 내용으로 모두 바뀝니다. (합쳐지지 않아요)'),
          tr('바꾸기 직전, 지금 자료를 이 폰 안에 한 벌 남겨 둡니다. 잘못 복구했으면 이 페이지 아래 「복구 전으로 되돌리기」로 돌아갈 수 있어요.'),
          tr('가장 최근 백업 파일을 고르세요. 파일 이름에 날짜가 들어 있어요.'),
        ]),
        _Step('1', tr('백업 파일 고르기')),
        Text(ka(tr('드라이브·MYBOX·카톡에 둔 파일이면, 먼저 그 앱에서 파일을 이 폰에 내려받은 뒤 고르세요.')), style: TextStyle(fontSize: 13, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
        const SizedBox(height: 12),
        // 아임노트 폴더에 이 앱이 저장해 둔 백업 — 누르면 바로 열림 (대표님 12-03)
        if (_files.isNotEmpty) ...[
          Text(tr('이 폰의 아임노트 폴더'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 6),
          for (final f in _files.take(5))
            GestureDetector(
              onTap: () async {
                final b = await readAppFile(f.uri);
                if (b == null) {
                  if (mounted) toast(context, tr('파일을 열지 못했어요'));
                  return;
                }
                await _open(b);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
                child: Row(children: [
                  Icon(Icons.description_outlined, size: 18, color: kSub),
                  const SizedBox(width: 9),
                  Expanded(child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: kInk))),
                  Icon(Icons.chevron_right_rounded, size: 18, color: kMute),
                ]),
              ),
            ),
          const SizedBox(height: 10),
        ],
        _BigBtn(Icons.folder_open_outlined, _data == null ? tr('백업 파일 고르기') : tr('다른 파일 고르기'), () => _pick(), busy: _busy && _data == null),
        const SizedBox(height: 8),
        Text(ka(hasAppFolder ? tr('「다운로드 › {0}」 폴더가 바로 열려요. 파일 이름은 「{1}」으로 시작해요.', [kAppFolder, '${tr(kAppName)}${tr('백업')}']) : tr('파일 이름은 「{0}」으로 시작해요. 보통 「다운로드」나 「최근」에 있어요.', ['${tr(kAppName)}${tr('백업')}'])), style: TextStyle(fontSize: 12.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
        GestureDetector(
          onTap: () => _pick(all: true),
          behavior: HitTestBehavior.opaque,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(tr('파일이 안 보이면 → 모든 파일에서 고르기'), style: TextStyle(fontSize: 12.5, color: kBlue, decoration: TextDecoration.underline, decorationColor: kBlue))),
        ),
        if (_data != null) ...[
          _Step('2', tr('내용 확인하고 복구하기')),
          _Card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('백업한 때'), style: TextStyle(fontSize: 11.5, color: kSub)),
              const SizedBox(height: 2),
              Text(_at == null ? tr('알 수 없음') : _when(_at!.millisecondsSinceEpoch), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in cnt!.entries)
                  if (e.value > 0)
                    Container(
                      padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
                      decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(5)),
                      child: Text('${tr(e.key)} ${e.value}', style: TextStyle(fontSize: 12.5, color: kInk, fontWeight: FontWeight.w500)),
                    ),
              ]),
              const SizedBox(height: 10),
              Text(tr('지금 이 폰: {0}건', [store.itemCount]), style: TextStyle(fontSize: 12, color: kSub)),
            ]),
          ),
          const SizedBox(height: 12),
          _BigBtn(Icons.settings_backup_restore_rounded, tr('이 백업으로 복구하기'), () => _apply(_data!, tr('지금 자료를 이 백업 파일 내용으로 모두 바꿉니다.\n(지금 자료는 한 벌 남겨 둡니다)\n계속할까요?')), busy: _busy),
        ],
        // 폰 자동 백업 (하루 한 번, 최근 7일) — 대표님 12-01
        if (store.snapDays.isNotEmpty) ...[
          const SizedBox(height: 28),
          Divider(height: 1, thickness: 1, color: kLine),
          const SizedBox(height: 14),
          Text(tr('이 폰의 자동 백업'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          Text(ka(tr('그날 처음 앱을 열 때 이 폰 안에 저절로 남겨 둡니다. 최근 7일은 날마다, 그 전 4주는 주마다, 그 전 3달은 달마다 한 벌씩. 적은 것이 크게 줄면 줄기 전 것을 90일 따로 지켜요. 폰을 잃어버리면 함께 사라지니, 파일 백업도 꼭 해 두세요.')), style: TextStyle(fontSize: 12.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
          const SizedBox(height: 8),
          for (final day in store.snapDays)
            Builder(builder: (context) {
              Map<String, dynamic>? j;
              try {
                j = Map<String, dynamic>.from(jsonDecode(store.snapOf(day) ?? '') as Map);
              } catch (_) {}
              if (j == null) return const SizedBox.shrink();
              final n = countOf(j).values.fold<int>(0, (a, b) => a + b);
              final at = j['at'];
              final when = at is num ? _when(at.toInt()) : day;
              return GestureDetector(
                onTap: () => _apply(j!, tr('{0} 자동 백업으로 되돌립니다.\n(지금 자료는 한 벌 남겨 둡니다)\n계속할까요?', [when])),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
                  decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
                  child: Row(children: [
                    Icon(Icons.history_rounded, size: 18, color: kSub),
                    const SizedBox(width: 9),
                    Expanded(child: Text(when, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kInk))),
                    if (store.snapKind(day).isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.fromLTRB(7, 2, 7, 2),
                        decoration: BoxDecoration(color: store.snapKind(day) == 'p' ? kRed.withValues(alpha: 0.1) : kSoft, borderRadius: BorderRadius.circular(4)),
                        child: Text({'w': tr('주마다'), 'm': tr('달마다'), 'p': tr('크게 줄기 전')}[store.snapKind(day)]!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: store.snapKind(day) == 'p' ? kRed : kSub)),
                      ),
                    Text(tr('{0}건', [n]), style: TextStyle(fontSize: 12.5, color: kSub)),
                    Icon(Icons.chevron_right_rounded, size: 18, color: kMute),
                  ]),
                ),
              );
            }),
        ],
        if (safe != null) ...[
          const SizedBox(height: 28),
          Divider(height: 1, thickness: 1, color: kLine),
          const SizedBox(height: 14),
          Text(tr('복구 전으로 되돌리기'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          Text(ka(tr('마지막으로 복구하기 직전({0})의 자료로 돌아갑니다.', [_when(store.safetyAt)])), style: TextStyle(fontSize: 12.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Act(Icons.undo_rounded, tr('복구 전으로 되돌리기'), onTap: () async {
              try {
                final j = Map<String, dynamic>.from(jsonDecode(safe) as Map);
                await _apply(j, tr('마지막 복구 직전의 자료로 되돌립니다.\n계속할까요?'));
              } catch (_) {}
            }),
          ),
        ],
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () async {
            final d = await Clipboard.getData('text/plain');
            final t = d?.text ?? '';
            if (!context.mounted) return;
            final b = readBackup(utf8.encode(t));
            final j = b?.open();
            if (j == null) {
              toast(context, tr('복사해 둔 백업 글이 없어요'));
              return;
            }
            await _apply(j, tr('복사해 둔 글의 자료로 지금 내용을 모두 바꿉니다.\n계속할까요?'));
          },
          behavior: HitTestBehavior.opaque,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(tr('복사한 글로 복구하기 (예전 방식)'), style: TextStyle(fontSize: 12, color: kMute, decoration: TextDecoration.underline, decorationColor: kMute))),
        ),
      ],
    );
  }
}

// ── 다른 화면에 넣는 것 ────────────────────────────────────

/// 설정 맨 위 「데이터 백업」 상자
class BackupBox extends StatelessWidget {
  const BackupBox({super.key});
  @override
  Widget build(BuildContext context) {
    final days = backupDays();
    final late = days < 0 || days > 7;
    Widget btn(IconData i, String t, bool fill, VoidCallback f) => Expanded(
          child: GestureDetector(
            onTap: f,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: fill ? kBlue : kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: fill ? kBlue : kLineDark, width: 1)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(i, size: 18, color: fill ? Colors.white : kInk),
                const SizedBox(width: 7),
                Text(t, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: fill ? Colors.white : kInk, letterSpacing: -0.2)),
              ]),
            ),
          ),
        );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: late ? kRed.withValues(alpha: 0.35) : kLineDark, width: 1), boxShadow: kShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(late ? Icons.cloud_off_outlined : Icons.cloud_done_outlined, size: 20, color: late ? kRed : kBlue),
          const SizedBox(width: 8),
          Text(tr('데이터 백업'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.4)),
          const Spacer(),
          Text(
            days < 0 ? tr('한 번도 안 함') : (days == 0 ? tr('오늘 백업함') : tr('{0}일 전 백업', [days])),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: late ? kRed : kSub),
          ),
        ]),
        const SizedBox(height: 6),
        Text(ka(tr('자료는 이 폰 안에만 있어요. 폰을 잃어버리거나 앱을 지우면 사라지니, 자주 백업해 두세요.')), style: TextStyle(fontSize: 12.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
        const SizedBox(height: 11),
        Row(children: [
          btn(Icons.cloud_upload_outlined, tr('백업하기'), true, () => openBackup(context)),
          const SizedBox(width: 10),
          btn(Icons.settings_backup_restore_rounded, tr('복구하기'), false, () => openRestore(context)),
        ]),
      ]),
    );
  }
}

/// 홈 위쪽 한 줄: 7일 넘게(또는 한 번도) 백업을 안 했을 때
class BackupNudge extends StatelessWidget {
  const BackupNudge({super.key});
  @override
  Widget build(BuildContext context) {
    final days = backupDays();
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 2),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kRed.withValues(alpha: 0.35), width: 1)),
      child: Row(children: [
        Icon(Icons.cloud_off_outlined, size: 18, color: kRed),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: () => openBackup(context),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: days < 0 ? tr('아직 백업을 안 했어요') : tr('{0}일째 백업을 안 했어요', [days]), style: TextStyle(fontWeight: FontWeight.w600, color: kInk)),
                TextSpan(text: '  ${tr('지금 백업')} ›', style: TextStyle(fontWeight: FontWeight.w600, color: kBlue)),
              ]), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => store.snoozeBackup(3),
          behavior: HitTestBehavior.opaque,
          child: Padding(padding: const EdgeInsets.all(8), child: Icon(Icons.close_rounded, size: 16, color: kMute)),
        ),
      ]),
    );
  }
}

/// 홈 위쪽 한 줄: 전날 자동 백업보다 적은 것이 크게 줄었을 때 (대표님 12-05 — 모르고 지운 것을 일찍 알게)
class DropNudge extends StatelessWidget {
  const DropNudge({super.key});
  @override
  Widget build(BuildContext context) {
    final d = store.dropInfo;
    if (d == null) return const SizedBox.shrink();
    final (before, now, _) = d;
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 2),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kRed.withValues(alpha: 0.35), width: 1)),
      child: Row(children: [
        Icon(Icons.history_rounded, size: 18, color: kRed),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: () => openRestore(context),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: tr('적은 것이 {0}건 줄었어요', [before - now]), style: TextStyle(fontWeight: FontWeight.w600, color: kInk)),
                TextSpan(text: '  ${tr('되돌리기')} ›', style: TextStyle(fontWeight: FontWeight.w600, color: kBlue)),
              ]), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => store.dismissDrop(),
          behavior: HitTestBehavior.opaque,
          child: Padding(padding: const EdgeInsets.fromLTRB(6, 8, 8, 8), child: Text(tr('일부러 지웠어요'), style: TextStyle(fontSize: 11.5, color: kMute))),
        ),
      ]),
    );
  }
}
