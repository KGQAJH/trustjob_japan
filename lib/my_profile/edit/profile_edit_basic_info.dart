import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_address.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ProfileEditBasicInfo extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const ProfileEditBasicInfo({
    Key? key,
    required this.userId,
    required this.userData,
  }) : super(key: key);

  @override
  State<ProfileEditBasicInfo> createState() => _ProfileEditBasicInfoState();
}

class _ProfileEditBasicInfoState extends State<ProfileEditBasicInfo> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final detailaddressController = TextEditingController();

  DateTime? birthDate;
  String? selectedGender;
  String? selectedNationality;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    nameController.text = widget.userData['name'] ?? '';
    phoneController.text = widget.userData['phone'] ?? '';
    addressController.text = widget.userData['address'] ?? '';
    detailaddressController.text = widget.userData['detailed_address'] ?? '';

    if (widget.userData['birthdate'] != null) {
      try {
        String birthDateStr = widget.userData['birthdate'].toString();
        if (birthDateStr.contains('T')) {
          birthDateStr = birthDateStr.split('T')[0];
        }
        birthDate = DateTime.parse(birthDateStr);
      } catch (e) {
        print('생년월일 파싱 오류: $e');
      }
    }

    selectedGender = widget.userData['gender'];
    selectedNationality = widget.userData['nationality'];
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    detailaddressController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Widget _buildToggleButton(
    String label,
    String value,
    String? selectedValue,
    ValueChanged<String> onTap,
  ) {
    final bool isSelected = selectedValue == value;

    return Container(
      width: 80,
      height: 36,
      margin: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () => onTap(value),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isSelected ? Colors.white : Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: birthDate ?? DateTime(1990),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != birthDate) {
      setState(() {
        birthDate = picked;
      });
    }
  }

  Future<void> _selectAddress() async {
    final result = await showPopupAddressSearch(context);
    if (result != null && result.isNotEmpty) {
      setState(() {
        addressController.text = result;
      });
    }
  }

  Future<void> _saveUserData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/update_user/${widget.userId}');

      final data = {
        'name': nameController.text.trim(),
        'birthdate': _formatDate(birthDate),
        'phone': phoneController.text.trim(),
        'address': addressController.text.trim(),
        'detailed_address': detailaddressController.text.trim(),
        'gender': selectedGender,
        'nationality': selectedNationality,
      };

      print('💾 [기본정보] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('기본 정보가 성공적으로 수정되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // 수정 성공을 알리며 profile_user.dart로 돌아가기
        } else {
          throw Exception(responseData['message'] ?? '저장 실패');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('❌ 저장 실패: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const SizedBox(height: 30),
          const TopNavigationBarNomalForm(title: "기본 정보 수정"),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // 아이디 (읽기전용)
                    TextFormField(
                      initialValue: widget.userData['username'] ?? '',
                      readOnly: true,
                      style: const TextStyle(color: Colors.grey),
                      decoration: const InputDecoration(
                        labelText: '아이디 (변경불가)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 이름
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: '이름',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 생년월일
                    TextFormField(
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: '생년월일',
                        hintText: _formatDate(birthDate).isEmpty
                            ? '생년월일을 선택하세요'
                            : _formatDate(birthDate),
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                      onTap: _selectDate,
                    ),
                    const SizedBox(height: 20),

                    // 성별
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('성별',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _buildToggleButton('남자', 'male', selectedGender,
                                (val) {
                              setState(() => selectedGender = val);
                            }),
                            _buildToggleButton('여자', 'female', selectedGender,
                                (val) {
                              setState(() => selectedGender = val);
                            }),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 국적
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('국적',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _buildToggleButton(
                                '국내', 'domestic', selectedNationality, (val) {
                              setState(() => selectedNationality = val);
                            }),
                            _buildToggleButton(
                                '외국인', 'foreigner', selectedNationality, (val) {
                              setState(() => selectedNationality = val);
                            }),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 전화번호
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      decoration: const InputDecoration(
                        labelText: '전화번호',
                        hintText: '01012345678',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 주소
                    TextFormField(
                      controller: addressController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: '주소',
                        hintText: '클릭해서 주소 찾기',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.search),
                      ),
                      onTap: _selectAddress,
                    ),
                    const SizedBox(height: 20),

                    // 상세주소
                    TextFormField(
                      controller: detailaddressController,
                      decoration: const InputDecoration(
                        labelText: '상세주소',
                        hintText: '아파트/빌라 동, 호까지 입력',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // 저장 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveUserData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                        ),
                        child: _isSaving
                            ? SizedBox(
                                width: 40,
                                height: 40,
                                child: Lottie.asset(
                                  'assets/lottie/loading_ui.json',
                                  fit: BoxFit.contain,
                                ),
                              )
                            : const Text(
                                '저장하기',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
