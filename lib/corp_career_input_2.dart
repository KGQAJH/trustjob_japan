import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/input_bottom_navigation.dart';
import 'corp_career_input_1.dart'; //회사 1페이지 (업체 정보)
import 'corp_career_input_3.dart'; //회사 3페이지 (지원자 타겟)

class CorpCareerInputData extends StatefulWidget {
  const CorpCareerInputData({Key? key}) : super(key: key);

  @override
  _CorpCareerInputDataState createState() => _CorpCareerInputDataState();
}

class _CorpCareerInputDataState extends State<CorpCareerInputData> {
  // 첫 번째 텍스트필드 용
  final TextEditingController _firstTextController = TextEditingController();
  final FocusNode _firstFocusNode = FocusNode();

  // 두 번째 텍스트필드 용
  final TextEditingController _secondTextController = TextEditingController();
  final FocusNode _secondFocusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "정보 입력!"),
          const Progress(
            maintext: "우리 업체의 특징",
            subtext: "을 입력해주세요.",
            total: 4,
            current: 2,
            color: Color(0xFF7851A9),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _firstTextController,
                        focusNode: _firstFocusNode,
                        maxLength: 100,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                        maxLines: 5,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 10,
                          ),
                          labelText: '우리 업체는!',
                          labelStyle: const TextStyle(
                            fontSize: 15,
                            color: Colors.grey,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 50),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _secondTextController,
                        focusNode: _secondFocusNode,
                        maxLength: 100,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                        maxLines: 5,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 10,
                          ),
                          labelText: '우리 업체의 차별점!',
                          labelStyle: const TextStyle(
                            fontSize: 15,
                            color: Colors.grey,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(
            previous: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const CorpCareerInput(),
                ),
              );
            },
            next: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const CorpCareerInputTarget(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
