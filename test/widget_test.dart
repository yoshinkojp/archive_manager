import 'package:flutter_test/flutter_test.dart';

import 'package:archive_manager/main.dart';

void main() {
  testWidgets('アプリが起動する', (WidgetTester tester) async {
    await tester.pumpWidget(const ArchiveManagerApp());
    expect(find.text('アーカイブマネージャー'), findsOneWidget);
  });
}
