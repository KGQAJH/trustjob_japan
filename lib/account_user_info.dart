import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'components/top_nv_account.dart';
import 'components/animated_text_lines.dart';
import 'popup/popup_address.dart';

class AccountUserInfo extends StatefulWidget {
  const AccountUserInfo({super.key});

  @override
  State<AccountUserInfo> createState() => _AccountUserInfoState();
}

class _AccountUserInfoState extends State<AccountUserInfo> {
  int stepIndex = 0;

  final idController = TextEditingController();
  final FocusNode idFocusNode = FocusNode();
  final pwController = TextEditingController();
  final FocusNode pwFocusNode = FocusNode();
  final repwController = TextEditingController();
  final FocusNode repwFocusNode = FocusNode();
  final addressController = TextEditingController();
  final FocusNode addressFocusNode = FocusNode();
  final detailaddressController = TextEditingController();
  final FocusNode detailaddressFocusNode = FocusNode();

  bool showError = false;
  bool isAuthCompleted = false;
  bool _showPassword = false;

  final ValueNotifier<String> focusLabel = ValueNotifier('아이디를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    idFocusNode.requestFocus();
    pwController.addListener(() => setState(() {}));

    // ✅ 상세주소 입력 감지용 listener 추가
    detailaddressController.addListener(() {
      if (stepIndex == 4) {
        setState(() {}); // 한 글자라도 입력 시 버튼 재렌더링
      }
    });
  }

  @override
  void dispose() {
    idController.dispose();
    super.dispose();
  }

  bool _isValidPassword(String pw) {
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pw);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pw);
    final hasAlphabet = RegExp(r'[a-zA-Z]').hasMatch(pw);
    final hasLength = pw.length >= 8;
    return hasAlphabet && hasSpecial && hasNumber;
  }

  Widget _buildPasswordValidationText(String pw) {
    final hasAlphabet = RegExp(r'[a-zA-Z]').hasMatch(pw);
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pw);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pw);
    final hasLength = pw.length >= 8;
    final isEmpty = pw.isEmpty;

    final validRule = hasAlphabet && hasSpecial && hasNumber;
    final icon = isEmpty
        ? const Text('-', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))
        : Icon(validRule ? Icons.check : Icons.close, color: validRule ? Colors.green : Colors.red, size: 16);

    final icon2 = isEmpty
        ? const Text('-', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))
        : Icon(hasLength ? Icons.check : Icons.close, color: hasLength ? Colors.green : Colors.red, size: 16);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          icon,
          SizedBox(width: MediaQuery.of(context).size.width * 0.012),
          Text(
            '영문, 특수기호, 숫자 포함',
            style: TextStyle(fontSize: 16, color: isEmpty ? Colors.grey : (validRule ? Colors.green : Colors.red)),
          ),
        ]),
        SizedBox(height: MediaQuery.of(context).size.height * 0.008),
        Row(children: [
          icon2,
          SizedBox(width: MediaQuery.of(context).size.width * 0.012),
          Text(
            '8자 이상 입력',
            style: TextStyle(fontSize : 16, color: isEmpty ? Colors.grey : (hasLength ? Colors.green : Colors.red)),
          ),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FixedBar(),
          TopNavigationAccount(
            title: '필수 정보',
            highlightedStep: 4,
            onBack: () => Navigator.pop(context),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.of(context).size.width * 0.06,
              vertical: MediaQuery.of(context).size.height * 0.04,
            ),
            child: ValueListenableBuilder<String>(
              valueListenable: focusLabel,
              builder: (context, value, _) => AnimatedTextLines(
                key: ValueKey(value),
                lines: [value],
                fontSize: 26,
                color: Colors.black,
                fontWeight: FontWeight.bold,
                textAlign: TextAlign.left,
              ),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.06),
              child: _buildStepContent(),
            ),
          ),
          _buildBottomButtons(),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        focusLabel.value = '잡팅에서 사용할\n아이디를 입력해주세요!';
        final idText = idController.text.trim();
        final isIdValid = RegExp(r'^[a-z0-9]{6,}$').hasMatch(idText);
        final isIdEmpty = idText.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: idController,
              focusNode: idFocusNode,
              style: const TextStyle(fontSize: 20),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: const InputDecoration(labelText: '아이디'),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => setState(() => stepIndex++),
            ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.008),            
              Text(
              isIdEmpty
                  ? '영문 소문자&숫자로 구성된 아이디를 입력해주세요.'
                  : isIdValid
                              ? '사용 가능한 아이디입니다.'
                              : '영문 소문자, 숫자로 6자 이상 입력해야합니다!',
                    style: TextStyle(
                color: isIdEmpty
                    ? Colors.grey
                    : (isIdValid ? Colors.green : Colors.red),
                fontSize: 16,
              ),
            ),
          ],
        );

      case 1:
        focusLabel.value = '8자 이상의\n비밀번호를 입력해주세요!';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: pwController,
              focusNode: pwFocusNode,
              style: const TextStyle(fontSize: 20),
              obscureText: !_showPassword,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9!@#\$%^&*(),.?":{}|<>]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: InputDecoration(
                labelText: '비밀번호',
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                ),
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => setState(() => stepIndex++),
            ),
            SizedBox(height: MediaQuery.of(context).size.height * 0.008),
            _buildPasswordValidationText(pwController.text),
          ],
        );

      case 2:
        focusLabel.value = '입력하신 비밀번호를\n다시 입력해주세요!';
        final repwText = repwController.text;
        final isEmpty = repwText.isEmpty;
        final isMatch = repwText == pwController.text && !isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: repwController,
              focusNode: repwFocusNode,
              style: const TextStyle(fontSize: 20),
              obscureText: !_showPassword,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9!@#\$%^&*(),.?":{}|<>]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: InputDecoration(
                labelText: '비밀번호 확인',
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                ),
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => setState(() => stepIndex++),
            ),
            SizedBox(height: MediaQuery.of(context).size.height * 0.008),
            Text(
              isEmpty
                  ? '비밀번호를 다시 입력해주세요!'
                  : (isMatch
                      ? '입력하신 비밀번호가 일치합니다!'
                      : '입력하신 비밀번호가 일치하지 않습니다!'),
              style: TextStyle(
                color: isEmpty
                    ? Colors.grey
                    : (isMatch ? Colors.green : Colors.red),
                fontSize: 16,
              ),
            ),
          ],
        );

      case 3:
        focusLabel.value = '매칭에 활용되는\n주소를 입력해주세요!';
        return TextFormField(
          controller: addressController,
          readOnly: true,
          style: const TextStyle(fontSize: 20),
          decoration: const InputDecoration(labelText: '주소'),
          onTap: () async {
            final result = await showPopupAddressSearch(context);
            if (result != null && result.isNotEmpty) {
              setState(() {
                addressController.text = result;
                stepIndex++;
              });
            }
          },
        );

      case 4:
        focusLabel.value = '상세 주소를\n입력해주세요!';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: detailaddressController,
              focusNode: detailaddressFocusNode,
              style: const TextStyle(fontSize: 20),
              decoration: const InputDecoration(labelText: '상세 주소'),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                Navigator.pushNamed(context, '/account_complete');
              },
            ),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '아파트/빌라 동, 호까지 입력해주세요!',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 4;
    final isPasswordValid = _isValidPassword(pwController.text);
    final isRepasswordValid = repwController.text == pwController.text && repwController.text.isNotEmpty;
    final idText = idController.text.trim();
    final isIdValid = RegExp(r'^(?=.*[a-z0-9])[a-z0-9]{6,}$').hasMatch(idText);

    final isSubmitEnabled = (stepIndex == 0)
        ? isIdValid
        : (stepIndex == 1)
            ? isPasswordValid
            : (stepIndex == 2)
                ? isRepasswordValid
                : (stepIndex == 3)
                    ? addressController.text.trim().isNotEmpty
                    : detailaddressController.text.trim().isNotEmpty;

    final buttonText = isLastStep ? '가입 완료' : '다음';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: stepIndex > 0 ? () => setState(() => stepIndex--) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade300,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                '이전',
                style: TextStyle(color: Colors.black, fontSize: 18),
              ),
            ),
          ),
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                ? () {
                    if (isLastStep) {
                      Navigator.pushNamed(context, '/account_complete');
                    } else {
                      setState(() {
                        stepIndex++;
                      });

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (stepIndex == 1) {
                          pwFocusNode.requestFocus();
                        } else if (stepIndex == 2) {
                          repwFocusNode.requestFocus();
                        } else if (stepIndex == 3) {
                          Future.delayed(const Duration(milliseconds: 300), () async {
                            final result = await showPopupAddressSearch(context);
                            if (result != null && result.isNotEmpty) {
                              setState(() {
                                addressController.text = result;
                                stepIndex = 4;
                              });
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                detailaddressFocusNode.requestFocus();
                              });
                            }
                          });
                        } else if (stepIndex == 4) {
                          detailaddressFocusNode.requestFocus();
                        }
                      });
                    }
                  }
                : null,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade500;
                  }
                  return const Color(0xFF7851A9);
                }),
                elevation: MaterialStateProperty.all(0),
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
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
