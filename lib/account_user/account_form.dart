import 'package:flutter/material.dart';
import '../account_user_info1/account_user_info1.dart';
import 'package:daum_postcode_view/daum_postcode_view.dart';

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

  String selectedGender = '남';
  String selectedForeignerStatus = '국내';

  // 추가된 필드 변수
  final String _address = ''; // 주소 정보를 저장할 변수
  String _detailedAddress = ''; // 상세 주소 정보를 저장할 변수
  final TextEditingController _addressController = TextEditingController();

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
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
              _buildTextField('이름', '이름'),
              _buildTextField('생년월일', 'YYYYMMDD'),
              _buildGenderSelector(),
              _buildForeignerSelector(),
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
                      builder: (context) => const AccountUserInfo1(),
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

  Widget _buildTextField(String label, String hint,
      [String initialValue = '', Function(String)? onChanged]) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: TextFormField(
        initialValue: initialValue,
        onChanged: onChanged,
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

  Widget _buildGenderSelector() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '성별',
              style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
            ),
          ),
          const Spacer(),
          _buildSelectorButton('남', selectedGender, (value) {
            setState(() {
              selectedGender = value;
            });
          }),
          _buildSelectorButton('여', selectedGender, (value) {
            setState(() {
              selectedGender = value;
            });
          }),
          const SizedBox(width: 60),
        ],
      ),
    );
  }

  Widget _buildForeignerSelector() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '외국인',
              style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
            ),
          ),
          const Spacer(),
          _buildSelectorButton('국내', selectedForeignerStatus, (value) {
            setState(() {
              selectedForeignerStatus = value;
            });
          }),
          _buildSelectorButton('국외', selectedForeignerStatus, (value) {
            setState(() {
              selectedForeignerStatus = value;
            });
          }),
          const SizedBox(width: 60),
        ],
      ),
    );
  }

  Widget _buildSelectorButton(
      String text, String selectedValue, Function(String) onTap) {
    return GestureDetector(
      onTap: () => onTap(text),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: selectedValue == text ? const Color(0xFF7851A9) : Colors.white,
          border: Border.all(
            color: selectedValue == text
                ? const Color(0xFF7851A9)
                : const Color(0xFFC2C2C2),
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          style: TextStyle(
            color:
                selectedValue == text ? Colors.white : const Color(0xFF9E9E9E),
            fontSize: 15,
          ),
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
        GestureDetector(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('주소 검색')),
                  body: DaumPostcodeView(
                    onComplete: (data) {
                      Navigator.pop(context, data.address);
                    },
                    options: const DaumPostcodeOptions(
                      animation: true,
                      hideEngBtn: true,
                      themeType: DaumPostcodeThemeType.darknessTheme,
                    ),
                  ),
                ),
              ),
            );

            if (result != null) {
              setState(() {
                _addressController.text = result; // 주소 입력란에 직접 설정
              });
            }
          },
          child: AbsorbPointer(
            child: TextFormField(
              controller: _addressController, // controller로 주소를 반영
              decoration: const InputDecoration(
                labelText: '주소',
                labelStyle: TextStyle(color: Colors.black), // 검정색으로 설정
                hintText: '클릭해서 [시·도] 찾기',
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ),
        _buildTextField('상세주소', '나머지 주소 입력', _detailedAddress, (value) {
          setState(() {
            _detailedAddress = value;
          });
        }),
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
