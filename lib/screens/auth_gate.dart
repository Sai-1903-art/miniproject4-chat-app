import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_state_provider.dart';
import '../services/auth_service.dart';
import 'chat_dashboard_screen.dart';
import 'login_screen.dart';

/// Listens to Firebase authentication state and routes between auth and chat UI.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final firebaseUser = snapshot.data;
        final appState = context.read<AppStateProvider>();

        if (firebaseUser != null) {
          if (appState.currentUser?.uid != firebaseUser.uid) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                context.read<AppStateProvider>().bindUser(firebaseUser.uid);
              }
            });
          }
          return const ChatDashboardScreen();
        }

        if (appState.currentUser != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.read<AppStateProvider>().clearUser();
            }
          });
        }
        return const LoginScreen();
      },
    );
  }
}
