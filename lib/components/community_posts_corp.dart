// community_posts.dart
import 'package:flutter/material.dart';

/// ───────────────────────── 커뮤니티 인기글 위젯 ─────────────────────────
/// 페이지 뷰, 고정 높이를 모두 제거하고 Column 안에 카드들을 바로
/// 나열합니다. 각 카드(Container)는 `mainAxisSize: MainAxisSize.min`
/// 덕분에 **글 길이만큼 자동으로 세로가 확장**되며, 부모도 높이를
/// 제한하지 않으므로 RenderFlex overflow 가 발생하지 않습니다.
class CommunityPostsCorp extends StatelessWidget {
  const CommunityPostsCorp({Key? key}) : super(key: key);

  /* ---------------- 예시 데이터 ---------------- */
  static const List<Map<String, String>> _posts = [
    {
      'title': '리더들이 전하는 사원들의 회사 생활 팁',
      'snippet': '아침 5분 먼저 자리에 앉아 오늘 목표를 적어 보세요. 출근 인사는 또렷하게, 이름을 불러 주면 신뢰가 쌓입니다. '
          '팀 메신저에서는 이모티콘 대신 핵심을 한 줄로 요약하고 끝에 “도움 부탁드립니다”를 넣으면 협업이 수월해집니다. '
          '회의 때는 기록자를 자청하고 마지막에 세 줄 요약을 공유해 보세요. 질문은 두 가지만 준비해도 리더십이 돋보입니다. '
          '점심 메뉴를 정할 땐 팀원 의견을 먼저 묻고 대안을 하나 제시하면 자연스럽게 분위기를 주도할 수 있습니다. '
          '회식 자리에서는 음료 주문을 먼저 챙기고 알코올 권유에는 “내일 중요한 일정이 있어요”라며 웃으며 거절해 보세요. '
          '보고서는 결론부터 작성하고 근거를 번호 매기면 검토 시간이 절반으로 줄어듭니다. '
          '오후 3시 전까지 처리할 일을 두 단계로 나누고, 퇴근 30분 전에는 내일 일정과 도움 요청 사항을 팀 채널에 공유하세요. '
          '매주 하나의 사내 교육이나 세미나를 듣고 느낀 점을 팀 위키에 올리면 성장과 공유 두 마리 토끼를 잡을 수 있습니다. '
          '마지막으로, 한 달에 한 번 동료에게 감사 메시지를 보내면 팀 분위기가 한층 밝아집니다.'
    },
    {
      'title': '두 번째 글 – 폭 200 px 환경에서 줄바꿈 테스트',
      'snippet': '이 글은 일부러 많은 텍스트를 포함해 줄바꿈이 여러 번 일어나도록 작성되었습니다. '
          'Grid 안이나 좌우 패딩이 큰 카드 레이아웃에서도 Column 의 세로 길이가 '
          '자동으로 확장되는지 확인하기 위한 샘플 문단입니다. '
          '텍스트 길이를 마음껏 늘려도 RenderFlex overflow 는 발생하지 않습니다!'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            '직장인 생활 백서!',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
          ),
        ),
        const SizedBox(height: 8),

        /* 카드들을 세로로 바로 나열 */
        ..._posts.map(
          (post) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: _buildCard(post),
          ),
        ),
      ],
    );
  }

  /* ---------------- 카드 ---------------- */
  Widget _buildCard(Map<String, String> post) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // 글 길이만큼 세로 확장
        children: [
          Text(
            post['title'] ?? '',
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black),
          ),
          const SizedBox(height: 8),
          Text(
            post['snippet'] ?? '',
            style: const TextStyle(fontSize: 12, color: Colors.black),
          ),
        ],
      ),
    );
  }
}
