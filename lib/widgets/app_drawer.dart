import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../routing/app_routes.dart';
import '../theme/app_theme.dart';

/// Navigation drawer with links to secondary screens and account sign-out.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  // Close the drawer before pushing so it isn't left open when returning.
  void _open(BuildContext context, String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.pushNamed(route);
  }

  /// Prompts for confirmation before signing out of Firebase Auth.
  Future<void> _logOut(BuildContext context) async {

    // Capture before awaiting the dialog in case the widget unmounts.
    final messenger = ScaffoldMessenger.of(context);

    // Making another log out button so users can log out of any tab without opening settings first
    final confirmed = await showDialog<bool>(
      context: context, 
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false), 
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't log out. Try again")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: AppColors.bannerGreen),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Smart Pantry',
                style: TextStyle(
                  color: AppColors.fontWhite,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('History'),
            onTap: () => _open(context, AppRoutes.history),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () => _open(context, AppRoutes.settings),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log Out'),
            onTap: () => _logOut(context),
          )
        ],
      )
    );
  }
}