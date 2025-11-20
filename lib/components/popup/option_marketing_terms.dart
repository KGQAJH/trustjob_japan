import 'package:flutter/material.dart';

void showMarketingTermsModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const MarketingTermsBottomSheet(),
  );
}

class MarketingTermsBottomSheet extends StatelessWidget {
  const MarketingTermsBottomSheet({super.key});

  Widget section(String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 제목 (흰 배경 + 볼드)
        Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 20),
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.black,
            ),
          ),
        ),
        // 본문 (회색 배경 + 테두리 둥글고 좌우 마진 있음)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 8), // 좌우 간격 추가
          decoration: BoxDecoration(
            color: const Color(0xFFF4F4F4),
            borderRadius: BorderRadius.circular(12), // 둥근 모서리
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // 닫기 버튼
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: 4),

              // 스크롤 가능한 약관 내용
              Expanded(
                child: Scrollbar(
                  thumbVisibility: true,
                  thickness: 6,
                  radius: const Radius.circular(4),
                  trackVisibility: true,
                  interactive: true,
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      children: [
                        section(
                          '광고성 정보 수신 동의 약관',
                          '''제1조 (목적)
본 약관은 사잇(이하 "회사")이 제공하는 광고성 정보 수신 서비스의 이용 조건 및 절차, 이용자와 회사의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

제2조 (정의)
① "광고성 정보"란 회사가 이용자에게 제공하는 서비스 관련 정보, 이벤트, 프로모션, 혜택, 신규 기능 안내 등 마케팅 목적의 정보를 말합니다.
② "푸시 알림"이란 모바일 애플리케이션을 통해 이용자의 기기로 전송되는 알림 메시지를 말합니다.

제3조 (광고성 정보의 종류)
회사는 다음과 같은 광고성 정보를 제공할 수 있습니다:
① 서비스 이용 안내 및 업데이트 소식
② 이벤트 및 프로모션 정보
③ 맞춤형 채용공고 및 기업 정보
④ 씨앗 구매 및 특별 혜택 안내
⑤ 신규 서비스 및 기능 출시 소식
⑥ 사용자 설문조사 및 의견 수렴 요청

제4조 (광고성 정보 수신 동의)
① 광고성 정보 수신은 선택사항이며, 이용자는 동의를 거부할 수 있습니다.
② 동의를 거부하더라도 서비스 이용에는 제한이 없습니다. 다만, 광고성 정보 제공에 따른 혜택 정보는 받을 수 없습니다.
③ 이용자는 회원가입 시 또는 서비스 이용 중 "알람 설정" 메뉴에서 광고성 정보 수신 여부를 선택할 수 있습니다.

제5조 (광고성 정보의 전송 방법)
회사는 다음과 같은 방법으로 광고성 정보를 전송합니다:
① 모바일 푸시 알림: 앱을 통한 실시간 알림
② 전송 시간: 오전 8시부터 오후 9시까지 (야간 전송 제한)
③ 전송 빈도: 주당 최대 5회 이내 (과도한 전송 방지)

제6조 (광고성 정보 수신 동의의 철회)
① 이용자는 언제든지 광고성 정보 수신 동의를 철회할 수 있습니다.
② 수신 동의 철회는 다음 방법으로 가능합니다:
  - 앱 내 "설정" > "알람 설정" > "광고성 정보 알림" OFF
  - 푸시 알림 내 "수신 거부" 버튼 클릭
  - 고객센터 문의: itlab@itlab.io.kr, 070-7776-8229

③ 수신 동의를 철회한 경우, 즉시 광고성 정보 전송이 중단됩니다.
④ 다만, 이미 발송된 광고성 정보는 회수할 수 없습니다.

제7조 (개인정보의 수집 및 이용)
① 광고성 정보 전송을 위해 다음 정보를 수집·이용합니다:
  - 수신자 정보: 이름, 휴대폰 번호
  - 기기 정보: 푸시 알림 토큰, 기기 모델명, OS 버전
  - 서비스 이용 정보: 관심 직종, 희망 근무 지역, 서비스 이용 기록

② 수집된 정보는 광고성 정보 전송 및 맞춤형 콘텐츠 제공 목적으로만 사용됩니다.
③ 수신 동의를 철회하거나 회원 탈퇴 시 즉시 파기됩니다.

제8조 (광고성 정보의 내용)
① 회사가 전송하는 광고성 정보는 다음 내용을 포함할 수 있습니다:
  - 서비스 이용 관련 안내사항
  - 맞춤형 채용공고 및 기업 정보
  - 이벤트, 할인, 프로모션 정보
  - 씨앗 구매 혜택 및 특가 안내
  - 신규 기능 및 서비스 업데이트 소식

② 회사는 허위·과장된 광고성 정보를 전송하지 않으며, 관련 법령을 준수합니다.

제9조 (이용자의 권리)
① 이용자는 다음 권리를 가집니다:
  - 광고성 정보 수신 동의 및 철회 권리
  - 개인정보 열람 및 정정 요구 권리
  - 부정확하거나 허위 광고에 대한 신고 권리
  - 과도한 광고 전송에 대한 차단 권리

② 권리 행사는 앱 내 설정 메뉴 또는 고객센터를 통해 가능합니다.

제10조 (회사의 의무)
① 회사는 이용자가 수신 동의를 철회한 경우 즉시 광고성 정보 전송을 중단합니다.
② 회사는 야간(오후 9시~오전 8시) 시간대에는 광고성 정보를 전송하지 않습니다.
③ 회사는 과도한 빈도로 광고성 정보를 전송하지 않으며, 주당 최대 5회를 초과하지 않습니다.
④ 회사는 광고성 정보 전송 시 수신 거부 방법을 명확히 안내합니다.

제11조 (맞춤형 광고)
① 회사는 이용자의 서비스 이용 기록, 관심 직종, 희망 근무 지역 등을 분석하여 맞춤형 광고를 제공할 수 있습니다.
② 이용자는 앱 설정에서 맞춤형 광고 수신을 거부할 수 있으며, 이 경우 일반 광고만 수신됩니다.
③ 맞춤형 광고를 위한 개인정보 분석은 서비스 개선 및 사용자 경험 향상 목적으로만 사용됩니다.

제12조 (광고성 정보 전송 기록)
① 회사는 「정보통신망 이용촉진 및 정보보호 등에 관한 법률」에 따라 광고성 정보 전송 기록을 6개월간 보관합니다.
② 전송 기록에는 다음 정보가 포함됩니다:
  - 전송 일시
  - 수신자 정보
  - 전송 내용
  - 수신 동의 여부

제13조 (면책조항)
① 회사는 이용자의 기기 설정, 네트워크 상태 등으로 인해 광고성 정보가 전송되지 않거나 지연되는 경우 책임을 지지 않습니다.
② 회사는 광고성 정보를 통해 제공된 제3자의 서비스 또는 상품에 대해서는 책임을 지지 않습니다.
③ 이용자가 광고성 정보를 통해 제공받은 혜택 또는 프로모션 이용 시 발생하는 분쟁은 해당 제공자와 직접 해결해야 합니다.

제14조 (법적 근거)
본 약관은 다음 법령에 근거하여 작성되었습니다:
① 「정보통신망 이용촉진 및 정보보호 등에 관한 법률」 제50조 (영리목적의 광고성 정보 전송 제한)
② 「개인정보 보호법」 제22조 (동의를 받는 방법)
③ 「전자상거래 등에서의 소비자보호에 관한 법률」

제15조 (분쟁 해결)
① 광고성 정보 수신과 관련하여 분쟁이 발생한 경우, 이용자는 다음 기관에 상담 및 구제를 요청할 수 있습니다:
  - 한국인터넷진흥원 개인정보침해신고센터: (국번없이) 118, privacy.kisa.or.kr
  - 개인정보 분쟁조정위원회: (국번없이) 1833-6972, www.kopico.go.kr
  - 한국소비자원: (국번없이) 1372, www.kca.go.kr

② 회사는 이용자의 정당한 불만 사항을 신속하게 처리하기 위해 최선을 다합니다.

제16조 (약관의 효력 및 변경)
① 본 약관은 이용자가 동의한 시점부터 효력이 발생합니다.
② 회사는 관련 법령이나 서비스 정책 변경에 따라 본 약관을 개정할 수 있습니다.
③ 약관 개정 시 변경 내용과 적용 일자를 명시하여 적용일 7일 전부터 앱 내 공지사항을 통해 공지합니다.
④ 이용자가 변경된 약관에 동의하지 않는 경우 수신 동의를 철회할 수 있습니다.

제17조 (고객센터)
광고성 정보 수신과 관련하여 문의사항이 있는 경우 다음 고객센터로 연락하시기 바랍니다:
  - 이메일: itlab@itlab.io.kr
  - 전화: 070-7776-8229
  - 운영 시간: 평일 오전 9시 ~ 오후 6시 (주말 및 공휴일 제외)

부칙
본 약관은 2025년 1월 8일부터 시행됩니다.

[추가 안내 사항]
• 광고성 정보 수신 동의는 선택사항이며, 거부하더라도 서비스 이용에 제한이 없습니다.
• 언제든지 앱 설정에서 수신 동의를 철회할 수 있습니다.
• 수신 동의 철회 후에도 서비스 필수 안내(결제 내역, 보안 알림 등)는 발송될 수 있습니다.
• 광고성 정보는 맞춤형 채용 정보 제공을 통해 더 나은 구직 경험을 제공하기 위한 목적으로 발송됩니다.''',
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
