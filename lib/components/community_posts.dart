// community_posts.dart
import 'package:flutter/material.dart';

/// ───────────────────────── 커뮤니티 인기글 위젯 ─────────────────────────
/// 페이지 뷰, 고정 높이를 모두 제거하고 Column 안에 카드들을 바로
/// 나열합니다. 각 카드(Container)는 `mainAxisSize: MainAxisSize.min`
/// 덕분에 **글 길이만큼 자동으로 세로가 확장**되며, 부모도 높이를
/// 제한하지 않으므로 RenderFlex overflow 가 발생하지 않습니다.
class CommunityPosts extends StatelessWidget {
  const CommunityPosts({Key? key}) : super(key: key);

  /* ---------------- 예시 데이터 ---------------- */
  static const List<Map<String, String>> _posts = [
    {
      'title': '입사 1년차가 알려주는 회사 생활 꿀팁',
      'snippet': '''
• **출근 5분 전 도착** – 명찰 위치·선명한 인사로 첫인상 확보  
• **메신저 매너** – 이모티콘 절제 + “감사합니다” 한 줄로 마무리  
• **회의 생존법** – 메모하기 + 질문 두 개 준비해 존재감 살리기  
• **점심 전략** – 1주차는 추천 메뉴, 2주차부터 메뉴 제안  
• **회식 매너** – “운전해야 해서요😊”로 술 정중히 거절, 탄산수로 호응  
• **보고서 팁** – 제목·결론 먼저, 근거는 번호 매기기  
• **칼퇴 루틴** – 15시까지 핵심 업무 완료 → 퇴근 30분 전 내일 일정 공유  
• **자기계발** – 매월 사내 교육 1회 듣고 위키에 요약 공유
''',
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
