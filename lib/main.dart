import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'src/imports/core_imports.dart';
import 'src/imports/packages_imports.dart';
import 'src/app.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await EasyLocalization.ensureInitialized();
  // Fall back to .env.example so fresh clones and CI run without a committed .env.
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Optional .env asset not bundled ($e); trying .env.example');
    }
    try {
      await dotenv.load(fileName: '.env.example');
    } catch (fallbackError) {
      if (kDebugMode) {
        debugPrint('Fallback .env.example load failed: $fallbackError');
      }
    }
  }

  await StorageService.instance.init();
  await AppConfig.init();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    AppLogger.error('Firebase initialization: $e');
  }

  runApp(
    const LocalizationWrapper(
      child: StateWrapper(
        child: App(),
      ),
    ),
  );
}
