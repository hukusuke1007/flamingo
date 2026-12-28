import 'package:flamingo/flamingo.dart';
import 'package:flamingo_example/main.dart';
import 'package:flamingo_example/model/user.dart';
import 'package:flamingo_example/user_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'utils.dart';

/// Pumps until [finder] matches [matcher], since Firestore takes time.
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, [
  Matcher matcher = findsWidgets,
]) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (matcher.matches(finder, <dynamic, dynamic>{})) {
      return;
    }
  }
  expect(finder, matcher);
}

void main() {
  testWidgets('Paging page should show users', (tester) async {
    final user = User()..name = Helper.randomString(length: 20);
    await documentAccessor.save(user);
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Paging'));
    await _pumpUntil(tester, find.text(user.id));
    expect(find.textContaining(user.name!), findsOneWidget);
  });

  testWidgets('Paging page should load by scrolling', (tester) async {
    final batch = Batch();
    for (var i = 0; i < 25; i++) {
      batch.save(User());
    }
    await batch.commit();
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Paging'));
    await _pumpUntil(tester, find.text('Paging (20)'));
    await tester.pumpAndSettle();

    // Load the second page
    final list = find.byType(CustomScrollView);
    await tester.fling(list, const Offset(0, -500), 5000);
    await _pumpUntil(tester, find.text('Paging (20)'), findsNothing);
    await tester.pumpAndSettle();
    final title = tester.widget<Text>(find.textContaining('Paging (')).data!;
    expect(int.parse(title.replaceAll(RegExp('[^0-9]'), '')), greaterThan(20));

    // Pull to refresh
    final user = User()..name = Helper.randomString(length: 20);
    await documentAccessor.save(user);
    await tester.fling(list, const Offset(0, 500), 20000);
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, 400));
    await _pumpUntil(tester, find.text(user.id));
    expect(find.text('Paging (20)'), findsOneWidget);
  });

  for (final title in [
    'Paging Listener',
    'Paging Listener with StreamBuilder',
  ]) {
    testWidgets('$title page should add, update and delete', (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.tap(find.text(title));
      await _pumpUntil(tester, find.byType(AddUserButton));
      await tester.pumpAndSettle();

      // The latest user is at the top.
      final now = Timestamp.now();
      await tester.tap(find.byType(AddUserButton));
      User? user;
      await _pumpUntil(
        tester,
        find.byWidgetPredicate((widget) {
          if (widget is UserTile &&
              widget.index == 0 &&
              widget.user.createdAt!.compareTo(now) >= 0) {
            user = widget.user;
            return true;
          }
          return false;
        }),
      );
      final id = user!.id;
      final name = user!.name!;
      expect(find.textContaining(name), findsOneWidget);

      await tester.tap(find.text(id));
      await _pumpUntil(tester, find.textContaining(name), findsNothing);
      expect(find.text(id), findsOneWidget);

      await tester.drag(find.text(id), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await _pumpUntil(tester, find.text(id), findsNothing);
      expect(await documentAccessor.load<User>(User(id: id)), isNull);
    });
  }
}
