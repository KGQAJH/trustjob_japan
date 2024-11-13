import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart'; // kIsWeb을 사용하기 위해 추가

class InputSection extends StatefulWidget {
  const InputSection({Key? key}) : super(key: key);

  @override
  InputSectionState createState() => InputSectionState();
}

class InputSectionState extends State<InputSection> {
  String? selectedEducation;
  String? selectedStatus;
  File? _selectedImage;
  DateTime? startDate;
  DateTime? endDate;

  final List<String> educationOptions = ['고등학교', '대학교', '대학원'];
  final List<String> statusOptions = ['재학중', '졸업', '휴학중'];
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          startDate = picked;
        } else {
          endDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      padding: const EdgeInsets.only(top: 24),
      child: Form(
        child: Column(
          children: [
            _buildDropdownField('최종학력', educationOptions, (value) {
              setState(() {
                selectedEducation = value;
              });
            }),
            _buildDropdownField('상태', statusOptions, (value) {
              setState(() {
                selectedStatus = value;
              });
            }),
            _buildInputField('학교명'),
            _buildPeriodField(),
            const SizedBox(height: 51),
            _buildProfileImageUpload(),
            _buildImagePreview(),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField(
      String label, List<String> items, Function(String?) onChanged) {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          hint: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF9E9E9E),
              fontSize: 15,
            ),
          ),
          value: label == '최종학력' ? selectedEducation : selectedStatus,
          icon: Image.asset(
            'images/drop.png',
            width: 11,
            height: 6,
            fit: BoxFit.contain,
          ),
          onChanged: onChanged,
          items: items.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildInputField(String label) {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: Color(0xFF9E9E9E),
            fontSize: 15,
            fontWeight: FontWeight.normal,
          ),
          border: const OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildPeriodField() {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '기간',
            style: TextStyle(
              color: Color(0xFF9E9E9E),
              fontSize: 15,
              fontWeight: FontWeight.normal,
            ),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () => _selectDate(context, true),
                child: Row(
                  children: [
                    Text(
                      startDate != null
                          ? '${startDate!.year}-${startDate!.month}-${startDate!.day}'
                          : '시작일',
                      style: const TextStyle(
                        color: Color(0xFF9E9E9E),
                        fontSize: 15,
                      ),
                    ),
                    Image.asset(
                      'images/datedrop.png',
                      width: 20,
                      height: 20,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Text('~'),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: () => _selectDate(context, false),
                child: Row(
                  children: [
                    Text(
                      endDate != null
                          ? '${endDate!.year}-${endDate!.month}-${endDate!.day}'
                          : '종료일',
                      style: const TextStyle(
                        color: Color(0xFF9E9E9E),
                        fontSize: 15,
                      ),
                    ),
                    Image.asset(
                      'images/datedrop.png',
                      width: 20,
                      height: 20,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileImageUpload() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: 300,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFC2C2C2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text(
                '프로필 이미지 등록',
                style: TextStyle(
                  color: Color(0xFF9E9E9E),
                  fontSize: 15,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ),
            GestureDetector(
              onTap: _pickImage, // '추가' 버튼을 클릭하면 이미지를 선택하도록 설정
              child: Container(
                color: const Color(0xFF7851A9),
                padding:
                    const EdgeInsets.symmetric(vertical: 9, horizontal: 27),
                child: const Text(
                  '추가',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return Container(
      width: 300,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 60),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: _selectedImage != null
          ? (kIsWeb
              ? Image.network(
                  _selectedImage!.path,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                )
              : Image.file(
                  _selectedImage!,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                ))
          : Container(
              width: 100,
              height: 100,
              color: const Color(0xFFF5F5F5),
              alignment: Alignment.center,
              child: const Text(
                '이미지',
                style: TextStyle(
                  color: Color(0xFF9E9E9E),
                  fontSize: 15,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ),
    );
  }
}
