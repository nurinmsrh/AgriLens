import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/history/scan_repository.dart';
import 'core/classifier/classifier.dart';
import 'core/classifier/tflite_classifier.dart';
import 'core/database/app_database.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/database/content_repository.dart';
import 'features/treatment/treatment_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final interpreter = await Interpreter.fromAsset(
      'assets/models/agrilens_resnet50_fp16.tflite',
    );
    debugPrint('INPUT: ${interpreter.getInputTensor(0).shape}');
    debugPrint('OUTPUT: ${interpreter.getOutputTensor(0).shape}');
    interpreter.close();
  } catch (e) {
    debugPrint('MODEL LOAD FAILED: $e');
  }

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
        Provider<Classifier>(create: (_) => TfliteClassifier()),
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