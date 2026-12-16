
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  final Color primary = const Color(0xFF6C35DE);
  final Color background = const Color(0xFFF7F5FC);

  User? get user => FirebaseAuth.instance.currentUser;

  bool get isEmailAccount =>
      user?.providerData.any((p) => p.providerId == 'password') ?? false;

  String get loginMethod {
    final providers = user?.providerData.map((p) => p.providerId).toList() ?? [];

    if (providers.contains('google.com')) return 'Google Account';
    if (providers.contains('phone')) return 'Phone Number';
    if (providers.contains('password')) return 'Email & Password';

    return 'Firebase Account';
  }

  String get initials {
    final name = user?.displayName?.trim() ?? '';

    if (name.isEmpty) {
      return user?.email?.substring(0, 1).toUpperCase() ?? 'U';
    }

    final parts = name.split(' ');
    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }

    return name.substring(0, 1).toUpperCase();
  }

  Future<void> editName() async {
    final controller = TextEditingController(
      text: user?.displayName ?? '',
    );

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Full Name'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text.trim();

              if (value.length < 3) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Name must contain at least 3 characters'),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null || user == null) return;

    try {
      await user!.updateDisplayName(name);
      await user!.reload();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to update name. Please try again.');
    }
  }

  Future<void> changePassword() async {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: oldController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty
                          ? 'Enter current password'
                          : null,
                ),
                TextFormField(
                  controller: newController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                  ),
                  validator: (value) =>
                      value == null || value.length < 6
                          ? 'Minimum 6 characters required'
                          : null,
                ),
                TextFormField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                  ),
                  validator: (value) =>
                      value != newController.text
                          ? 'Passwords do not match'
                          : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (confirmed != true || user == null) {
      oldController.dispose();
      newController.dispose();
      confirmController.dispose();
      return;
    }

    try {
      final currentUser = user!;

      final credential = EmailAuthProvider.credential(
        email: currentUser.email!,
        password: oldController.text,
      );

      await currentUser.reauthenticateWithCredential(credential);
      await currentUser.updatePassword(newController.text);

      if (!mounted) return;

      showMessage('Password changed successfully.');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      if (e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        showMessage('Current password is incorrect.');
      } else if (e.code == 'requires-recent-login') {
        showMessage('Please login again and try.');
      } else {
        showMessage(e.message ?? 'Password update failed.');
      }
    } catch (e) {
      if (mounted) showMessage('Unable to change password.');
    } finally {
      oldController.dispose();
      newController.dispose();
      confirmController.dispose();
    }
  }

  Future<void> resendVerification() async {
    try {
      await _authService.sendVerificationEmail();

      if (!mounted) return;

      showMessage('Verification email sent successfully.');
    } catch (e) {
      if (mounted) showMessage('Unable to send verification email.');
    }
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _authService.logout();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
        (route) => false,
      );
    } catch (e) {
      if (mounted) showMessage('Logout failed. Please try again.');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget profileTile({
    required IconData icon,
    required String title,
    required String value,
    VoidCallback? onTap,
    Color? iconColor,
  }) {
    return ListTile(
      leading: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: (iconColor ?? primary).withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor ?? primary),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(value),
      trailing: onTap == null
          ? null
          : const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;

    return Scaffold(
      backgroundColor: background,
      body: currentUser == null
          ? const Center(child: Text('No user is logged in.'))
          : RefreshIndicator(
              onRefresh: () async {
                await currentUser.reload();
                if (mounted) setState(() {});
              },
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // PROFILE HEADER
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF6C35DE),
                          Color(0xFF9870EC),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.white,
                          backgroundImage: currentUser.photoURL == null
                              ? null
                              : NetworkImage(currentUser.photoURL!),
                          child: currentUser.photoURL == null
                              ? Text(
                                  initials,
                                  style: TextStyle(
                                    color: primary,
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          currentUser.displayName ?? 'Student',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          currentUser.email ??
                              currentUser.phoneNumber ??
                              'AI StudyMate User',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 15),
                        OutlinedButton.icon(
                          onPressed: editName,
                          icon: const Icon(Icons.edit, size: 17),
                          label: const Text('Edit Profile'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Card(
                    color: Colors.white,
                    child: Column(
                      children: [
                        profileTile(
                          icon: Icons.person_outline,
                          title: 'Full Name',
                          value: currentUser.displayName ?? 'Not available',
                          onTap: editName,
                        ),
                        const Divider(height: 1),
                        profileTile(
                          icon: Icons.email_outlined,
                          title: 'Email Address',
                          value: currentUser.email ?? 'Not available',
                        ),
                        const Divider(height: 1),
                        profileTile(
                          icon: Icons.verified_user_outlined,
                          title: 'Email Verification',
                          value: currentUser.email == null
                              ? 'Not applicable'
                              : currentUser.emailVerified
                                  ? 'Verified'
                                  : 'Not verified',
                          iconColor: currentUser.emailVerified
                              ? Colors.green
                              : Colors.orange,
                          onTap: currentUser.email != null &&
                                  !currentUser.emailVerified
                              ? resendVerification
                              : null,
                        ),
                        const Divider(height: 1),
                        profileTile(
                          icon: Icons.phone_outlined,
                          title: 'Phone Number',
                          value: currentUser.phoneNumber ?? 'Not added',
                        ),
                        const Divider(height: 1),
                        profileTile(
                          icon: Icons.login,
                          title: 'Login Method',
                          value: loginMethod,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Account Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Card(
                    color: Colors.white,
                    child: Column(
                      children: [
                        if (isEmailAccount)
                          profileTile(
                            icon: Icons.lock_outline,
                            title: 'Change Password',
                            value: 'Update your account password',
                            onTap: changePassword,
                          ),
                        if (isEmailAccount)
                          const Divider(height: 1),
                        profileTile(
                          icon: Icons.logout,
                          title: 'Logout',
                          value: 'Sign out from your account',
                          iconColor: Colors.red,
                          onTap: logout,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  Center(
                    child: Text(
                      'AI StudyMate',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            ),
    );
  }
}
