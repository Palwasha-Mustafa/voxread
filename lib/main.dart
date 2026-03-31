import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/student/home_screen.dart';
import 'screens/student/upload_screen.dart';
import 'screens/student/reader_screen.dart';
import 'screens/student/notebook_screen.dart';
import 'screens/student/history_screen.dart';
import 'screens/student/assignment_screen.dart';
import 'screens/student/group_study_screen.dart';
import 'screens/student/resource_screen.dart';
import 'screens/teacher/dashboard_screen.dart';
import 'screens/teacher/assignment_upload_screen.dart';
import 'screens/teacher/feedback_screen.dart';
import 'screens/teacher/resource_screen.dart' as teacher;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const VoxReadApp());
}

class VoxReadApp extends StatelessWidget {
  const VoxReadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VoxRead',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
        ),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        // ── Core ──────────────────────────────────────────
        '/':                (context) => const SplashScreen(),
        '/onboarding':      (context) => const OnboardingScreen(),
        '/login':           (context) => const LoginScreen(),
        '/signup':          (context) => const SignupScreen(),

        // ── Student ───────────────────────────────────────
        '/student-home':    (context) => const HomeScreen(),
        '/upload':          (context) => const UploadScreen(),
        '/reader':          (context) => const ReaderScreen(),
        '/notebook':        (context) => const NotebookScreen(),
        '/history':         (context) => const HistoryScreen(),
        '/assignments':     (context) => const AssignmentScreen(),
        '/group-study':     (context) => const GroupStudyScreen(),
        '/resources':       (context) => const ResourceScreen(),

        // ── Teacher ───────────────────────────────────────
        '/teacher-dashboard':       (context) => const DashboardScreen(),
        '/teacher-assignment-upload':(context) => const AssignmentUploadScreen(),
        '/teacher-feedback':        (context) => const FeedbackScreen(),
        '/teacher-resources':       (context) => teacher.ResourceScreen(),
      },
    );
  }
}