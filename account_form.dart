import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../account_corp_info1/account_corp_info1.dart';

class AccountForm extends StatefulWidget {
  const AccountForm({super.key});

  @override
  AccountFormState createState() => AccountFormState();
}

class AccountFormState extends State<AccountForm> {
  bool _agreeAll = false;
  bool _agreeAge = false;
  bool _termsOfService = false;
  bool _privacyPolicy = false;
  bool _optionalInfoCollection = false;
  bool _emailMarketing = false;
  bool _smsMarketing = false;

  final TextEditingController _businessNumberController =
      TextEditingController();

  @override
  void dispose() {
    _businessNumberController.dispose();
    super.dispose();
  }

  // 사업자 등록번호 체크 함수
  Future<void> _checkBusinessRegistration() async {
    final businessNumber = _businessNumberController.text.trim();

    if (businessNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('사업자 등록번호를 입력해주세요.')),
      );
      return;
    }

    const url = 'http://localhost:3000/api/check-business-number';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({'businessNumber': businessNumber}),
      );
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        print("서버 응답: ${result['message']}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      } else {
        print("서버 응답 상태 코드: ${response.statusCode}");
        throw Exception('서버 응답에 실패했습니다.');
      }
    } catch (error) {
      print('사업자 등록번호 조회 오류: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('사업자 정보를 불러오는데 실패했습니다.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
        color: const Color(0xFFF3F3F3),
        padding: const EdgeInsets.fromLTRB(30, 36, 30, 20),
        child: Form(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField('아이디', '8~16자 영문, 숫자, 특수문자'),
              _buildTextField('비밀번호', '6~16자 영문소문자, 숫자'),
              const SizedBox(height: 21),
              _buildTextField('사업자 대표', '이름'),
              _buildBusinessRegistrationField(),
              _buildTextField('이메일', '이메일@직접입력'),
              _buildPhoneField(),
              _buildAddressFields(),
              const SizedBox(height: 20),
              _buildAgreementSection(),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AccountCorpInfo1(),
                    ),
                  ); // AccountUserInfo1 페이지로 이동
                  // Handle form submission
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7851A9),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 70, vertical: 12),
                ),
                child: const Text(
                  '가입하기',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessRegistrationField() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _businessNumberController,
              decoration: const InputDecoration(
                labelText: '사업자등록번호',
                labelStyle: TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
                hintText: '- 제외하고 입력',
                hintStyle: TextStyle(color: Color(0xFFC2C2C2), fontSize: 14),
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
            ),
          ),
          TextButton(
            onPressed: _checkBusinessRegistration,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF434343),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF9E9E9E)),
            ),
            child: const Text('찾기'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, String hint) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFC2C2C2), fontSize: 14),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
      ),
    );
  }

  Widget _buildPhoneField() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: '휴대폰',
                labelStyle: TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
                hintText: '-제외하고 번호만 입력',
                hintStyle: TextStyle(color: Color(0xFFC2C2C2), fontSize: 14),
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
            ),
          ),
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF434343),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF9E9E9E)),
            ),
            child: const Text('전송'),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressFields() {
    return Column(
      children: [
        _buildTextField('주소', '클릭해서 [시·도] 찾기'),
        _buildTextField('상세주소', '나머지 주소 입력'),
      ],
    );
  }

  Widget _buildAgreementSection() {
    return Column(
      children: [
        _buildAgreementItem(
          '필수동의 항목, 개인정보 수집, 이용동의(선택), 광고성 정보 수신(선택)에 모두 동의합니다.',
          _agreeAll,
          (value) {
            setState(() {
              _agreeAll = value!;
              _agreeAge = value;
              _termsOfService = value;
              _privacyPolicy = value;
              _optionalInfoCollection = value;
              _emailMarketing = value;
              _smsMarketing = value;
            });
          },
        ),
        _buildAgreementItem('[필수] 만 15세 이상입니다', _agreeAge, (value) {
          setState(() {
            _agreeAge = value!;
            _updateAllAgreed();
          });
        }),
        _buildAgreementItem('[필수] 이용약관 동의', _termsOfService, (value) {
          setState(() {
            _termsOfService = value!;
            _updateAllAgreed();
          });
        }),
        _buildAgreementItem('[필수] 개인정보 수집 및 이용 동의', _privacyPolicy, (value) {
          setState(() {
            _privacyPolicy = value!;
            _updateAllAgreed();
          });
        }),
        _buildAgreementItem('[선택] 개인정보 수집 및 이용 동의', _optionalInfoCollection,
            (value) {
          setState(() {
            _optionalInfoCollection = value!;
            _updateAllAgreed();
          });
        }),
        _buildAgreementItem('[선택] 광고성 정보 이메일 수신 동의', _emailMarketing, (value) {
          setState(() {
            _emailMarketing = value!;
            _updateAllAgreed();
          });
        }),
        _buildAgreementItem('[선택] 광고성 정보 SMS 수신 동의', _smsMarketing, (value) {
          setState(() {
            _smsMarketing = value!;
            _updateAllAgreed();
          });
        }),
      ],
    );
  }

  Widget _buildAgreementItem(
      String text, bool value, Function(bool?) onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                text,
                style: const TextStyle(
                  color: Color(0xFF9E9E9E),
                  fontSize: 14,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ),
          Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF7851A9),
          ),
        ],
      ),
    );
  }

  void _updateAllAgreed() {
    setState(() {
      _agreeAll = _agreeAge &&
          _termsOfService &&
          _privacyPolicy &&
          _optionalInfoCollection &&
          _emailMarketing &&
          _smsMarketing;
    });
  }
}
