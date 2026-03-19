import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/content_editor/presentation/content_editor_page.dart';
import '../../features/board_manager/presentation/board_manager_page.dart';
import '../../features/chatbot_config/presentation/chatbot_config_page.dart';
import '../widgets/admin_shell.dart';

class AppRoutes {
  static const String login = '/login';
  static const String dashboard = '/';
  static const String contentEditor = '/content';
  static const String boards = '/boards';
  static const String chatbot = '/chatbot';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.login,
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginPage(),
    ),
    ShellRoute(
      builder: (context, state, child) => AdminShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.dashboard,
          builder: (context, state) => const DashboardPage(),
        ),
        GoRoute(
          path: AppRoutes.contentEditor,
          builder: (context, state) => const ContentEditorPage(),
        ),
        GoRoute(
          path: AppRoutes.boards,
          builder: (context, state) => const BoardManagerPage(),
        ),
        GoRoute(
          path: AppRoutes.chatbot,
          builder: (context, state) => const ChatbotConfigPage(),
        ),
      ],
    ),
  ],
);
