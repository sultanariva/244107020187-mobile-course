import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/telemetry/telemetry_providers.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'routes.dart';

void main() {
  // Container dibuat lebih dulu supaya penangkap kesalahan global memakai
  // instance telemetry yang sama dengan yang dipakai widget.
  final container = ProviderContainer();
  final telemetry = container.read(telemetryProvider);

  // Kesalahan framework (build, layout, gesture) dicatat sebelum ditampilkan
  // ke pengguna. Pesannya disensor di LocalTelemetry, bukan di sini.
  FlutterError.onError = (details) {
    telemetry.recordError(details.exception, details.stack, fatal: true);
    FlutterError.presentError(details);
  };

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(darkModeProvider).value ?? false;
    return MaterialApp.router(
      title: 'Week 5 Offline Notes',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: darkMode ? Brightness.dark : Brightness.light,
        ),
      ),
      routerConfig: appRouter,
    );
  }
}
