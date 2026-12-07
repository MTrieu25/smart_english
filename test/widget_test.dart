
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_english/main.dart';

void main() {
  testWidgets('Smart English app displays correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartEnglishApp());

    expect(find.text('SMART ENGLISH'), findsOneWidget);
    expect(find.text('Learn English Every Day'), findsOneWidget);
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(find.text('Từ điển'), findsOneWidget);
    expect(find.text('Flashcard'), findsOneWidget);
    expect(find.text('Kiểm tra'), findsOneWidget);
    expect(find.text('Sổ từ'), findsOneWidget);
  });
}
