import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../popup/popup_tcu.dart';
import '../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가 필요
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert'; // JSON encode 필요

class AccountTcu extends StatefulWidget {
  const AccountTcu({super.key});

  @override
  State<AccountTcu> createState() => _AccountTcuState();
}

class _AccountTcuState extends State<AccountTcu> {
  late List<Map<String, dynamic>> terms;
  String userType = 'user'; // ✅ 기본값으로 초기화
  bool allChecked = false;

  @override
  void initState() {
    super.initState();

    terms = []; // 초기화만 먼저 해두고...

    // context 접근은 frame 이후 안전하게
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final parsedArgs = args is Map<String, dynamic> ? args : {};
      userType = parsedArgs['type'] ?? 'user';

      final raw = <Map<String, dynamic>>[
        {
          'title': userType == 'user' ? '서비스 이용약관' : '기업 회원 서비스 이용약관',
          'required': true,
          'content': userType == 'user'
              ? '''
제1조 (목적)  
본 약관은 사잇(이하 "잇랩")이 제공하는 모바일 채용 매칭 플랫폼 서비스(이하 "서비스")의 이용 조건 및 절차, 이용자와 회사의 권리·의무 및 책임사항 등을 규정함을 목적으로 합니다.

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
회사와 이용자 간 분쟁이 발생할 경우 관련 법령에 따른 절차를 따르며, 관할법원은 회사의 본사 소재지를 기준으로 합니다.'''
              : '''
제1조 (목적)  
본 약관은 잡팅(이하 "회사")이 제공하는 채용 및 인재 매칭 서비스(소개팅 요소 포함, 이하 "서비스")를 기업회원이 이용함에 있어 회사와 기업회원 간의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

제2조 (정의)  
① "서비스"란 사용자의 이력, 위치, 관심정보 등을 기반으로 개인과 기업 간 채용 또는 매칭을 지원하는 모바일 플랫폼을 말합니다.  
② "기업회원"이란 본 약관에 동의하고 회사가 제공하는 서비스를 이용하는 법인 또는 사업자를 말합니다.  
③ "개인회원"이란 구직을 목적으로 서비스에 가입한 일반 사용자를 의미합니다.  
④ "매칭"이란 채용 목적의 연결 외에도 상호 관심 표현 및 소개팅 형식의 인터페이스를 포함한 상호 연결 행위를 말합니다.

제3조 (약관의 효력 및 변경)  
① 본 약관은 기업회원이 서비스 가입 시 동의함으로써 효력을 발생합니다.  
② 회사는 관련 법령을 위반하지 않는 범위 내에서 약관을 개정할 수 있으며, 변경된 약관은 서비스 내 공지함으로써 효력을 가집니다.

제4조 (서비스 제공)  
① 회사는 기업회원에게 채용공고 등록, 인재 검색, 채팅, 매칭카드 등 다양한 기능을 제공합니다.  
② 일부 기능은 소개팅 스타일의 사용자 경험을 포함하며, 기업회원은 해당 방식에 동의한 것으로 간주됩니다.  
③ 회사는 서비스의 질 향상을 위해 이용자의 공개 정보를 분석하거나 추천 시스템에 활용할 수 있습니다.

제5조 (기업회원의 의무)  
① 기업회원은 정확한 채용 정보만을 등록하여야 하며, 허위·과장 광고 등록 시 서비스 이용이 제한될 수 있습니다.  
② 기업회원은 개인회원에게 불쾌감을 줄 수 있는 메시지나 행위를 해서는 안 됩니다.  
③ 기업회원은 관련 법령 및 본 약관을 성실히 준수해야 하며, 타인의 정보를 도용해서는 안 됩니다.

제6조 (회사의 의무)  
① 회사는 서비스 제공을 위한 기술적 조치를 성실히 이행하며, 기업회원의 정보를 안전하게 보호합니다.  
② 회사는 기업회원의 사전 동의 없이 광고나 마케팅 등의 목적으로 연락하지 않습니다.

제7조 (서비스 이용 제한)  
① 기업회원이 본 약관을 위반하거나 부적절한 활동을 하는 경우, 회사는 사전 통보 없이 서비스 이용을 제한하거나 계약을 해지할 수 있습니다.  
② 반복적 허위 채용공고 또는 악용 사례가 발생할 경우, 영구 정지 조치를 취할 수 있습니다.

제8조 (면책 조항)  
① 회사는 기업회원이 게시한 채용 정보나 메시지에 대해 법적 책임을 지지 않으며, 해당 정보는 작성자의 책임 하에 관리됩니다.  
② 불가항력 또는 시스템 장애로 인해 발생한 손해에 대해서는 회사가 책임지지 않습니다.

제9조 (분쟁 해결)  
서비스와 관련하여 회사와 기업회원 간에 분쟁이 발생한 경우, 상호 협의하되, 협의가 어려운 경우 회사 본사 소재지를 관할하는 법원을 제1심 관할법원으로 합니다.''',
        },
        {
          'title': '개인정보 수집 및 처리 방침',
          'required': true,
          'content': '''
잡팅은 개인정보 보호를 최우선으로 생각하며, 다음과 같은 정책에 따라 이용자의 개인정보를 처리합니다.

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
- 이름: [담당자 이름]  
- 이메일: [담당 이메일]  
- 전화: [연락처]''',
        },
        {
          'title': '위치정보서비스 이용약관',
          'required': false,
          'content': '''
제1조 (목적)  
이 약관은 잡팅(이하 "회사")이 제공하는 위치기반서비스의 이용과 관련하여 회사와 이용자 간의 권리·의무 및 책임사항을 규정함을 목적으로 합니다.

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
        },
        {
          'title': '마케팅 활용/광고성 정보 수신동의',
          'required': false,
          'content': '''
제1조 (목적)  
본 약관은 잡팅(이하 "회사")이 기업회원 및 개인회원(이하 "이용자")에게 마케팅 정보 및 광고성 정보를 제공함에 있어 관련 사항을 명확히 안내하고, 수신에 대한 이용자의 동의를 얻기 위한 것입니다.

제2조 (수집 및 이용 항목)  
회사는 다음과 같은 정보를 마케팅 활용 목적으로 수집·이용할 수 있습니다.  
① 기본 정보: 이름, 연락처(휴대전화번호/이메일), 성별, 연령대  
② 이용 정보: 관심 직무, 활동 이력, 매칭 내역, 열람한 공고 또는 프로필 정보

제3조 (활용 목적)  
회사는 수집된 정보를 바탕으로 아래와 같은 목적에 한해 정보를 활용합니다.  
① 맞춤형 채용/인재 추천 서비스 제공  
② 잡팅 앱 내 새로운 기능, 이벤트, 프로모션 안내  
③ 제휴사의 혜택 및 맞춤형 제안(선택적 제공)

제4조 (광고성 정보 수신 동의)  
① 회사는 이용자의 사전 동의를 받은 경우에 한해 이메일, 문자메시지(SMS/MMS), 카카오톡, 앱 푸시(Push) 등의 수단을 통해 광고성 정보를 발송할 수 있습니다.  
② 광고성 정보에는 채용 정보 외에도 이벤트, 할인 혜택, 신규 기능 안내 등이 포함될 수 있습니다.

제5조 (동의 철회 및 거부 방법)  
① 이용자는 언제든지 마케팅 정보 수신 동의를 철회할 수 있습니다.  
② 철회 방법은 앱 설정 > 알림/수신 동의 메뉴 또는 고객센터를 통해 가능합니다.  
③ 철회 후에도 필수 운영성 알림(계정 보안, 이용약관 변경 등)은 발송될 수 있습니다.

제6조 (보관 및 이용 기간)  
동의일로부터 서비스 탈퇴 또는 동의 철회 시까지 보관되며, 철회 요청 시 즉시 관련 정보 활용이 중지됩니다.

제7조 (기타)  
이 약관은 개인정보 수집 및 이용 동의와 별도로 작성되며, 거부하더라도 기본 서비스 이용에는 제한이 없습니다.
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
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 9)).toIso8601String();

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

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationAccount(
            title: '이용약관',
            highlightedStep: currentStep,
            totalSteps: totalSteps, // ✅ 회원 타입별 총 단계 다르게
            onBack: () => Navigator.pop(context),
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
      bottomNavigationBar: SizedBox(
        height: 50.h,
        child: InkWell(
          onTap: terms
                  .where((e) => e['required'] == true && e['checked'] != true)
                  .isEmpty
              ? () async {
                  final now = DateTime.now()
                      .toUtc()
                      .add(const Duration(hours: 9))
                      .toIso8601String();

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
                      List<Map<String, dynamic>>.from(payload['terms'] as List);

                  await prefs.setBool(
                      'service_terms', termsList[0]['checked'] ?? false);
                  await prefs.setBool(
                      'information_terms', termsList[1]['checked'] ?? false);
                  await prefs.setBool(
                      'gps_terms', termsList[2]['checked'] ?? false);
                  await prefs.setBool(
                      'marketing_terms', termsList[3]['checked'] ?? false);
                  await prefs.setString('terms_agree_time', now);

                  // ✅ 다음 페이지로 이동
                  if (userType == 'user') {
                    Navigator.pushNamed(context, '/account_user_certification',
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
                    .where((e) => e['required'] == true && e['checked'] != true)
                    .isEmpty
                ? Colors.black
                : Colors.grey.shade300,
            alignment: Alignment.center,
            child: Text(
              terms
                      .where(
                          (e) => e['required'] == true && e['checked'] != true)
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
                    '잡팅을 이용하기 위해서는',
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
