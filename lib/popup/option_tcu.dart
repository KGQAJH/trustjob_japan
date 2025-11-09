import 'package:flutter/material.dart';

void showTermsModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const TermsBottomSheet(),
  );
}

class TermsBottomSheet extends StatelessWidget {
  const TermsBottomSheet({super.key});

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
                          '이용약관',
                          '''제1조 (목적)  
본 약관은 사잇(이하 "회사")이 제공하는 모바일 채용 매칭 플랫폼 서비스(이하 "서비스")의 이용 조건 및 절차, 이용자와 회사의 권리·의무 및 책임사항 등을 규정함을 목적으로 합니다.

제2조 (정의)  
① "서비스"란 사용자의 위치, 이력 정보, 선호 조건 등을 기반으로 개인과 기업 간 매칭을 제공하는 모바일 채용 플랫폼을 말합니다.  
② "이용자"란 본 약관에 동의하고 회사가 제공하는 서비스를 이용하는 개인 또는 기업을 말합니다.  
③ "개인회원"은 구직자이며, "기업회원"은 구인 의사가 있는 사업자 또는 법인을 말합니다.

제3조 (약관의 효력 및 변경)  
① 본 약관은 서비스를 통해 온라인으로 공지하거나 기타 방법으로 이용자에게 통지함으로써 효력을 발생합니다.  
② 회사는 관련 법령을 위반하지 않는 범위에서 약관을 변경할 수 있으며, 변경된 약관은 본 서비스를 통해 공지합니다.

제4조 (서비스 이용)  
① 회사는 연중무휴 1일 24시간 서비스를 제공합니다. 단, 시스템 점검 등 특별한 사유가 있는 경우 사전 공지 후 서비스 이용에 제한이 있을 수 있습니다.  
② 회사는 서비스의 질을 높이기 위해 이용자의 위치정보 및 관심직군, 선호 기업 유형 등을 활용할 수 있습니다.

제5조 (이용자의 의무)  
① 이용자는 본 약관 및 관련 법령을 준수하여야 합니다.  
② 타인의 정보 도용, 허위 정보 등록 등은 법적 책임을 초래할 수 있습니다.  
③ 기업회원은 정확한 채용 정보를 제공하여야 하며, 허위/과장 광고 시 이용 제한 및 법적 책임이 따릅니다.

제6조 (회사의 의무)  
① 회사는 개인정보 보호법 등 관련 법령을 준수하며, 이용자의 정보를 보호하기 위해 최선을 다합니다.  
② 회사는 서비스 제공과 관련하여 수집된 정보를 제3자에게 제공하지 않으며, 이용자의 사전 동의 없이 광고 목적의 연락을 하지 않습니다.

제7조 (서비스의 변경 및 종료)  
① 회사는 서비스의 일부 또는 전체를 사전 공지 후 변경하거나 종료할 수 있습니다.  
② 이용자가 약관을 위반하는 경우, 회사는 서비스 이용을 제한하거나 회원 자격을 박탈할 수 있습니다.

제8조 (분쟁해결)  
회사와 이용자 간 분쟁이 발생할 경우 관련 법령에 따른 절차를 따르며, 관할법원은 회사의 본사 소재지를 기준으로 합니다.''',
                        ),
                        section(
                          '개인정보처리방침',
                          '''
사잇은 개인정보 보호를 최우선으로 생각하며, 다음과 같은 정책에 따라 이용자의 개인정보를 처리합니다.

1. 수집하는 개인정보 항목  
- 개인회원: 이름, 휴대폰 번호, 생년월일, 성별, 사진, 이력사항(학력/경력), 위치정보 등  
- 기업회원: 사업자 등록번호, 회사명, 담당자 정보, 이메일, 전화번호 등

2. 수집 목적  
- 회원 식별 및 본인 확인  
- 구직자-기업 간 매칭 서비스 제공  
- 위치 기반 근거리 매칭 제공  
- 이용자 상담 및 불만 처리  
- 마케팅 및 프로모션 안내(선택 동의 시)

3. 개인정보 보유 및 이용기간  
- 회원 탈퇴 시 즉시 파기. 단, 관계 법령에 따라 일정 기간 보관이 필요한 경우 해당 법령에 따름.

4. 제3자 제공 및 위탁  
- 회사는 이용자의 동의 없이 개인정보를 외부에 제공하지 않으며, 일부 서비스 운영을 위해 제한적으로 위탁할 수 있습니다. 위탁 시 관련 법령에 따라 안전하게 관리됩니다.

5. 개인정보의 파기  
- 수집 목적 달성 후 즉시 파기하며, 전자적 파일은 복구할 수 없는 기술적 방법으로, 종이 문서는 분쇄 또는 소각 방식으로 파기합니다.

6. 이용자의 권리  
- 이용자는 언제든지 자신의 개인정보 열람, 정정, 삭제, 처리정지 등을 요청할 수 있습니다.

7. 개인정보 보호 책임자
- 이름: itlab_privacy
- 이메일: itlab@itlab.io.kr
- 전화: 070-7776-8229
''',
                        ),
                        section(
                          '위치기반서비스 이용약관',
                          '''
제1조 (목적)  
이 약관은 사잇(이하 "회사")이 제공하는 위치기반서비스의 이용과 관련하여 회사와 이용자 간의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

제2조 (위치정보의 수집 및 이용 목적)  
회사는 다음과 같은 목적을 위해 위치정보를 수집·이용합니다.  
① 내 주변 채용 공고 노출  
② 위치 기반 개인화 매칭  
③ 거주지 기반 통계 분석 및 맞춤형 서비스 제공

제3조 (이용자의 권리)  
① 이용자는 언제든지 위치정보 수집에 대한 동의를 철회할 수 있습니다.  
② 이용자는 자신의 위치정보에 대한 열람, 정정, 삭제 등을 회사에 요청할 수 있습니다.

제4조 (보유 및 이용기간)  
회사는 위치정보를 수집일로부터 1년간 보유하며, 목적 달성 또는 철회 요청 시 즉시 파기합니다.

제5조 (제3자 제공)  
회사는 이용자의 동의 없이는 위치정보를 제3자에게 제공하지 않습니다.

제6조 (책임 및 면책)  
① 회사는 위치정보의 정확성 또는 실시간성을 보장하지 않습니다.  
② 단말기 또는 통신 상태에 따라 서비스가 제한될 수 있습니다.

제7조 (기타 사항)  
① 본 약관에 명시되지 않은 사항은 위치정보 보호 및 이용 등에 관한 법률, 개인정보보호법 및 기타 관계 법령을 따릅니다.''',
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
