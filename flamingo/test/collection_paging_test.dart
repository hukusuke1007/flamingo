import 'dart:async';

import 'package:flamingo/flamingo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _User extends Document<_User> {
  _User({super.snapshot});
}

Iterable<String> _ids(List<_User> users) => users.map((d) => d.id);

void main() {
  setUp(setUpFakes);

  group('CollectionPaging', () {
    late FakeQuery query;
    late CollectionPaging<_User> paging;
    setUp(() {
      query = FakeQuery();
      paging = CollectionPaging<_User>(
        query: query,
        limit: 2,
        decode: (snap) => _User(snapshot: snap),
      );
    });

    Future<List<_User>> load(List<String> ids) {
      final result = paging.load();
      query.requests.last.complete(ids);
      return result;
    }

    test('Should load the next page', () async {
      expect(_ids(await load(['0', '1'])), ['0', '1']);
      final first = paging.loadMore();
      final second = paging.loadMore();
      await pumpEventQueue();
      expect(query.requests, hasLength(2));
      expect(query.requests.last.startAfter, '1');
      query.requests.last.complete(['2', '3']);
      expect(_ids(await first), ['2', '3']);

      // It waits for the first, not to load the same page.
      await pumpEventQueue();
      expect(query.requests, hasLength(3));
      expect(query.requests.last.startAfter, '3');
      query.requests.last.complete(['4']);
      expect(_ids(await second), ['4']);
    });

    test('Should be able to load the next page after an error', () async {
      await load(['0', '1']);
      final failed = expectLater(paging.loadMore(), throwsException);
      await pumpEventQueue();
      query.requests.last.completer.completeError(Exception());
      await failed;
      paging.loadMore().ignore();
      await pumpEventQueue();
      expect(query.requests.last.startAfter, '1');
    });

    test('Should start from the first after an empty page', () async {
      await load(['0', '1']);
      expect(await load([]), isEmpty);
      paging.loadMore().ignore();
      await pumpEventQueue();
      expect(query.requests, hasLength(3));
      expect(query.requests.last.startAfter, isNull);
    });

    test('Should ignore loadMore before load', () async {
      await load(['0', '1']);
      final more = paging.loadMore();
      await pumpEventQueue();
      final moreRequest = query.requests.last;
      await load(['0', '1']);
      moreRequest.complete(['2', '3']);
      expect(await more, isEmpty);

      // The first page is shown again, so the next is the second page.
      paging.loadMore().ignore();
      await pumpEventQueue();
      expect(query.requests.last.startAfter, '1');
    });

    test('Should ignore the error of loadMore before load', () async {
      await load(['0', '1']);
      final more = paging.loadMore();
      await pumpEventQueue();
      final moreRequest = query.requests.last;
      await load(['0', '1']);
      moreRequest.completer.completeError(Exception());
      expect(await more, isEmpty);
    });

    test('Should not load more if load is called again', () async {
      await load(['0', '1']);
      final first = paging.load();
      final firstRequest = query.requests.last;
      final more = paging.loadMore();
      final second = paging.load();
      query.requests.last.complete(['0', '1']);
      firstRequest.complete(['a', 'b']);
      expect(_ids(await second), ['0', '1']);
      expect(await more, isEmpty);
      await first;
      expect(query.requests, hasLength(3));

      // The first load, which completed later, does not change the position.
      paging.loadMore().ignore();
      await pumpEventQueue();
      expect(query.requests.last.startAfter, '1');
    });

    test('Should load the same page again if decode fails', () async {
      var isFailed = false;
      paging = CollectionPaging<_User>(
        query: query,
        limit: 2,
        decode: (snap) =>
            isFailed ? throw const FormatException() : _User(snapshot: snap),
      );
      await load(['0', '1']);
      isFailed = true;
      final failed = expectLater(paging.loadMore(), throwsFormatException);
      await pumpEventQueue();
      query.requests.last.complete(['2', '3']);
      await failed;
      paging.loadMore().ignore();
      await pumpEventQueue();
      expect(query.requests.last.startAfter, '1');
    });

    test('Should report the error even if the result is not used', () async {
      final errors = <Object>[];
      await runZonedGuarded(() async {
        unawaited(paging.load());
        query.requests.last.completer.completeError(Exception());
        await pumpEventQueue();
      }, (error, _) => errors.add(error));
      expect(errors, [isException]);
    });

    test('Should call fromCache only once if it throws', () async {
      var count = 0;
      final result = paging.load(
        fromCache: (_) {
          count++;
          throw const FormatException();
        },
      );
      expect(query.requests.single.source, Source.cache);
      query.requests.single.complete(['0']);
      await expectLater(result, throwsFormatException);
      expect(count, 1);
    });

    test('Should return the empty list if the cache is unavailable', () async {
      final caches = <List<_User>>[];
      final result = paging.load(fromCache: caches.add);
      query.requests.last.completer.completeError(Exception());
      await pumpEventQueue();
      expect(caches, [isEmpty]);
      query.requests.last.complete(['0']);
      expect(_ids(await result), ['0']);
    });
  });

  group('CollectionPagingListener', () {
    late FakeQuery query;
    late Set<String> invalidIds;
    late CollectionPagingListener<_User> listener;
    setUp(() {
      query = FakeQuery();
      listener = CollectionPagingListener<_User>(
        query: query,
        initialLimit: 2,
        pagingLimit: 2,
        decode: (snap) => invalidIds.contains(snap.id)
            ? throw const FormatException()
            : _User(snapshot: snap),
      );
      invalidIds = {};
    });
    tearDown(() => listener.dispose());

    test('Should apply changes', () {
      listener.fetch();
      query.listeners.single.add([
        FakeDocumentChange.added('a', 0),
        FakeDocumentChange.added('b', 1),
      ]);
      final first = listener.data.value;
      expect(_ids(first), ['a', 'b']);
      expect(listener.hasMore, isTrue);

      query.listeners.single.add([FakeDocumentChange.modified('a', 0, 1)]);
      expect(_ids(listener.data.value), ['b', 'a']);
      query.listeners.single.add([FakeDocumentChange.removed('b', 0)]);
      expect(_ids(listener.data.value), ['a']);
      expect(listener.hasMore, isFalse);
      expect(_ids(first), ['a', 'b']);
    });

    test('Should add the initial data only once', () async {
      final data = <int>[];
      listener.data.listen((d) => data.add(d.length));
      listener.fetch();
      await pumpEventQueue();
      expect(data, [0]);
      expect(listener.hasMore, isTrue);
      query.listeners.single.add([FakeDocumentChange.added('a', 0)]);
      await pumpEventQueue();
      expect(data, [0, 1]);
    });

    test('Should have only one listener of Firestore', () async {
      listener.loadMore();
      expect(query.listeners, isEmpty);
      listener.fetch();
      query.listeners.single.add([
        FakeDocumentChange.added('a', 0),
        FakeDocumentChange.added('b', 1),
      ]);
      listener
        ..loadMore()
        ..loadMore();
      final [first, second] = query.listeners;
      expect(first.limit, 2);
      expect(first.isListening, isFalse);
      expect(second.limit, 4);
      expect(second.isListening, isTrue);

      final isDisposed = listener.dispose();
      listener.loadMore();
      await isDisposed;
      expect(query.listeners, hasLength(2));
      expect(second.isListening, isFalse);
    });

    test('Should recover after decode fails', () async {
      final errors = <Object>[];
      listener.data.listen((_) {}, onError: errors.add);
      listener.fetch();
      query.listeners.single.add([FakeDocumentChange.added('a', 0)]);
      invalidIds.add('b');
      query.listeners.single.add(
        [
          FakeDocumentChange.removed('a', 0),
          FakeDocumentChange.added('b', 0),
          FakeDocumentChange.added('c', 1),
        ],
        ids: ['b', 'c'],
      );
      await pumpEventQueue();
      expect(errors, [isFormatException]);
      expect(_ids(listener.data.value), ['a']);

      // The indexes do not match the last list.
      invalidIds.clear();
      query.listeners.single.add(
        [FakeDocumentChange.modified('c', 1, 0)],
        ids: ['c', 'b'],
      );
      await pumpEventQueue();
      expect(_ids(listener.data.value), ['c', 'b']);
      query.listeners.single.add(
        [FakeDocumentChange.removed('c', 0)],
        ids: ['b'],
      );
      expect(_ids(listener.data.value), ['b']);
      expect(errors, hasLength(1));
    });

    test('Should add the error of Firestore to data', () async {
      final errors = <Object>[];
      listener.data.listen((_) {}, onError: errors.add);
      listener.fetch();
      query.listeners.single.add([
        FakeDocumentChange.added('a', 0),
        FakeDocumentChange.added('b', 1),
      ]);
      listener.loadMore();
      query.listeners.last.controller.addError(const FormatException());
      await pumpEventQueue();
      expect(errors, [isFormatException]);
      expect(_ids(listener.data.value), ['a', 'b']);

      // It is not loading any more, so it can be loaded again.
      listener.loadMore();
      expect(query.listeners, hasLength(3));
    });
  });
}
