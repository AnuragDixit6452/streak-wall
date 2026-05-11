import 'package:flutter_test/flutter_test.dart';
import 'package:streak_wall/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await initHiveForFlutter();
    await tester.pumpWidget(const ProviderScope(child: StreakWallApp()));
    // Initial state shows a loading spinner while session is being restored.
    expect(find.byType(StreakWallApp), findsOneWidget);
  });
}
