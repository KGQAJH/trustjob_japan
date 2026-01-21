import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../components/popup/popup_tcu.dart';
import '../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가 필요
import 'package:shared_preferences/shared_preferences.dart';
import 'account_fold_scope.dart';

class AccountTcu extends StatefulWidget {
  const AccountTcu({super.key});

  @override
  State<AccountTcu> createState() => _AccountTcuState();
}

class _AccountTcuState extends State<AccountTcu> {
  late List<Map<String, dynamic>> terms;
  String userType = 'user'; // ✅ 기본값으로 초기화
  bool allChecked = false;
  Map<String, dynamic> snsUserInfo = {}; // ✅ SNS 정보 저장

  @override
  void initState() {
    super.initState();

    terms = []; // 초기화만 먼저 해두고...

    // context 접근은 frame 이후 안전하게
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final parsedArgs =
          args is Map<String, dynamic> ? args : <String, dynamic>{};
      userType = parsedArgs['type'] ?? 'user';
      snsUserInfo = Map<String, dynamic>.from(parsedArgs); // ✅ SNS 정보 저장

      final raw = <Map<String, dynamic>>[
        {
          'title': userType == 'user' ? '서비스 이용약관' : '업체 회원 서비스 이용약관',
          'required': true,
          'content': userType == 'user'
              ? '''
제1조 (목적)
본 약관은 사잇(이하 "회사")이 제공하는 AI 기반 구인구직 매칭 플랫폼 및 직잡 서비스(이하 "서비스")의 이용 조건 및 절차, 이용자와 회사의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

제2조 (정의)
① "서비스"란 AI 알고리즘을 활용하여 구직자와 업체를 매칭하고, 직잡(직거래 일자리) 게시판, 채팅, 프로필 관리, 일자리 검색 등의 기능을 제공하는 통합 구인구직 플랫폼을 말합니다.
② "이용자"란 본 약관에 동의하고 회사가 제공하는 서비스를 이용하는 모든 개인 또는 업체를 말합니다.
③ "개인회원"은 구직 활동을 목적으로 서비스를 이용하는 개인을 말합니다.
④ "업체회원"은 구인 활동을 목적으로 서비스를 이용하는 사업자 또는 법인을 말합니다.
⑤ "매칭"이란 AI 알고리즘이 개인회원과 업체회원의 조건을 분석하여 상호 적합한 상대를 추천하는 기능을 말합니다.
⑥ "씨앗"이란 서비스 내에서 프리미엄 기능 이용을 위해 사용되는 가상 화폐를 말합니다.
⑦ "직잡"이란 개인 간 또는 개인과 업체 간 직접 거래 형태의 단기·일용 일자리를 등록하고 매칭하는 서비스를 말합니다.

제3조 (약관의 효력 및 변경)
① 본 약관은 서비스 화면에 게시하거나 기타의 방법으로 회원에게 공지함으로써 효력이 발생합니다.
② 회사는 필요한 경우 관련 법령을 위반하지 않는 범위에서 본 약관을 개정할 수 있습니다.
③ 약관이 변경되는 경우 회사는 변경사항을 시행일자 7일 전부터 공지하며, 회원에게 불리한 변경인 경우 30일 전부터 공지합니다.

제4조 (서비스의 제공)
① 회사는 다음과 같은 서비스를 제공합니다:
  - AI 기반 구직자-업체 매칭
  - 직잡(직거래 일자리) 게시 및 검색
  - 실시간 채팅 및 메시징
  - 프로필 및 이력서 관리
  - 위치 기반 주변 일자리 검색 (앱 사용 중에만)
  - 일자리 게시 및 지원
  - 업체 정보 조회 및 리뷰
  - 리뷰 및 평가 시스템
  - 씨앗 구매 및 프리미엄 기능
  - 숏폼 콘텐츠 등록 및 조회
② 서비스는 연중무휴 1일 24시간 제공됨을 원칙으로 하나, 시스템 정기점검, 증설 및 교체 등의 사유로 서비스가 일시 중단될 수 있습니다.

제5조 (회원가입)
① 회원가입은 이용자가 본 약관의 내용에 동의하고 회원가입 신청을 한 후 회사가 이를 승낙함으로써 체결됩니다.
② 회원가입 시 정확한 정보를 제공해야 하며, 허위 정보 제공 시 법적 책임을 질 수 있습니다.

제6조 (이용자의 의무)
① 이용자는 본 약관 및 관련 법령을 준수하여야 합니다.
② 타인의 정보 도용, 허위 정보 등록, 명의 도용 등의 행위를 금지합니다.
③ 타인에게 불쾌감을 주는 메시지, 성희롱, 욕설, 차별적 발언 등의 행위를 금지합니다.
④ 이용자는 자신의 계정 정보를 타인에게 양도하거나 대여할 수 없습니다.
⑤ 직잡 서비스 이용 시 허위 일자리 게시, 불법적인 업무 모집, 사기 행위 등을 금지합니다.

제7조 (회사의 의무)
① 회사는 개인정보 보호법 등 관련 법령을 준수하며 이용자의 정보를 보호합니다.
② 회사는 안정적인 서비스 제공을 위해 최선을 다하며, 지속적으로 서비스를 개선합니다.
③ 회사는 이용자의 의견이나 불만이 정당하다고 판단되는 경우 이를 처리하기 위해 노력합니다.

제8조 (씨앗 및 유료 서비스)
① 회사는 프리미엄 기능 이용을 위한 유료 서비스를 제공할 수 있습니다.
② 씨앗은 현금 또는 다른 결제수단을 통해 구매할 수 있으며, 구매한 씨앗의 환불은 관련 법령에 따릅니다.
③ 씨앗의 유효기간, 사용방법 등은 서비스 내에서 별도로 안내합니다.
④ 광고 상품(프리미엄, 스페셜, 베이직 등)은 씨앗으로 구매할 수 있으며, 구매 즉시 적용됩니다.

제9조 (매칭 서비스의 특성)
① 매칭 결과는 AI 알고리즘에 의해 생성되며, 회사는 매칭의 정확성을 보장하지 않습니다.
② 매칭 후 실제 채용 여부는 이용자 간의 협의에 달려 있으며, 회사는 채용 성사에 대한 책임을 지지 않습니다.

제10조 (직잡 서비스)
① 직잡은 개인 간 또는 개인과 업체 간 직접 거래 형태의 단기·일용 일자리를 등록하고 매칭하는 서비스입니다.
② 직잡 게시물 작성 시 정확한 업무 내용, 급여 정보, 근무 조건 등을 명시해야 합니다.
③ 회사는 직잡을 통해 체결된 계약의 이행, 급여 지급 등에 대해 책임지지 않습니다.
④ 직잡 거래 완료 후 상호 리뷰를 작성할 수 있으며, 허위 리뷰 작성 시 제재를 받을 수 있습니다.
⑤ 불법적인 업무, 성인 업종, 다단계, 사행성 업무 등의 게시는 금지됩니다.

제11조 (채팅 및 커뮤니케이션)
① 이용자 간 채팅 내용은 법령 위반 여부 확인을 위해 모니터링될 수 있습니다.
② 채팅 중 불법적이거나 부적절한 내용이 발견될 경우 회사는 해당 메시지를 삭제하고 이용을 제한할 수 있습니다.

제12조 (서비스 이용 제한)
① 회사는 다음 각 호에 해당하는 경우 사전 통지 없이 서비스 이용을 제한하거나 계약을 해지할 수 있습니다:
  - 본 약관 또는 관련 법령 위반
  - 허위 정보 제공 또는 타인 명의 도용
  - 다른 이용자에 대한 괴롭힘, 성희롱, 차별 등의 행위
  - 반복적인 신고 누적
  - 직잡에서 허위 게시물 등록 또는 사기 행위
② 이용 제한을 받은 회원은 회사가 정한 절차에 따라 이의신청을 할 수 있습니다.

제13조 (신고 및 제재)
① 이용자는 다른 이용자의 부적절한 행위를 회사에 신고할 수 있습니다.
② 회사는 신고 내용을 확인하여 적절한 조치를 취할 수 있으며, 허위 신고 시 신고자도 제재할 수 있습니다.

제14조 (면책조항)
① 회사는 천재지변, 전쟁, 테러 등 불가항력적인 사유로 서비스를 제공할 수 없는 경우 책임이 면제됩니다.
② 회사는 이용자 간의 분쟁에 대해 개입할 의무가 없으며, 이로 인한 손해를 배상할 책임이 없습니다.
③ 회사는 이용자가 게시한 정보, 자료의 신뢰도, 정확성에 대해 책임지지 않습니다.
④ 회사는 직잡을 통해 이루어진 거래에 대해 중개 역할만 수행하며, 거래 당사자 간 분쟁에 대해 책임지지 않습니다.

제15조 (분쟁해결)
① 회사와 이용자 간 분쟁이 발생한 경우 상호 협의를 통해 해결합니다.
② 협의가 이루어지지 않을 경우 회사의 본사 소재지를 관할하는 법원을 전속 관할법원으로 합니다.

제16조 (기타)
본 약관에 명시되지 않은 사항은 관련 법령 및 상관례에 따릅니다.

부칙
본 약관은 2025년 1월 8일부터 시행됩니다.
본 약관은 2025년 12월 11일에 개정되었습니다.'''
              : '''
제1조 (목적)
본 약관은 사잇(이하 "회사")이 제공하는 AI 기반 구인구직 매칭 플랫폼 및 직잡 서비스(이하 "서비스")를 업체회원이 이용함에 있어 회사와 업체 회원 간의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

제2조 (정의)
① "서비스"란 AI 알고리즘을 활용하여 구직자와 업체를 매칭하고, 직잡(직거래 일자리) 게시판, 채용공고 등록, 인재 검색, 채팅 등의 기능을 제공하는 통합 구인구직 플랫폼을 말합니다.
② "업체회원"이란 본 약관에 동의하고 구인 활동을 목적으로 서비스를 이용하는 법인 또는 사업자를 말합니다.
③ "개인회원"이란 구직 활동을 목적으로 서비스를 이용하는 개인을 말합니다.
④ "매칭"이란 AI 알고리즘이 업체회원과 개인회원의 조건을 분석하여 상호 적합한 상대를 추천하는 기능을 말합니다.
⑤ "씨앗"이란 서비스 내에서 프리미엄 기능 이용을 위해 사용되는 가상 화폐를 말합니다.
⑥ "직잡"이란 개인 간 또는 개인과 업체 간 직접 거래 형태의 단기·일용 일자리를 등록하고 매칭하는 서비스를 말합니다.

제3조 (약관의 효력 및 변경)
① 본 약관은 업체회원이 서비스 가입 시 동의함으로써 효력을 발생합니다.
② 회사는 필요한 경우 관련 법령을 위반하지 않는 범위에서 본 약관을 개정할 수 있습니다.
③ 약관이 변경되는 경우 회사는 변경사항을 시행일자 7일 전부터 공지하며, 업체회원에게 불리한 변경인 경우 30일 전부터 공지합니다.

제4조 (서비스의 제공)
① 회사는 업체회원에게 다음과 같은 서비스를 제공합니다:
  - AI 기반 인재 추천 및 매칭
  - 직잡(직거래 일자리) 게시 및 검색
  - 채용공고 등록 및 관리
  - 구직자 프로필 검색 및 열람
  - 실시간 채팅 및 메시징
  - 위치 기반 주변 인재 검색 (앱 사용 중에만)
  - 업체 정보 등록 및 관리
  - 업체 리뷰 및 평가 조회
  - 씨앗 구매 및 프리미엄 기능
  - 광고 상품(프리미엄, 스페셜, 베이직) 구매
  - 숏폼 콘텐츠 등록 및 관리
② 서비스는 연중무휴 1일 24시간 제공됨을 원칙으로 하나, 시스템 정기점검 등의 사유로 일시 중단될 수 있습니다.

제5조 (업체회원 가입)
① 업체회원 가입은 사업자 등록번호 인증을 통해 이루어집니다.
② 업체회원은 정확한 사업자 정보를 제공해야 하며, 허위 정보 제공 시 법적 책임을 질 수 있습니다.

제6조 (업체회원의 의무)
① 업체회원은 정확하고 사실에 기반한 채용 정보만을 등록해야 합니다.
② 허위·과장 채용공고, 실제 채용 의사 없는 공고 등록은 금지되며, 이를 위반할 경우 서비스 이용이 제한됩니다.
③ 개인회원에게 불쾌감을 주는 메시지, 성희롱, 차별적 발언 등의 행위를 금지합니다.
④ 관련 노동법령(근로기준법, 남녀고용평등법 등)을 준수해야 합니다.
⑤ 직잡 서비스 이용 시 허위 일자리 게시, 불법적인 업무 모집, 사기 행위 등을 금지합니다.

제7조 (회사의 의무)
① 회사는 서비스 제공을 위한 기술적 조치를 성실히 이행하며, 업체회원의 정보를 안전하게 보호합니다.
② 회사는 업체회원의 사전 동의 없이 광고나 마케팅 등의 목적으로 연락하지 않습니다.
③ 회사는 안정적인 서비스 제공을 위해 최선을 다하며, 지속적으로 서비스를 개선합니다.

제8조 (씨앗 및 유료 서비스)
① 회사는 업체회원을 위한 프리미엄 기능을 제공할 수 있습니다.
② 씨앗은 현금 또는 다른 결제수단을 통해 구매할 수 있으며, 구매한 씨앗의 환불은 관련 법령에 따릅니다.
③ 광고 상품(프리미엄, 스페셜, 베이직, 서치 광고 등)은 씨앗으로 구매할 수 있으며, 구매 즉시 적용됩니다.
④ 광고 상품은 7일간 유효하며, 동일 등급의 광고는 한 업체만 이용할 수 있습니다.

제9조 (매칭 서비스의 특성)
① 매칭 결과는 AI 알고리즘에 의해 생성되며, 회사는 매칭의 정확성을 보장하지 않습니다.
② 매칭 후 실제 채용 여부는 업체회원과 개인회원 간의 협의에 달려 있으며, 회사는 채용 성사에 대한 책임을 지지 않습니다.

제10조 (직잡 서비스)
① 직잡은 개인 간 또는 개인과 업체 간 직접 거래 형태의 단기·일용 일자리를 등록하고 매칭하는 서비스입니다.
② 직잡 게시물 작성 시 정확한 업무 내용, 급여 정보, 근무 조건 등을 명시해야 합니다.
③ 회사는 직잡을 통해 체결된 계약의 이행, 급여 지급 등에 대해 책임지지 않습니다.
④ 직잡 거래 완료 후 상호 리뷰를 작성할 수 있으며, 허위 리뷰 작성 시 제재를 받을 수 있습니다.
⑤ 불법적인 업무, 성인 업종, 다단계, 사행성 업무 등의 게시는 금지됩니다.

제11조 (채용공고 관리)
① 업체회원이 등록한 채용공고는 회사의 운영정책에 따라 검토될 수 있습니다.
② 불법적이거나 부적절한 내용이 포함된 채용공고는 삭제될 수 있습니다.

제12조 (서비스 이용 제한)
① 회사는 다음 각 호에 해당하는 경우 사전 통보 없이 서비스 이용을 제한하거나 계약을 해지할 수 있습니다:
  - 본 약관 또는 관련 법령 위반
  - 허위·과장 채용공고 등록
  - 다른 이용자에 대한 괴롭힘, 성희롱, 차별 등의 행위
  - 반복적인 신고 누적
  - 직잡에서 허위 게시물 등록 또는 사기 행위
② 반복적 허위 채용공고 또는 악용 사례가 발생할 경우, 영구 정지 조치를 취할 수 있습니다.

제13조 (신고 및 제재)
① 개인회원은 부적절한 채용공고나 업체회원의 행위를 신고할 수 있습니다.
② 회사는 신고 내용을 확인하여 적절한 조치를 취할 수 있습니다.

제14조 (면책조항)
① 회사는 업체회원이 게시한 채용 정보나 메시지에 대해 법적 책임을 지지 않으며, 해당 정보는 작성자의 책임 하에 관리됩니다.
② 회사는 천재지변, 전쟁, 테러 등 불가항력적인 사유로 서비스를 제공할 수 없는 경우 책임이 면제됩니다.
③ 회사는 업체회원과 개인회원 간의 분쟁에 대해 개입할 의무가 없으며, 이로 인한 손해를 배상할 책임이 없습니다.
④ 회사는 직잡을 통해 이루어진 거래에 대해 중개 역할만 수행하며, 거래 당사자 간 분쟁에 대해 책임지지 않습니다.

제15조 (분쟁해결)
① 회사와 업체회원 간 분쟁이 발생한 경우 상호 협의를 통해 해결합니다.
② 협의가 이루어지지 않을 경우 회사의 본사 소재지를 관할하는 법원을 전속 관할법원으로 합니다.

제16조 (기타)
본 약관에 명시되지 않은 사항은 관련 법령 및 상관례에 따릅니다.

부칙
본 약관은 2025년 1월 8일부터 시행됩니다.
본 약관은 2025년 12월 3일에 개정되었습니다.''',
        },
        {
          'title': '개인정보 수집 및 처리 방침',
          'required': true,
          'content': '''
사잇(이하 "회사")은 개인정보 보호법, 정보통신망 이용촉진 및 정보보호 등에 관한 법률 등 관련 법령을 준수하며, 이용자의 개인정보를 다음과 같이 처리합니다.

제1조 (수집하는 개인정보의 항목)

[필수 수집 항목]
• 개인회원(구직자) - 일반 가입:
  - 회원가입 시: 휴대폰 번호, 이름, 생년월일, 성별
  - 프로필 작성 시: 프로필 사진, 학력, 경력, 자격증, 희망 직종, 희망 연봉, 근무 지역 선호도
  - 서비스 이용 시: 위치정보(앱 사용 중), 기기 정보, IP 주소, 접속 로그
  - 직잡 이용 시: 게시물 내용, 거래 기록, 리뷰 내용

• 개인회원(구직자) - SNS 로그인:
  - 카카오 로그인: [필수] 이름, 전화번호 / [선택] 성별, 생일, 출생 연도
  - 네이버 로그인: [필수] 회원이름, 휴대전화번호 / [선택] 성별, 출생연도, 생일
  - 구글 로그인: [필수] 이름, 이메일
  - 애플 로그인: [필수] 이름, 이메일 (이메일 숨기기 선택 가능)
  - 앱 내 추가 수집: 주소, 프로필 사진, 학력, 경력 등

• 업체회원:
  - 회원가입 시: 사업자 등록번호, 회사명, 대표자명, 담당자 이름, 휴대폰 번호, 이메일
  - 서비스 이용 시: 위치정보(앱 사용 중), 기기 정보, IP 주소, 접속 로그
  - 직잡 이용 시: 게시물 내용, 거래 기록, 리뷰 내용
  - 광고 상품 이용 시: 광고 구매 기록, 노출 통계
  ※ 업체회원은 SNS 로그인(카카오, 네이버, 구글, 애플)을 이용할 수 없습니다.

[선택 수집 항목]
• 개인회원: 포트폴리오, 자기소개서, 추가 자격증, 숏폼 콘텐츠
• 업체회원: 회사 소개, 회사 로고, 복리후생 정보, 숏폼 콘텐츠

제2조 (개인정보의 수집 및 이용 목적)

① 회원 관리
  - 본인 확인, 회원 식별, 부정 이용 방지
  - 고충처리, 분쟁 조정을 위한 기록 보존

② 서비스 제공
  - AI 기반 구직자-업체 매칭 서비스 제공
  - 직잡(직거래 일자리) 게시 및 매칭 서비스 제공
  - 위치 기반 주변 일자리 검색 서비스 제공 (앱 사용 중에만)
  - 실시간 채팅 및 메시징 서비스 제공
  - 씨앗 구매 및 프리미엄 서비스 제공
  - 광고 상품 제공 및 노출 관리
  - 리뷰 및 평가 서비스 제공

③ 서비스 개선 및 통계 분석
  - 서비스 이용 통계 분석 및 신규 서비스 개발

제3조 (개인정보의 보유 및 이용기간)

회사는 원칙적으로 개인정보 수집·이용 목적이 달성된 후에는 해당 정보를 지체 없이 파기합니다. 단, 다음의 정보에 대해서는 아래의 이유로 명시한 기간 동안 보존합니다.

• 회원 정보: 회원 탈퇴 시까지
• 채팅 기록: 1년 (분쟁 해결 목적)
• 매칭 기록: 1년
• 직잡 거래 기록: 1년 (분쟁 해결 목적)
• 리뷰 기록: 회원 탈퇴 시까지
• 결제 기록: 5년 (전자상거래 등에서의 소비자보호에 관한 법률)
• 접속 로그: 3개월 (통신비밀보호법)

제4조 (개인정보의 제3자 제공)

① 회사는 원칙적으로 이용자의 개인정보를 제3자에게 제공하지 않습니다. 다만, 다음의 경우에는 예외로 합니다:
  - 이용자가 사전에 동의한 경우
  - 법령의 규정에 의거하거나, 수사 목적으로 법령에 정해진 절차와 방법에 따라 수사기관의 요구가 있는 경우

② 매칭 서비스 제공을 위해 다음 정보는 상대방에게 공개됩니다:
  - 개인회원 → 업체회원: 이름, 연령대, 학력, 경력, 희망 직종, 프로필 사진
  - 업체회원 → 개인회원: 회사명, 업종, 채용공고 정보, 회사 로고

③ 이용자가 등록한 프로필 사진 및 이미지의 노출 범위:
  - 광고 서비스 이용 시: 이용자가 등록한 프로필 사진 및 이미지는 서비스 내 광고 영역에 노출될 수 있습니다.
  - 지원하기 진행 시: 개인회원이 기업에 지원할 경우, 해당 기업회원에게 프로필 사진 및 등록된 이미지가 노출됩니다.
  - 매칭 서비스 이용 시: AI 매칭을 통해 추천된 상대방에게 프로필 사진이 노출될 수 있습니다.
  - 이용자는 프로필 숨기기 기능을 통해 프로필 노출을 제한할 수 있습니다.

④ 직잡 서비스 제공을 위해 다음 정보는 거래 상대방에게 공개됩니다:
  - 게시자: 닉네임, 프로필 사진, 리뷰 점수
  - 지원자: 닉네임, 프로필 사진, 리뷰 점수

제5조 (개인정보 처리의 위탁)

① 회사는 서비스 향상을 위해 개인정보 처리 업무를 외부 전문업체에 위탁할 수 있습니다.

② 현재 개인정보 처리 위탁 현황:
  - AWS(Amazon Web Services): 클라우드 서버 호스팅
  - 결제대행사: 씨앗 결제 처리
  - 문자발송 업체(NCP SENS): SMS 인증

제6조 (개인정보의 파기)

① 회사는 개인정보 보유기간의 경과, 처리목적 달성 등 개인정보가 불필요하게 되었을 때에는 지체 없이 해당 개인정보를 파기합니다.

② 파기 방법:
  - 전자적 파일: 복구 불가능한 방법으로 영구 삭제
  - 종이 문서: 분쇄 또는 소각

제7조 (이용자의 권리와 행사 방법)

① 이용자는 언제든지 다음 각 호의 권리를 행사할 수 있습니다:
  - 개인정보 열람 요구
  - 개인정보 정정·삭제 요구
  - 개인정보 처리정지 요구

② 권리 행사는 앱 내 설정 메뉴 또는 고객센터를 통해 가능합니다.

제8조 (개인정보의 안전성 확보조치)

회사는 개인정보의 안전성 확보를 위해 다음과 같은 조치를 취하고 있습니다:
  - 개인정보 암호화
  - 해킹 등에 대비한 기술적 대책
  - 개인정보 접근 제한
  - 접속 기록의 보관 및 위조·변조 방지

제9조 (개인정보 보호책임자)

① 회사는 개인정보 처리에 관한 업무를 총괄해서 책임지고, 개인정보 처리와 관련한 정보주체의 불만처리 및 피해구제 등을 위하여 아래와 같이 개인정보 보호책임자를 지정하고 있습니다.

개인정보 보호책임자
  - 성명: itlab_privacy
  - 연락처: 070-7776-8229
  - 이메일: itlab@itlab.io.kr

② 이용자는 회사의 서비스를 이용하시면서 발생한 모든 개인정보 보호 관련 문의, 불만처리, 피해구제 등에 관한 사항을 개인정보 보호책임자에게 문의하실 수 있습니다.

제10조 (권익침해 구제방법)

이용자는 아래의 기관에 대해 개인정보 침해에 대한 피해구제, 상담 등을 문의하실 수 있습니다.

  - 개인정보 침해신고센터: (국번없이) 118, privacy.kisa.or.kr
  - 개인정보 분쟁조정위원회: (국번없이) 1833-6972, www.kopico.go.kr
  - 대검찰청 사이버범죄수사단: (국번없이) 1301, www.spo.go.kr
  - 경찰청 사이버안전국: (국번없이) 182, cyberbureau.police.go.kr

부칙
본 방침은 2025년 1월 8일부터 시행됩니다.
본 방침은 2025년 12월 17일에 개정되었습니다.''',
        },
        {
          'title': '위치정보서비스 이용약관',
          'required': false,
          'content': '''
제1조 (목적)
이 약관은 사잇(이하 "회사")이 제공하는 위치기반서비스의 이용과 관련하여 회사와 이용자 간의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

제2조 (정의)
① "위치정보"란 이동성이 있는 물건 또는 개인이 특정한 시간에 존재하거나 존재하였던 장소에 관한 정보를 말합니다.
② "위치기반서비스"란 위치정보를 이용하여 제공하는 서비스를 말합니다.

제3조 (서비스의 내용)
회사는 이용자의 위치정보를 활용하여 다음과 같은 서비스를 제공합니다:
① 주변 채용공고 검색 및 표시 ("니어" 기능)
② 위치 기반 맞춤형 일자리 추천
③ 출퇴근 거리를 고려한 구인구직 매칭
④ 지역별 통계 및 트렌드 분석

**중요: 위치정보는 앱 사용 중에만 수집됩니다**
회사는 이용자가 앱을 사용하는 동안에만 위치정보를 수집하며, 앱이 백그라운드 상태이거나 종료된 상태에서는 위치정보를 수집하지 않습니다.

제4조 (위치정보의 수집 방법 및 시점)
① 위치정보는 GPS, Wi-Fi, 기지국 정보 등을 통해 수집됩니다.
② 위치정보 수집은 이용자가 다음의 기능을 사용할 때만 이루어집니다:
  - "니어" 탭에서 주변 검색 기능 사용 시
  - 위치 기반 매칭 기능 이용 시
③ 위치정보 수집 전 명시적 고지:
  - 회사는 위치정보 수집 전 이용자에게 수집 목적을 명확히 설명하는 다이얼로그를 표시합니다.
  - 이용자가 동의한 경우에만 위치정보를 수집합니다.

제5조 (위치정보의 이용 또는 제공)
① 회사는 이용자의 동의 없이 위치정보를 제3자에게 제공하지 않습니다.
② 매칭 서비스 제공을 위해 대략적인 지역 정보(시/군/구 수준)만 상대방에게 공개될 수 있습니다.

제6조 (개인위치정보주체의 권리)
① 이용자는 언제든지 위치정보 수집 및 이용에 대한 동의를 철회할 수 있습니다.
② 동의 철회는 앱 설정 메뉴 또는 단말기 설정에서 가능합니다.
③ 이용자는 자신의 위치정보 수집·이용·제공사실 확인 자료를 열람 또는 고지받을 수 있습니다.

제7조 (법정대리인의 권리)
회사는 만 14세 미만 아동의 위치정보는 수집하지 않습니다.

제8조 (위치정보의 보유 및 이용기간)
① 회사는 위치정보를 다음과 같이 보유 및 이용합니다:
② 구체적인 보유 및 이용 기간:
  - 실시간 위치 검색: 즉시 파기 (일시적으로만 사용)
  - 위치 기반 검색 기록: 수집 후 1년
  - 통계 분석용 위치 정보: 익명화 처리 후 1년

제9조 (위치정보의 파기)
① 이용자가 동의를 철회하거나 보유기간이 경과한 경우 회사는 위치정보를 지체 없이 파기합니다.
② 다만, 다른 법령에 따라 보관해야 하는 경우에는 해당 법령에서 정한 기간 동안 보관합니다.

제10조 (위치정보 보호책임자)
회사는 위치정보를 적절히 관리·보호하고 이용자의 불만을 처리하기 위하여 다음과 같이 위치정보 보호책임자를 지정하고 있습니다.

위치정보 보호책임자
  - 성명: itlab_privacy
  - 연락처: 070-7776-8229
  - 이메일: itlab@itlab.io.kr

제11조 (손해배상)
① 회사가 위치정보의 보호 및 이용 등에 관한 법률 제15조 내지 제26조의 규정을 위반한 행위로 이용자에게 손해가 발생한 경우, 이용자는 회사에 대하여 손해배상을 청구할 수 있습니다.

제12조 (면책)
① 회사는 다음 각 호의 경우로 서비스를 제공할 수 없는 경우 이로 인하여 이용자에게 발생한 손해에 대해서는 책임을 부담하지 않습니다:
  - 천재지변 또는 이에 준하는 불가항력의 상태가 있는 경우
  - 서비스 제공을 위하여 회사와 서비스 제휴계약을 체결한 제3자의 고의적인 서비스 방해가 있는 경우
  - 이용자의 귀책사유로 서비스 이용에 장애가 있는 경우
  - 제1호 내지 제3호를 제외한 기타 회사의 고의·과실이 없는 사유로 인한 경우

② 회사는 위치정보의 정확성, 신뢰성에 대해 보증하지 않으며, 정확성 또는 신뢰성이 없음으로 인해 발생하는 손해에 대해서는 책임을 부담하지 않습니다.

제13조 (분쟁의 조정 및 기타)
① 회사는 위치정보와 관련된 분쟁에 대해 당사자간 협의가 이루어지지 아니하거나 협의를 할 수 없는 경우에는 위치정보의 보호 및 이용 등에 관한 법률 제28조의 규정에 의한 방송통신위원회에 재정을 신청할 수 있습니다.

제14조 (사업자 정보)
  - 상호: 사잇
  - 대표자: 이승주
  - 주소: 서울시 송파구 올림픽로 4길 42
  - 전화: 070-7776-8229
  - 이메일: itlab@itlab.io.kr

제15조 (규정의 준용)
① 본 약관은 대한민국 법령에 의하여 규정되고 이행됩니다.
② 본 약관에 명시되지 않은 사항은 위치정보의 보호 및 이용 등에 관한 법률, 개인정보보호법, 정보통신망 이용촉진 및 정보보호 등에 관한 법률 등 관계법령 및 회사의 이용약관에 따릅니다.

부칙
본 약관은 2025년 1월 8일부터 시행됩니다.''',
        },
        {
          'title': '마케팅 활용/광고성 정보 수신동의',
          'required': false,
          'content': '''
제1조 (목적)
본 약관은 사잇(이하 "회사")이 이용자에게 마케팅 정보 및 광고성 정보를 제공함에 있어 관련 사항을 명확히 안내하고, 수신에 대한 이용자의 동의를 얻기 위한 것입니다.

제2조 (광고성 정보의 정의)
"광고성 정보"란 회사가 이용자에게 영리 목적의 광고성 정보를 전송하기 위해 수집한 이용자의 개인정보를 말합니다.

제3조 (수집 및 이용 항목)
회사는 다음과 같은 정보를 마케팅 활용 목적으로 수집·이용할 수 있습니다:

① 기본 정보
  - 이름, 휴대전화번호, 이메일 주소
  - 성별, 연령대

② 서비스 이용 정보
  - 관심 직무, 희망 근무지역
  - 활동 이력, 매칭 내역
  - 열람한 채용공고 또는 프로필 정보
  - 앱 사용 패턴 및 빈도

제4조 (활용 목적)
회사는 수집된 정보를 바탕으로 다음과 같은 목적에 한해 정보를 활용합니다:

① 맞춤형 서비스 제공
  - 개인회원: 맞춤형 채용공고 추천
  - 업체회원: 맞춤형 인재 추천

② 이벤트 및 프로모션 안내
  - 사잇 앱 내 새로운 기능 및 서비스 소개
  - 이벤트, 프로모션, 할인 혜택 안내
  - 씨앗 충전 이벤트 및 프리미엄 기능 안내

③ 제휴 혜택 제공
  - 제휴사의 채용 관련 혜택 및 서비스 안내
  - 구직/구인 활동에 도움이 되는 관련 서비스 소개

제5조 (광고성 정보 수신 동의)
① 회사는 이용자의 사전 동의를 받은 경우에 한해 광고성 정보를 발송할 수 있습니다.
② 광고성 정보는 다음의 수단을 통해 발송될 수 있습니다:
  - 문자메시지(SMS/LMS/MMS)
  - 이메일
  - 앱 푸시 알림(Push Notification)
  - 카카오톡 알림톡
③ 이용자는 수신 수단별로 선택적으로 동의할 수 있습니다.

제6조 (동의 철회 및 거부 방법)
① 이용자는 언제든지 마케팅 정보 수신 동의를 철회할 수 있습니다.
② 동의 철회 방법:
  - 앱 설정 > 알림 설정 메뉴에서 직접 변경
  - 수신한 문자메시지 또는 이메일 내 수신거부 링크 클릭
  - 고객센터 문의
③ 동의 철회 후 처리:
  - 철회 요청 후 즉시 마케팅 정보 발송이 중지됩니다.
  - 다만, 발송 준비 중인 메시지는 발송될 수 있습니다.

제7조 (동의 거부 시 불이익)
① 마케팅 정보 수신에 동의하지 않더라도 회사가 제공하는 기본 서비스 이용에는 제한이 없습니다.
② 다만, 맞춤형 추천, 이벤트 안내 등의 혜택을 받지 못할 수 있습니다.

제8조 (필수 운영성 알림)
동의 철회 후에도 다음의 필수 운영성 알림은 계속 발송될 수 있습니다:
  - 회원 가입, 비밀번호 변경 등 본인 확인 관련 알림
  - 매칭 성사, 채팅 메시지 수신 등 서비스 이용 관련 알림
  - 이용약관 및 개인정보처리방침 변경 안내
  - 서비스 장애, 점검 등 중요 공지사항
  - 법령에 따라 의무적으로 발송해야 하는 알림

제9조 (보관 및 이용 기간)
① 마케팅 활용 동의일로부터 회원 탈퇴 또는 동의 철회 시까지 보관 및 이용됩니다.
② 동의 철회 요청 시 즉시 관련 정보의 마케팅 활용이 중지됩니다.

제10조 (정보주체의 권리)
이용자는 개인정보 보호법에 따라 다음과 같은 권리를 행사할 수 있습니다:
  - 개인정보 열람 요구
  - 개인정보 정정·삭제 요구
  - 개인정보 처리정지 요구

제11조 (관계 법령)
본 약관은 다음의 법령을 준수합니다:
  - 정보통신망 이용촉진 및 정보보호 등에 관한 법률
  - 개인정보 보호법
  - 전자상거래 등에서의 소비자보호에 관한 법률

제12조 (기타)
① 본 약관은 개인정보 수집 및 이용 동의와 별도로 작성됩니다.
② 본 약관에 명시되지 않은 사항은 관련 법령 및 회사의 개인정보처리방침에 따릅니다.

부칙
본 약관은 2025년 1월 8일부터 시행됩니다.
''',
        },
      ];

      setState(() {
        terms = List.generate(raw.length, (i) {
          final prev = (terms.length > i) ? terms[i] : {};
          return {
            ...raw[i],
            'checked': prev['checked'] ?? false,
            'agreedAt': prev['agreedAt'], // 이전 값 보존
            'onTap': () {
              showTermsModal(
                context,
                title: raw[i]['title'],
                content: raw[i]['content'],
                onAgree: () {
                  setState(() {
                    terms[i]['checked'] = true;
                    allChecked = terms.every((e) => e['checked'] == true);
                  });
                },
              );
            }
          };
        });
      });
    });
  }

  void onAllChanged(bool? val) {
    final isChecked = val ?? false;
    final now = DateTime.now().toIso8601String();

    setState(() {
      allChecked = isChecked;
      for (var term in terms) {
        term['checked'] = isChecked;
        term['agreedAt'] = isChecked ? now : null;
      }
    });
  }

  void onItemChanged(int index, bool? val) {
    setState(() {
      terms[index]['checked'] = val ?? false;
      allChecked = terms.every((e) => e['checked'] == true);
    });
  }

  @override
  Widget build(BuildContext context) {
    // userType에 따라 진행도 설정
    final int totalSteps = (userType == 'corp') ? 6 : 5;
    final int currentStep = 2; // 이 페이지는 항상 2번째 단계

    return AccountFoldScope(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            TopNavigationAccount(
              title: '이용약관',
              highlightedStep: currentStep,
              totalSteps: totalSteps, // ✅ 회원 타입별 총 단계 다르게
              onBack: () async {
                // ✅ SNS 로그인 관련 SharedPreferences 초기화
                final prefs = await SharedPreferences.getInstance();

                // SNS 로그인 정보 삭제
                await prefs.remove('userId');
                await prefs.remove('corpId');
                await prefs.remove('snsType');
                await prefs.remove('snsId');
                await prefs.remove('snsEmail');
                await prefs.remove('snsName');
                await prefs.remove('service_terms');
                await prefs.remove('information_terms');
                await prefs.remove('gps_terms');
                await prefs.remove('marketing_terms');
                await prefs.remove('terms_agree_time');

                // 로그인 페이지로 이동 (스택 초기화)
                if (context.mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/login',
                    (route) => false,
                  );
                }
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(height: 30.h),
                    buildWelcomeSection(),
                    SizedBox(height: 20.h),
                    buildAgreementSection(
                      allChecked: allChecked,
                      onAllChanged: onAllChanged,
                      terms: terms,
                      onItemChanged: onItemChanged,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: SizedBox(
            height: 50.h,
            child: InkWell(
              onTap: terms
                      .where((e) => e['required'] == true && e['checked'] != true)
                      .isEmpty
                  ? () async {
                      final now = DateTime.now().toIso8601String();

                      final payload = {
                        'type': userType,
                        'terms': terms
                            .map((e) => {
                                  'title': e['title'],
                                  'required': e['required'],
                                  'checked': e['checked'],
                                  'agreedAt': e['checked'] == true ? now : null,
                                })
                            .toList(),
                      };

                      // ✅ 여기! SharedPreferences에 저장
                      final prefs = await SharedPreferences.getInstance();
                      final List<Map<String, dynamic>> termsList =
                          List<Map<String, dynamic>>.from(
                              payload['terms'] as List);

                      await prefs.setBool(
                          'service_terms', termsList[0]['checked'] ?? false);
                      await prefs.setBool(
                          'information_terms', termsList[1]['checked'] ?? false);
                      await prefs.setBool(
                          'gps_terms', termsList[2]['checked'] ?? false);
                      await prefs.setBool(
                          'marketing_terms', termsList[3]['checked'] ?? false);
                      await prefs.setString('terms_agree_time', now);

                      // ✅ SNS 회원가입인지 확인
                      final bool isSnsSignup = snsUserInfo['snsType'] != null;

                      // ✅ 다음 페이지로 이동
                      if (isSnsSignup) {
                        // SNS 회원가입: account_sns_unified로 이동
                        Navigator.pushNamed(
                          context,
                          '/account_sns_unified',
                          arguments: {
                            ...snsUserInfo,
                            'termsAgreed': payload['terms'], // 약관 동의 정보 전달
                          },
                        );
                      } else if (userType == 'user') {
                        Navigator.pushNamed(
                            context, '/account_user_certification',
                            arguments: payload);
                      } else if (userType == 'corp') {
                        Navigator.pushNamed(context, '/account_corp_proof',
                            arguments: payload);
                      }
                    }
                  : null,
              child: Container(
                width: double.infinity,
                color: terms
                        .where(
                            (e) => e['required'] == true && e['checked'] != true)
                        .isEmpty
                    ? const Color.fromARGB(255, 234, 179, 73)
                    : Colors.grey.shade300,
                alignment: Alignment.center,
                child: Text(
                  terms
                          .where((e) =>
                              e['required'] == true && e['checked'] != true)
                          .isEmpty
                      ? '다음'
                      : '약관동의 필요',
                  style: TextStyle(
                    color: terms
                            .where((e) =>
                                e['required'] == true && e['checked'] != true)
                            .isEmpty
                        ? Colors.white
                        : const Color.fromARGB(255, 154, 154, 154),
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ), // SafeArea 닫기
      ),
    );
  }

  Widget buildWelcomeSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icon_img/account/paint.svg',
                      width: 300.w,
                      height: 180.h,
                      color: Colors.grey.shade300,
                    ),
                    SvgPicture.asset(
                      'assets/icon_img/account/tcu.svg',
                      width: 120.w,
                      height: 120.h,
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
                AnimatedTextLines(
                  lines: [
                    '사잇을 이용하기 위해서는',
                    '아래 이용약관에 동의해주세요!',
                  ],
                  fontSize: 22.sp,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildAgreementSection({
    required bool allChecked,
    required Function(bool?) onAllChanged,
    required List<Map<String, dynamic>> terms,
    required Function(int, bool?) onItemChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 전체 동의
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Row(
            children: [
              Checkbox(
                value: allChecked,
                onChanged: onAllChanged,
                activeColor: Colors.blueAccent,
                shape: CircleBorder(),
              ),
              SizedBox(width: 3.w),
              Text(
                '전체 동의',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  fontSize: 18.sp,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 0.5.h, color: Colors.grey),

        // 각 약관 항목
        ...terms.asMap().entries.map((entry) {
          final i = entry.key;
          final term = entry.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
                child: InkWell(
                  onTap: term['onTap'],
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        height: 24.h,
                        alignment: Alignment.center,
                        child: Transform.translate(
                          offset: Offset(0, 1.h), // ✅ 체크박스만 살짝 아래로
                          child: Checkbox(
                            value: term['checked'],
                            onChanged: (val) => onItemChanged(i, val),
                            activeColor: Colors.blueAccent,
                            shape: const CircleBorder(),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Container(
                          alignment: Alignment.centerLeft, // ✅ 텍스트 수직 정렬 보정
                          height: 24.h,
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${term['required'] ? '필수' : '선택'} ',
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.bold,
                                    color: term['required']
                                        ? Colors.blue
                                        : Colors.grey,
                                  ),
                                ),
                                WidgetSpan(
                                    child:
                                        SizedBox(width: 8.w)), // ✅ 이렇게 써야 효과 있음
                                TextSpan(
                                  text: term['title'],
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Container(
                        height: 24.h,
                        alignment: Alignment.center,
                        child: Icon(Icons.chevron_right,
                            color: Colors.grey, size: 20.sp),
                      ),
                    ],
                  ),
                ),
              ),
              if (term['description'] != null)
                Padding(
                  padding:
                      EdgeInsets.only(left: 60.w, right: 16.w, bottom: 8.0.h),
                  child: Text(
                    term['description'],
                    style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                  ),
                ),
            ],
          );
        }).toList(),
      ],
    );
  }
}
