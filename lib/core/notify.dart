// 알림·시계 알람: 휴대폰 앱에서만 동작, 웹 미리보기에서는 아무것도 안 함.
export 'notify_stub.dart' if (dart.library.io) 'notify_native.dart';
