import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:backend_services/backend_services.dart'
show SupabaseDatabaseService, SyncService;
import 'core/services/connectivity_service.dart';
import 'core/database/database_helper.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/biometric_service.dart';
import 'core/services/secure_credential_storage.dart';
import 'core/sync/background_sync_service.dart';
import 'firebase_options.dart';
import 'shared/viewmodels/auth_viewmodel.dart';
import 'shared/viewmodels/sync_viewmodel.dart';
import 'student/viewmodels/lesson_viewmodel.dart';
import 'student/viewmodels/quiz_viewmodel.dart';
import 'student/viewmodels/progress_viewmodel.dart';
import 'student/viewmodels/download_viewmodel.dart';
import 'student/viewmodels/progress_export_viewmodel.dart';
import 'teacher/viewmodels/teacher_lesson_viewmodel.dart';
import 'teacher/viewmodels/video_upload_viewmodel.dart';
import 'teacher/viewmodels/quiz_creator_viewmodel.dart';
import 'teacher/viewmodels/student_monitor_viewmodel.dart';
import 'teacher/viewmodels/session_viewmodel.dart';
import 'teacher/viewmodels/announcement_viewmodel.dart';
import 'shared/views/role_selection_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize local database
  await DatabaseHelper.instance.database;

  // Supabase credentials are injected at build time via --dart-define:
  //   flutter run \
  //     --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  //     --dart-define=SUPABASE_ANON_KEY=eyJ...
  // They are compiled into the binary and never written to disk,
  // so they cannot be extracted by reading the app bundle's asset files.
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  assert(supabaseUrl.isNotEmpty, 'SUPABASE_URL must be set via --dart-define');
  assert(supabaseAnonKey.isNotEmpty, 'SUPABASE_ANON_KEY must be set via --dart-define');

  // Initialize Firebase
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
    debug: false,
  );

  // Initialize Background Sync
  await BackgroundSyncService.initialize();

  runApp(const ALSStudyCompanionApp());
}

class ALSStudyCompanionApp extends StatelessWidget {
  const ALSStudyCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Core Services
        Provider<ConnectivityService>(
          create: (_) => ConnectivityService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<FirebaseAuthService>(
          create: (_) => FirebaseAuthService(),
        ),
        Provider<BiometricService>(create: (_) => BiometricService()),
        Provider<SecureCredentialStorage>(
          create: (_) => SecureCredentialStorage(),
        ),

        // Supabase Database & Sync Services
        Provider<SupabaseDatabaseService>(
          create: (_) => SupabaseDatabaseService(),
        ),
        Provider<SyncService>(
          create: (context) => SyncService(
            databaseService: context.read<SupabaseDatabaseService>(),
          ),
        ),

        // Shared ViewModels
        ChangeNotifierProvider(
          create: (context) => AuthViewModel(
            authService: context.read<FirebaseAuthService>(),
            db: DatabaseHelper.instance,
            biometricService: context.read<BiometricService>(),
            credentialStorage: context.read<SecureCredentialStorage>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => SyncViewModel(
            syncService: context.read<SyncService>(),
          ),
        ),

        // Student ViewModels
        ChangeNotifierProvider(create: (_) => LessonViewModel()),
        ChangeNotifierProvider(create: (_) => QuizViewModel()),
        ChangeNotifierProvider(create: (_) => ProgressViewModel()),
        ChangeNotifierProvider(create: (_) => DownloadViewModel()),
        ChangeNotifierProvider(create: (_) => ProgressExportViewModel()),

        // Teacher ViewModels
        ChangeNotifierProvider(create: (_) => TeacherLessonViewModel()),
        ChangeNotifierProvider(create: (_) => VideoUploadViewModel()),
        ChangeNotifierProvider(create: (_) => QuizCreatorViewModel()),
        ChangeNotifierProvider(create: (_) => StudentMonitorViewModel()),
        ChangeNotifierProvider(create: (_) => SessionViewModel()),
        ChangeNotifierProvider(create: (_) => AnnouncementViewModel()),
      ],
      child: MaterialApp(
        title: 'ALS Study Companion',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1565C0),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
        ),
        home: const RoleSelectionView(),
      ),
    );
  }
}
