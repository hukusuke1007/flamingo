import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flamingo_example/pull_to_refresh.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int loadMoreCount;
  late int refreshCount;
  setUp(() => loadMoreCount = refreshCount = 0);

  Future<void> pump(
    WidgetTester tester, {
    int itemCount = 20,
    Duration latency = const Duration(milliseconds: 20),
  }) => tester.pumpWidget(
    CupertinoApp(
      home: PullToRefresh(
        onRefresh: () async => refreshCount++,
        onLoadMore: () async {
          loadMoreCount++;
          await Future<void>.delayed(latency);
        },
        slivers: [
          SliverList.builder(
            itemCount: itemCount,
            itemBuilder: (context, index) =>
                SizedBox(height: 100, child: Text('$index')),
          ),
        ],
      ),
    ),
  );

  final list = find.byType(CustomScrollView);

  testWidgets('Should load more only once for a scroll', (tester) async {
    await pump(tester);
    for (var i = 1; i <= 3; i++) {
      await tester.fling(list, const Offset(0, -500), 5000);
      await tester.pumpAndSettle();
      expect(loadMoreCount, i);
    }
    expect(refreshCount, 0);
  });

  testWidgets('Should not load more while loading', (tester) async {
    await pump(tester, latency: const Duration(seconds: 10));
    for (var i = 0; i < 3; i++) {
      await tester.fling(list, const Offset(0, -500), 5000);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(loadMoreCount, 1);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets('Should load more if the list is short', (tester) async {
    await pump(tester, itemCount: 1);
    expect(loadMoreCount, 0);
    await tester.drag(list, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(loadMoreCount, 1);
  });

  testWidgets('Should not load more by the list in the slivers', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: PullToRefresh(
          onLoadMore: () async => loadMoreCount++,
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 20,
                  itemBuilder: (context, index) => const SizedBox(width: 100),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.fling(find.byType(ListView), const Offset(-500, 0), 5000);
    await tester.pumpAndSettle();
    expect(loadMoreCount, 0);
  });

  testWidgets('Should load more by the mouse wheel', (tester) async {
    await pump(tester);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(tester.getCenter(list)));
    for (var i = 1; i <= 2; i++) {
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, -300)));
      await tester.pumpAndSettle();
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 9999)));
      await tester.pumpAndSettle();
      expect(loadMoreCount, i);
    }
  });

  testWidgets('Should refresh by pulling the list', (tester) async {
    await pump(tester, itemCount: 1);
    await tester.drag(list, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(refreshCount, 1);
    expect(loadMoreCount, 0);
  });

  testWidgets('Should not throw if it is disposed while loading', (
    tester,
  ) async {
    await pump(tester, latency: const Duration(seconds: 10));
    await tester.fling(list, const Offset(0, -500), 5000);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(loadMoreCount, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
