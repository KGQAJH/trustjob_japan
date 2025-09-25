import 'package:flutter/material.dart';

class AccountForm extends StatefulWidget {
  const AccountForm({Key? key}) : super(key: key);

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  bool _allAgreed = false;
  bool _is15YearsOld = false;
  bool _termsAgreed = false;
  bool _privacyAgreed = false;

  void _updateAllCheckboxes(bool? value) {
    setState(() {
      _allAgreed = value ?? false;
      _is15YearsOld = value ?? false;
      _termsAgreed = value ?? false;
      _privacyAgreed = value ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const SizedBox(height: 20),
          GuideCheck(
            isRequired: true,
            label: "필수동의 항목, 개인정보 수집, 이용동의(선택), 광고성 정보 수신(선택)에 모두 동의합니다.",
            fontsize: 15,
            bold: true,
            onChecked: _updateAllCheckboxes,
            isChecked: _allAgreed,
          ),
          GuideCheck(
            isRequired: true,
            label: "만 15세 이상입니다",
            fontsize: 13,
            bold: false,
            guide: true,
            onChecked: (value) {
              setState(() {
                _is15YearsOld = value ?? false;
                _allAgreed = _is15YearsOld && _termsAgreed && _privacyAgreed;
              });
            },
            isChecked: _is15YearsOld,
          ),
          GuideCheck(
            isRequired: true,
            label: "이용약관 동의",
            fontsize: 13,
            bold: false,
            guide: true,
            onChecked: (value) {
              setState(() {
                _termsAgreed = value ?? false;
                _allAgreed = _is15YearsOld && _termsAgreed && _privacyAgreed;
              });
            },
            isChecked: _termsAgreed,
          ),
          GuideCheck(
            isRequired: true,
            label: "개인정보 수집 및 이용 동의",
            fontsize: 13,
            bold: false,
            guide: true,
            onChecked: (value) {
              setState(() {
                _privacyAgreed = value ?? false;
                _allAgreed = _is15YearsOld && _termsAgreed && _privacyAgreed;
              });
            },
            isChecked: _privacyAgreed,
          ),
        ],
      ),
    );
  }
}

class GuideCheck extends StatelessWidget {
  final bool isRequired;
  final String label;
  final double fontsize;
  final bool bold;
  final bool guide;
  final bool isChecked;
  final ValueChanged<bool?> onChecked;

  const GuideCheck({
    Key? key,
    required this.isRequired,
    required this.label,
    required this.fontsize,
    required this.bold,
    this.guide = false,
    required this.isChecked,
    required this.onChecked,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final TextStyle requiredStyle = TextStyle(
      color: const Color(0xFF4FCDDF),
      fontSize: fontsize,
      fontWeight: bold ? FontWeight.bold : FontWeight.w400,
      fontFamily: 'NotoSansKR',
    );

    final TextStyle labelStyle = TextStyle(
      color: const Color(0xFF9D9D9D),
      fontSize: fontsize,
      fontWeight: bold ? FontWeight.bold : FontWeight.w400,
      fontFamily: 'NotoSansKR',
    );

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFF3F3F3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: [
                      if (isRequired)
                        TextSpan(text: '[필수] ', style: requiredStyle),
                      TextSpan(text: label, style: labelStyle),
                    ],
                  ),
                ),
              ),
              
              if (guide)
                TextButton(
                  onPressed: () {
                    print('보기 버튼 클릭됨');
                  },
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text(
                    '보기 >',
                    style: TextStyle(
                      color: Color(0xFF9D9D9D),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                ),
                Checkbox(
                value: isChecked,
                onChanged: onChecked,
                activeColor: const Color(0xFF4FCDDF),
              ),
            ],
          ),
        ),
        const Divider(
          height: 0, // 간격 제거
          color: Color(0xFFF3F3F3),
          thickness: 1,
          indent: 40, // 좌측 여백
          endIndent: 40, // 우측 여백
        ),
      ],
    );
  }
}
