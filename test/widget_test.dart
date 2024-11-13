import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustjob/main.dart';

void main() {
  testWidgets('App shows loading screen and navigates to MainBeLoginScreen', (WidgetTester tester) async {
    // 앱을 빌드하고 첫 번째 프레임을 렌더링합니다.
    await tester.pumpWidget(const FigmaToCodeApp());

    // 로딩 화면(CircularProgressIndicator)이 처음에 표시되는지 확인합니다.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // 애니메이션이나 화면 전환이 끝날 때까지 기다립니다.
    await tester.pumpAndSettle();

    // MainBeLoginScreen으로 이동했는지 확인합니다.
    expect(find.text('TRUST\nJOB'), findsOneWidget);  // 'TRUST JOB' 텍스트를 확인
    expect(find.text('AI 기반 채용 매칭!\nTRUST JOB!'), findsOneWidget);  // 'AI 기반 채용 매칭!' 텍스트를 확인
  });
}
