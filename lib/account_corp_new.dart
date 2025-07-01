import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'components/top_nv_account.dart';

class AccountCorpNew extends StatefulWidget {
  const AccountCorpNew({super.key});

  @override
  State<AccountCorpNew> createState() => _AccountCorpNewState();
}

class _AccountCorpNewState extends State<AccountCorpNew> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationAccount(
            title: '본인 인증',
            highlightedStep: 3,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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
