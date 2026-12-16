
import 'package:flutter/material.dart';

import 'manage_users_screen.dart';
import 'admin_chat_history_screen.dart';
import 'admin_pdf_summaries_screen.dart';
import 'admin_notes_screen.dart';
import 'admin_voice_notes_screen.dart';
import 'admin_study_planner_screen.dart';
import 'admin_progress_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.onLogout,
  });

  // Dashboard ka current context callback ko milega.
  final Future<void> Function(BuildContext context) onLogout;

  static const Color primary = Color(0xFF7047EB);
  static const Color background = Color(0xFFF7F5FC);

  static const List<Map<String, dynamic>> modules = [
    {
      'title': 'Manage Users',
      'subtitle': 'View and manage student accounts',
      'icon': Icons.people_alt_outlined,
    },
    {
      'title': 'AI Chat History',
      'subtitle': 'View student AI conversations',
      'icon': Icons.chat_bubble_outline,
    },
    {
      'title': 'PDF Summaries',
      'subtitle': 'View uploaded PDF summaries',
      'icon': Icons.picture_as_pdf_outlined,
    },
    {
      'title': 'Student Notes',
      'subtitle': 'View student saved notes',
      'icon': Icons.note_alt_outlined,
    },
    {
      'title': 'Voice Notes',
      'subtitle': 'View student voice notes',
      'icon': Icons.mic_none_outlined,
    },
    {
      'title': 'Study Planner',
      'subtitle': 'Monitor student study tasks',
      'icon': Icons.calendar_month_outlined,
    },
    {
      'title': 'Progress Reports',
      'subtitle': 'Check student learning progress',
      'icon': Icons.analytics_outlined,
    },
  ];

  // LOGOUT CONFIRMATION

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          icon: const Icon(
            Icons.logout_rounded,
            color: primary,
            size: 34,
          ),
          title: const Text(
            'Admin Logout',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to logout from AI StudyMate Admin Panel?',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.black54),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.logout, size: 17),
              label: const Text('Logout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await onLogout(context);
    }
  }

  // OPEN ADMIN MODULE

  void _openModule(BuildContext context, String title) {
    switch (title) {
      case 'Manage Users':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ManageUsersScreen(),
          ),
        );
        break;

      case 'AI Chat History':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminChatHistoryScreen(),
          ),
        );
        break;

      case 'PDF Summaries':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminPdfSummariesScreen(),
          ),
        );
        break;

      case 'Student Notes':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminNotesScreen(),
          ),
        );
        break;

      case 'Voice Notes':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminVoiceNotesScreen(),
          ),
        );
        break;

      case 'Study Planner':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminStudyPlannerScreen(),
          ),
        );
        break;

      case 'Progress Reports':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminProgressScreen(),
          ),
        );
        break;

      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title module will be connected next.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  // DASHBOARD UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'AI StudyMate Admin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // WELCOME BANNER

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      primary,
                      Color(0xFF9675F5),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      color: Colors.white,
                      size: 38,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Welcome, Admin!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Manage AI StudyMate from your admin panel.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              const Text(
                'Admin Management',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF25213A),
                ),
              ),

              const SizedBox(height: 14),

              // ADMIN MODULE CARDS

              ...modules.map((module) {
                final title = module['title'] as String;

                return _AdminModuleCard(
                  title: title,
                  subtitle: module['subtitle'] as String,
                  icon: module['icon'] as IconData,
                  onTap: () {
                    _openModule(context, title);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

// ADMIN MODULE CARD

class _AdminModuleCard extends StatelessWidget {
  const _AdminModuleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFECE8F5),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFFF0EBFF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AdminDashboardScreen.primary,
            size: 25,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(fontSize: 12),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: AdminDashboardScreen.primary,
        ),
        onTap: onTap,
      ),
    );
  }
}
