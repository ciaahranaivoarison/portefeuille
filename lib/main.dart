import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'core/app_theme.dart';
import 'core/reglages.dart';
import 'data/app_database.dart';
import 'features/lock/app_gate.dart';

/// Vrai sur un ordinateur (Windows, Linux, macOS).
bool get _ordinateur =>
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Windows et Linux n'ont pas SQLite d'origine : on utilise sa version FFI,
  // avec un dossier de données fixe pour l'utilisateur.
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dossier = await getApplicationSupportDirectory();
    await databaseFactory.setDatabasesPath(dossier.path);
  }

  await AppDatabase.instance.database;
  await Reglages.instance.charger();
  runApp(const GestionArgentApp());
}

class GestionArgentApp extends StatelessWidget {
  const GestionArgentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Reglages.instance,
      builder: (context, _) => MaterialApp(
        title: "Gestion d'argent",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: Reglages.instance.mode,
        locale: Reglages.instance.locale,
        supportedLocales: const [Locale('fr'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // Sur ordinateur : l'application est centrée dans une colonne de
        // la largeur d'un grand téléphone.
        builder: (context, child) {
          if (!_ordinateur || child == null) {
            return child ?? const SizedBox.shrink();
          }
          final p = context.pal;
          return ColoredBox(
            color: p.surfaceDouce,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.fond,
                    boxShadow: [
                      BoxShadow(
                        color: p.principal.withValues(alpha: 0.18),
                        blurRadius: 36,
                      ),
                    ],
                  ),
                  child: ClipRect(child: child),
                ),
              ),
            ),
          );
        },
        home: const AppGate(),
      ),
    );
  }
}