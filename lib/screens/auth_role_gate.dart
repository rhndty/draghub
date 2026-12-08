import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/role_dashboard_resolver.dart';
import 'login_screen.dart';

/// Keeps the active portal synchronized with Firebase Auth and the live user
/// profile document. Role changes are observed, not edited by the client.
class AuthRoleGate extends StatelessWidget {
  const AuthRoleGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingView();
        }
        final user = authSnapshot.data;
        if (user == null) return const LoginScreen();

        return StreamBuilder<UserModel?>(
          stream: AuthService().watchProfile(user.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingView();
            }
            if (profileSnapshot.hasError) {
              return _ProfileError(message: 'Profil akun tidak dapat dibaca.');
            }
            final profile = profileSnapshot.data;
            if (profile == null) {
              return const _ProfileError(
                message: 'Dokumen profil tidak ditemukan. Silakan hubungi administrator.',
              );
            }
            return RoleDashboardResolver.screenFor(profile.role);
          },
        );
      },
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    ),
  );
}
