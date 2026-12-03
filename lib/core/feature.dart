// 기능 목록 — 색인 탭으로 켜고 끌 수 있는 것들. 새 기능은 여기에 한 줄 + main.dart 의 pageOf 에 한 줄.
import 'package:flutter/material.dart';

class Feat {
  final String id;
  final String name; // 탭에 적히는 짧은 이름
  final String desc; // 설정에서 보이는 설명
  final IconData icon;
  final Color color;
  const Feat(this.id, this.name, this.desc, this.icon, this.color);
}

const kFeats = <Feat>[
  Feat('home', '홈', '오늘 한눈에 보기', Icons.home_outlined, Color(0xFFE4E7EE)),
  Feat('memo', '메모', '떠오르는 대로 적기', Icons.edit_outlined, Color(0xFFFFE7A0)),
  Feat('diary', '일기', '하루를 돌아보며 쓰기', Icons.menu_book_outlined, Color(0xFFD9EAD3)),
  Feat('todo', '할 일', '적고, 누르면 끝', Icons.check_box_outlined, Color(0xFFFFD2D6)),
  Feat('cal', '일정', '달력에 적는 일정', Icons.calendar_today_outlined, Color(0xFFCDE7F4)),
  Feat('keep', '보관', '지우지 않고 꺼내 보는 것', Icons.folder_outlined, Color(0xFFE4D4F4)),
  Feat('link', '북마크', '자주 가는 사이트 바로 열기', Icons.star_outline_rounded, Color(0xFFFFF0B3)),
  Feat('shop', '살 것', '살 것 적고, 담으면 누르기', Icons.shopping_cart_outlined, Color(0xFFFCE3A6)),
  Feat('money', '입출금', '쓴 돈 적고 달마다 보기', Icons.account_balance_wallet_outlined, Color(0xFFC9EBE4)),
  Feat('care', '나의 관리', '몸무게·삼시세끼·오운완·레시피', Icons.monitor_weight_outlined, Color(0xFFDDEFD9)),
  Feat('card', '명함', '내 명함 만들어 보내기', Icons.badge_outlined, Color(0xFFD6E4F7)),
  Feat('dday', '기념일', '생일·디데이 남은 날', Icons.cake_outlined, Color(0xFFFFDDBF)),
  Feat('alarm', '알람', '시간 맞춰 알려 주기', Icons.notifications_none_rounded, Color(0xFFD3DBF6)),
];

Feat featOf(String id) => kFeats.firstWhere((f) => f.id == id, orElse: () => kFeats.first);

/// 다른 탭으로 넘어가기 (홈에서 「전체」를 누를 때 등). 꺼 둔 탭이면 아무 일도 없다. main 에서 넣는다.
void Function(String id) jumpTo = (_) {};
