import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/telemetry/telemetry_providers.dart';
import 'features/assistant/presentation/pages/assistant_page.dart';
import 'features/notes/presentation/pages/note_detail_page.dart';
import 'features/notes/presentation/pages/notes_page.dart';
import 'features/posts/presentation/pages/posts_page.dart';
import 'features/settings/presentation/pages/settings_page.dart';

/// Konstanta rute + GoRouter terpusat (dipisah dari main.dart).
const routeNotes = '/';
const routeNoteDetail = '/note/:id';

final appRouter = GoRouter(
  routes: [
    GoRoute(path: routeNotes, builder: (context, state) => const HomeShell()),
    GoRoute(
      path: routeNoteDetail,
      builder: (context, state) => NoteDetailPage(
        id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
      ),
    ),
  ],
);

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  static const _tabRoutes = ['notes', 'posts', 'assistant', 'settings'];

  int _index = 0;

  @override
  void initState() {
    super.initState();
    // `screen_view` hanya membawa nama rute, bukan isi halaman.
    ref
        .read(telemetryProvider)
        .logEvent('screen_view', params: {'route': _tabRoutes[_index]});
  }

  void _selectTab(int index) {
    setState(() => _index = index);
    ref
        .read(telemetryProvider)
        .logEvent('screen_view', params: {'route': _tabRoutes[index]});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Hanya tab aktif yang dibangun (optimasi Minggu 11). Konsekuensinya
      // posisi scroll tiap tab direset saat berpindah; state yang penting
      // (kata kunci cari, riwayat chat) disimpan di provider, bukan di widget.
      body: switch (_index) {
        0 => const NotesPage(),
        1 => const PostsPage(),
        2 => const AssistantPage(),
        _ => const SettingsPage(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.notes), label: 'Catatan'),
          NavigationDestination(icon: Icon(Icons.article), label: 'Posts'),
          NavigationDestination(icon: Icon(Icons.smart_toy), label: 'Asisten'),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
