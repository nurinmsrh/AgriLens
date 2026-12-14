import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/history/scan_repository.dart';
import 'core/classifier/classifier.dart';
import 'core/classifier/mock_classifier.dart';
import 'core/database/app_database.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/database/content_repository.dart';
import 'features/treatment/treatment_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Open the database once at startup so any problem shows up straight away.
  final database = AppDatabase();
  await database.database;

  runApp(AgriLensApp(database: database));
}

class AgriLensApp extends StatelessWidget {
  final AppDatabase database;

  const AgriLensApp({super.key, required this.database});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: database),
        ChangeNotifierProvider<ScanRepository>(
          create: (context) => ScanRepository(context.read<AppDatabase>()),
        ),
        Provider<ContentRepository>(
          create: (context) => ContentRepository(context.read<AppDatabase>()),
        ),
        ChangeNotifierProvider<TreatmentRepository>(
          create: (context) =>
              TreatmentRepository(context.read<AppDatabase>()),
        ),
        // Swap MockClassifier for the real TFLite classifier later.
        Provider<Classifier>(create: (_) => MockClassifier()),
      ],
      child: MaterialApp.router(
        title: 'AgriLens',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: appRouter,
      ),
    );
  }
}