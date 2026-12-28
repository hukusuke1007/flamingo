import 'package:material_ui/material_ui.dart';

import 'collection_paging_listener_page.dart';
import 'collection_paging_listener_stream_builder_page.dart';
import 'collection_paging_page.dart';
import 'emulator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeFlamingo();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    title: 'Flamingo sample app',
    debugShowCheckedModeBanner: false,
    home: HomePage(),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Flamingo sample app')),
    body: ListView(
      children: [
        ListTile(
          title: const Text('Paging'),
          subtitle: const Text('CollectionPaging'),
          onTap: () => _push(context, const CollectionPagingPage()),
        ),
        ListTile(
          title: const Text('Paging Listener'),
          subtitle: const Text('CollectionPagingListener'),
          onTap: () => _push(context, const CollectionPagingListenerPage()),
        ),
        ListTile(
          title: const Text('Paging Listener with StreamBuilder'),
          subtitle: const Text('CollectionPagingListener'),
          onTap: () => _push(
            context,
            const CollectionPagingListenerStreamBuilderPage(),
          ),
        ),
      ],
    ),
  );

  void _push(BuildContext context, Widget page) => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (context) => page));
}
