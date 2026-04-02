import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:movie_tracker/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('loads movie tracker shell', (WidgetTester tester) async {
    await tester.pumpWidget(const MovieTrackerApp());
    await tester.pumpAndSettle();

    expect(find.text('Movie & TV Tracker'), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Search'), findsWidgets);
    expect(find.text('Library'), findsWidgets);
  });
}
