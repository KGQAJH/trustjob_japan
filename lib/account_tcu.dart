import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_nv_account.dart';

class AccountUserNew extends StatefulWidget {
  const AccountUserNew({super.key});

  @override
  State<AccountUserNew> createState() => _AccountUserNewState();
}

class _AccountUserNewState extends State<AccountUserNew> {
  bool allChecked = false;

  List<Map<String, dynamic>> terms = [
    {
      'title': '서비스 이용약관',
      'required': true,
      'checked': false,
      'onTap': () {
        print('서비스 이용약관 보기');
      },
    },
    {
      'title': '멤버스카드 이용약관',
      'required': true,
      'checked': false,
      'onTap': () {},
    },
    {
      'title': '개인정보 수집 및 이용동의',
      'required': true,
      'checked': false,
      'onTap': () {},
    },
    {
      'title': '위치정보서비스 이용약관',
      'required': false,
      'checked': false,
      'description': '퍼플오더를 사용하기 위해 필요한 약관입니다.',
      'onTap': () {},
    },
    {
      'title': '마케팅 활용/광고성 정보 수신동의',
      'required': false,
      'checked': false,
      'onTap': () {},
    },
  ];

  void onAllChanged(bool? val) {
    setState(() {
      allChecked = val ?? false;
      for (var term in terms) {
        term['checked'] = allChecked;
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationAccount(
            title: '이용약관',
            highlightedStep: 2,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  buildWelcomeSection(), // ✅ 스크롤 가능 영역 안으로 이동
                  const SizedBox(height: 24),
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
    );
  }


Widget buildWelcomeSection() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 이미지
        SvgPicture.asset(
          'assets/icon_img/account/tcu.svg',
          width: 120,
          height: 120,
        ),
        const SizedBox(height: 8), // ✅ 체크박스와 높이 비슷하게 조정
        const Text(
          '잡팅을 이용하기 위해서는\n아래 이용약관에 동의가 필요합니다!',
          style: TextStyle(
            fontSize: 16,
            color: Color(0xFF7851A9),
            fontWeight: FontWeight.w700,
            height: 1.5,
          ),
        ),
      ],
    ),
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
          color: const Color(0xFFF9F0F2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Checkbox(
                value: allChecked,
                onChanged: onAllChanged,
                activeColor: Colors.deepPurple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '전체동의',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // 각 약관 항목
        ...terms.asMap().entries.map((entry) {
          final i = entry.key;
          final term = entry.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: Checkbox(
                  value: term['checked'],
                  onChanged: (val) => onItemChanged(i, val),
                  activeColor: Colors.deepPurple,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                title: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '${term['required'] ? '필수' : '선택'} ',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: term['required'] ? Colors.deepPurple : Colors.grey,
                        ),
                      ),
                      TextSpan(
                        text: term['title'],
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: term['onTap'], // 약관 상세 보기
              ),
              if (term['description'] != null)
                Padding(
                  padding: const EdgeInsets.only(left: 60.0, right: 16.0, bottom: 8.0),
                  child: Text(
                    term['description'],
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
            ],
          );
        }).toList(),
      ],
    );
  }
}


class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
