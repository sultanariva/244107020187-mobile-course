import 'dart:ui';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/telemetry/telemetry_providers.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase dibaca dari android/app/google-services.json lewat plugin Gradle.
  // Kalau berkas itu tidak ada, build gagal lebih awal, bukan diam-diam tanpa
  // telemetry.
  await Firebase.initializeApp();

  // Koleksi dinyalakan eksplisit supaya build debug pun ikut mengirim, bukan
  // hanya build rilis. Ini disengaja untuk pengujian minggu 14.
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
  await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);

  // Container dibuat lebih dulu supaya penangkap kesalahan global memakai
  // instance telemetry yang sama dengan yang dipakai widget.
  final container = ProviderContainer();
  final telemetry = container.read(telemetryProvider);

  // Kesalahan framework (build, layout, gesture) dicatat sebelum ditampilkan
  // ke pengguna. Pesannya disensor di lapisan sanitizer, bukan di sini.
  FlutterError.onError = (details) {
    telemetry.recordError(details.exception, details.stack, fatal: true);
    FlutterError.presentError(details);
  };

  // Kesalahan asinkron yang tidak ditangkap framework Flutter. Tanpa ini,
  // exception di luar build/render hanya hilang tanpa jejak.
  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.recordError(error, stack, fatal: true);
    return true;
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
