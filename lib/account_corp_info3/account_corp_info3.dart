import 'package:flutter/material.dart';
import 'fixed_bar.dart';
import 'header.dart';
import 'progress_bar.dart';
import 'target_info_form.dart';
import 'salary_range.dart';
import 'footer.dart';

class AccountCorpInfo3 extends StatelessWidget {
  const AccountCorpInfo3({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          color: Colors.white,
          child: Column(
            children: [
              const FixedBar(),
              const Header(),
              const ProgressBar(),
              Container(
                color: const Color(0xFFF5F5F5),
                padding: const EdgeInsets.fromLTRB(30, 17, 30, 0),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '채용 타겟 정보',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 10),
                    TargetInfoForm(),
                    SizedBox(height: 10),
                    SizedBox(height: 10),
                    SalaryRange(),
                  ],
                ),
              ),
              const Footer(),
            ],
          ),
        ),
      ),
    );
  }
}
