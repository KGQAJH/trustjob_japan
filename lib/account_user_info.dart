import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_nv_account.dart';
import 'popup/popup_combo_box.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart'; // ✅ 올바른 패키지
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'popup/popup_birthday.dart';
import 'dart:async';






class AccountUserNew extends StatefulWidget {
  const AccountUserNew({super.key});

  @override
  State<AccountUserNew> createState() => _AccountUserNewState();
}

class _AccountUserNewState extends State<AccountUserNew> {
  String? selectedGender;
  String? selectedNationality;
  String? selectedCarrier;
  DateTime? birthDate;
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<String> focusLabel = ValueNotifier('이름을 알려주세요.');
  final FocusNode nameFocusNode = FocusNode();
  final FocusNode phoneFocusNode = FocusNode();
  final FocusNode genderFocusNode = FocusNode();
  final FocusNode nationalityFocusNode = FocusNode();
  final FocusNode carrierFocusNode = FocusNode();
  final authCodeController = TextEditingController();
  final FocusNode authCodeFocusNode = FocusNode();
  bool showAuthField = false;
  bool isAuthCompleted = false;
  bool showError = false;              // 인증 실패 에러 메시지
  bool isTimerRunning = false;        // 타이머 실행 여부
  int timerSeconds = 180;             // 타이머 초기값 (3분)
  Timer? _timer;                      // 타이머 객체



  void _scrollToFocus(FocusNode node) {
    Future.delayed(const Duration(milliseconds: 100), () {
      final context = node.context;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    nameFocusNode.addListener(() => setState(() {}));
    phoneFocusNode.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    nameFocusNode.dispose();
    phoneFocusNode.dispose();
    genderFocusNode.dispose();
    nationalityFocusNode.dispose();
    carrierFocusNode.dispose();
    authCodeController.dispose();
    authCodeFocusNode.dispose();
    super.dispose();
  }

  bool hasAutoRun = false;

  bool get isAllValid =>
      nameController.text.isNotEmpty &&
      birthDate != null &&
      selectedGender != null &&
      selectedNationality != null &&
      selectedCarrier != null &&
      phoneController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Column(
            children: [
              const FixedBar(),
              TopNavigationAccount(
                title: '본인 인증',
                highlightedStep: 3,
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: ValueListenableBuilder(
                          valueListenable: focusLabel,
                          builder: (context, value, _) => Text(
                            value,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      _buildTextField(
                        controller: nameController,
                        label: '아이디',
                        focusNode: nameFocusNode,
                        onFocus: () => focusLabel.value = '잡팅에서 사용하실 아이디는 무엇인가요?',
                        onNext: () async {
                          if (hasAutoRun) return;
                          hasAutoRun = true;

                          final picked = await showKoreanDatePicker(
                            context,
                            initialDate: DateTime(2000),
                          );
                          if (picked == null) return;
                          setState(() => birthDate = picked);

                          setState(() {}); // 생년월일 이후 바로 UI 갱신

                          focusLabel.value = '성별을 알려주세요.';
                          final genderResult = await showPopupComboBox(
                            context: context,
                            title: '성별을 선택해주세요.',
                            items: ['남성', '여성'],
                          );
                          if (genderResult == null) return;
                          setState(() => selectedGender = genderResult);

                          focusLabel.value = '국적을 선택해주세요.';
                          final nationalityResult = await showPopupComboBox(
                            context: context,
                            title: '국적을 선택해주세요.',
                            items: ['대한민국', '아니오'],
                          );
                          if (nationalityResult == null) return;
                          setState(() => selectedNationality = nationalityResult);

                          focusLabel.value = '통신사를 선택해주세요.';
                          final carrierResult = await showPopupComboBox(
                            context: context,
                            title: '통신사를 선택해주세요.',
                            items: ['SKT', 'KT', 'LGU+', 'SKT 알뜰폰', 'KT 알뜰폰', 'LGU+ 알뜰폰'],
                          );
                          if (carrierResult == null) return;
                          setState(() => selectedCarrier = carrierResult);

                          await Future.delayed(const Duration(milliseconds: 100));
                          _scrollToFocus(phoneFocusNode);
                          phoneFocusNode.requestFocus();
                        },
                      ),
                      if (nameController.text.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildDatePicker(),
                      ],
                      if (birthDate != null) ...[
                        const SizedBox(height: 24),
                        _buildPopupDropdown(
                          context: context,
                          label: '성별',
                          value: selectedGender,
                          items: ['남성', '여성'],
                          onFocus: () => focusLabel.value = '성별을 알려주세요.',
                          onSelected: (val) async {
                            setState(() => selectedGender = val);
                            await Future.delayed(const Duration(milliseconds: 100));
                            _scrollToFocus(nationalityFocusNode);
                            nationalityFocusNode.requestFocus();
                          },
                          focusNode: genderFocusNode,
                        ),
                      ],
                      if (selectedGender != null) ...[
                        const SizedBox(height: 24),
                        _buildPopupDropdown(
                          context: context,
                          label: '국적',
                          value: selectedNationality,
                          items: ['대한민국', '아니오'],
                          onFocus: () => focusLabel.value = '국적을 선택해주세요.',
                          onSelected: (val) async {
                            setState(() => selectedNationality = val);
                            await Future.delayed(const Duration(milliseconds: 100));
                            _scrollToFocus(carrierFocusNode);
                            carrierFocusNode.requestFocus();
                          },
                          focusNode: nationalityFocusNode,
                        ),
                      ],
                      if (selectedNationality != null) ...[
                        const SizedBox(height: 24),
                        _buildPopupDropdown(
                          context: context,
                          label: '통신사',
                          value: selectedCarrier,
                          items: ['SKT', 'KT', 'LGU+', 'SKT 알뜰폰', 'KT 알뜰폰', 'LGU+ 알뜰폰'],
                          onFocus: () => focusLabel.value = '통신사를 선택해주세요.',
                          onSelected: (val) async {
                            setState(() => selectedCarrier = val);
                            await Future.delayed(const Duration(milliseconds: 100));
                            _scrollToFocus(phoneFocusNode);
                            phoneFocusNode.requestFocus();
                          },
                          focusNode: carrierFocusNode,
                        ),
                      ],
                      if (selectedCarrier != null) ...[
                        const SizedBox(height: 24),
                        _buildTextField(
                          controller: phoneController,
                          label: '휴대폰 번호',
                          focusNode: phoneFocusNode,
                          keyboardType: TextInputType.phone,
                          onFocus: () => focusLabel.value = '휴대폰 번호를 입력해주세요.',
                        ),
                      ],
                      if (showAuthField) ...[
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center, // ✅ 세로 중앙 정렬
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildTextField(
                                    controller: authCodeController,
                                    label: '인증 번호',
                                    focusNode: authCodeFocusNode,
                                    keyboardType: TextInputType.number,
                                    onFocus: () => focusLabel.value = '인증번호를 입력해주세요.',
                                    onNext: () {
                                      setState(() => isAuthCompleted = true);
                                    },
                                  ),
                                  if (showError)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6, left: 0),
                                      child: Text(
                                        '⚠️ 전달드린 인증번호가 아니에요!',
                                        style: TextStyle(color: Colors.red, fontSize: 14),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (showError)
                              Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Color(0xFF7851A9), // ✅ 보라색 배경
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(0), // ✅ 라운드
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      authCodeController.clear();
                                      showError = false;
                                      timerSeconds = 180;
                                      isTimerRunning = true;
                                    });

                                    _timer?.cancel();
                                    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
                                      if (timerSeconds <= 0) {
                                        timer.cancel();
                                        setState(() => isTimerRunning = false);
                                      } else {
                                        setState(() => timerSeconds--);
                                      }
                                    });
                                  },
                                  child: const Text(
                                    '재전송',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(height: 120),
                      ],
                    ]
                  ),
                ),
              ),
            ],
          ),

          KeyboardVisibilityBuilder(
            builder: (context, isKeyboardVisible) {
              return Positioned(
                left: 0,
                right: 0,
                bottom: isKeyboardVisible ? MediaQuery.of(context).viewInsets.bottom : 0,
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    height: 50,
                    width: double.infinity,
                    child: InkWell(
                      onTap: isAllValid
                          ? () async {
                              if (!showAuthField) {
                                setState(() {
                                  showAuthField = true;
                                  showError = false;
                                  timerSeconds = 180;
                                  isTimerRunning = true;
                                });

                                _timer?.cancel();
                                _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
                                  if (timerSeconds <= 0) {
                                    timer.cancel();
                                    setState(() => isTimerRunning = false);
                                  } else {
                                    setState(() => timerSeconds--);
                                  }
                                });

                                await Future.delayed(const Duration(milliseconds: 100));
                                authCodeFocusNode.requestFocus();
                              } else if (authCodeController.text != '000000') {
                                setState(() => showError = true);
                              } else {
                                Navigator.pushNamed(context, '/next_page');
                              }
                            }
                          : null,
                          child: Container(
                            color: isAllValid ? const Color(0xFF7851A9) : const Color.fromARGB(255, 208, 208, 208),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  showAuthField ? '인증하기' : '본인 인증하기',
                                  style: TextStyle(
                                    color: isAllValid ? Colors.white : const Color.fromARGB(255, 152, 152, 152),
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (showAuthField && isTimerRunning) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${(timerSeconds ~/ 60).toString().padLeft(1, '0')}:${(timerSeconds % 60).toString().padLeft(2, '0')})',
                                    style: TextStyle(
                                      color: isAllValid ? Colors.white : const Color.fromARGB(255, 152, 152, 152),
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                    ),
                  ),
                );
              }
            )
          ]
        )
      );
    }




  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: () async {
        focusLabel.value = '생년월일을 알려주세요';
          final picked = await showKoreanDatePicker(
            context,
            initialDate: DateTime(2000),
          );
        if (picked != null) {
          setState(() {
            birthDate = picked;
          });

          // ✅ 성별 팝업 직접 호출
          focusLabel.value = '성별을 알려주세요.';
          final result = await showPopupComboBox(
            context: context,
            title: '성별을 선택해주세요.',
            items: ['남성', '여성'],
          );
          if (result != null) {
            setState(() => selectedGender = result);
              _scrollToFocus(nationalityFocusNode);
            }
          }
        },
      child: InputDecorator(
        isFocused: false,
        isEmpty: birthDate == null,
        decoration: const InputDecoration(
          labelText: '생년월일',
          labelStyle: TextStyle(
            fontSize: 16,
            color: Color.fromARGB(255, 154, 154, 154),
          ),
          border: UnderlineInputBorder(),
        ),
        child: Text(
          birthDate != null
              ? '${birthDate!.year}년 ${birthDate!.month}월 ${birthDate!.day}일'
              : '',
          style: TextStyle(
            fontSize: 18,
            color: birthDate != null ? Colors.black : Color.fromARGB(255, 154, 154, 154),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }


  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required FocusNode focusNode,
    TextInputType keyboardType = TextInputType.text,
    required VoidCallback onFocus,
    VoidCallback? onNext,
  }) {
    final hasValue = controller.text.isNotEmpty;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) {
        if (hasValue && onNext != null) onNext();
      },
      style: TextStyle(
        fontSize: 18,
        color: hasValue ? Colors.black : Color.fromARGB(255, 154, 154, 154),
        fontWeight: FontWeight.bold
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          fontSize: 16,
          color: focusNode.hasFocus ? Color(0xFF7851A9) : Color.fromARGB(255, 154, 154, 154),
        ),
        border: const UnderlineInputBorder(),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF7851A9)),
        ),
      ),
      onTap: onFocus,
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildPopupDropdown({
    required BuildContext context,
    required String label,
    required String? value,
    required List<String> items,
    required VoidCallback onFocus,
    required ValueChanged<String?> onSelected,
    required FocusNode focusNode,
  }) {
    final hasValue = value != null && value.isNotEmpty;
    final isFocused = focusNode.hasFocus;

    return GestureDetector(
      onTap: () async {
        if (hasAutoRun) return;
        focusNode.requestFocus();
        onFocus();

        final result = await showPopupComboBox(
          context: context,
          title: '${addPostPosition(label)} 선택해주세요.',
          items: items,
        );
        if (result != null) {
          onSelected(result);
        }
      },
      child: InputDecorator(
        isFocused: isFocused,
        isEmpty: !hasValue,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            fontSize: 16,
            color: isFocused ? const Color(0xFF7851A9) : const Color.fromARGB(255, 154, 154, 154),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF7851A9)),
          ),
          border: const UnderlineInputBorder(),
        ),
        child: Text(
          value ?? '',
          style: const TextStyle(fontSize: 18, color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String addPostPosition(String word, {String subject = '을', String object = '를'}) {
    final lastChar = word.characters.last;
    final hasFinal = lastChar.runes.first >= 0xAC00 &&
        (lastChar.runes.first - 0xAC00) % 28 != 0;

    return '$word${hasFinal ? subject : object}';
  }




  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      final terms = args['terms'] as List<dynamic>? ?? [];
      for (final term in terms) {
        print('동의 항목: ${term['title']}');
        print('필수 여부: ${term['required']}');
        print('동의 여부: ${term['checked']}');
        print('동의 시각: ${term['agreedAt']}');
        print('---');
      }
    }
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}