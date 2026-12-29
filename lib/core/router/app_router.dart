import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/models/auth_state.dart';
import '../../features/auth/provider/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/report/screens/report_form_screen.dart';
import '../../features/permit/screens/permit_form_screen.dart';
import '../../features/permit/screens/permits_screen.dart';
import '../../features/profile/screens/complete_profile_screen.dart';
import '../../features/contract/screens/contract_screen.dart';
import '../../features/contract/screens/sign_contract_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/timesheet/screens/timesheet_screen.dart';
import '../../features/timesheet/screens/timesheet_form_screen.dart';
import '../../features/reimbursement/screens/reimbursement_screen.dart';
import '../../features/reimbursement/screens/reimbursement_form_screen.dart';
import '../../features/idcard/screens/idcard_screen.dart';
import '../../features/certificate/screens/certificate_screen.dart';
import '../../features/announcement/screens/announcements_screen.dart';
import '../../features/schedule/screens/schedule_screen.dart';
import '../../features/learning/screens/learning_assignment_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Hanya watch isAuthenticated — ignore loading agar GoRouter tidak rebuild
  // saat login sedang proses (mencegah form terhapus & error hilang)
  final isAuthenticated = ref.watch(
    authProvider.select((s) => s.status == AuthStatus.authenticated),
  );
  final isInitial = ref.watch(
    authProvider.select((s) => s.status == AuthStatus.initial),
  );

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.uri.path;

      if (isInitial) return '/splash';
      if (!isAuthenticated && loc != '/login') return '/login';
      if (isAuthenticated && (loc == '/login' || loc == '/splash')) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login',  builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/home',   builder: (_, _) => const HomeScreen()),

      // Clock in/out — sekarang via AttendanceScreen (tab index 1)
      GoRoute(path: '/clock', builder: (_, _) => const HomeScreen(tab: 1)),

      // Laporan
      GoRoute(path: '/report/create', builder: (_, _) => const ReportFormScreen()),
      GoRoute(path: '/report/:id',    builder: (_, s)  => ReportFormScreen(reportId: s.pathParameters['id'])),

      // Ijin
      GoRoute(path: '/permits',       builder: (_, _) => const PermitsScreen()),
      GoRoute(path: '/permit/create', builder: (_, _) => const PermitFormScreen()),

      // Profil
      GoRoute(
        path: '/complete-profile',
        builder: (_, state) => CompleteProfileScreen(isEdit: state.uri.queryParameters['edit'] == 'true'),
      ),

      // Kontrak
      GoRoute(path: '/contracts',            builder: (_, _) => const ContractScreen()),
      GoRoute(path: '/contract/:id/sign',    builder: (_, s)  => SignContractScreen(contractId: s.pathParameters['id']!)),

      // Onboarding
      GoRoute(path: '/onboarding',           builder: (_, _) => const OnboardingScreen()),

      // Timesheet
      GoRoute(path: '/timesheets',           builder: (_, _) => const TimesheetScreen()),
      GoRoute(path: '/timesheet/create',     builder: (_, _) => const TimesheetFormScreen()),

      // Reimbursement
      GoRoute(path: '/reimbursements',       builder: (_, _) => const ReimbursementScreen()),
      GoRoute(path: '/reimbursement/create', builder: (_, _) => const ReimbursementFormScreen()),

      // ID Card
      GoRoute(path: '/idcard',               builder: (_, _) => const IdCardScreen()),

      // Sertifikat
      GoRoute(path: '/certificate',          builder: (_, _) => const CertificateScreen()),

      // Pengumuman & Surat Edaran
      GoRoute(path: '/announcements',        builder: (_, _) => const AnnouncementsScreen()),

      // Jadwal
      GoRoute(path: '/schedules',            builder: (_, _) => const ScheduleScreen()),

      // Tugas Pembelajaran Bulanan (PPT & Video)
      GoRoute(path: '/learning-assignments', builder: (_, _) => const LearningAssignmentScreen()),
    ],
  );
});
