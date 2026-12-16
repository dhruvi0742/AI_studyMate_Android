
import 'package:flutter/material.dart';

import '../chat/ai_chat_screen.dart';
import '../pdf/pdf_summary_screen.dart';
import '../notes/notes_screen.dart';
import '../planner/study_planner_screen.dart';
import '../voice_notes/voice_notes_screen.dart';
import '../placement/placement_screen.dart';
import '../progress/progress_report_screen.dart';
import '../profile/profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  final Color primaryColor = const Color(0xFF6C35DE);
  final Color backgroundColor = const Color(0xFFF7F5FC);

  void changePage(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  void showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature screen will be added soon.'),
        backgroundColor: primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // FEATURE CARD
  Widget buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // HOME PAGE
  Widget buildHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hello, Student! 👋',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Welcome to AI StudyMate',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your personal AI-powered learning assistant.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Learning Dashboard',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Choose a feature to continue learning.',
            style: TextStyle(color: Colors.grey.shade600),
          ),

          const SizedBox(height: 20),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.05,
            children: [
              buildFeatureCard(
                icon: Icons.smart_toy_outlined,
                title: 'AI Chat',
                subtitle: 'Ask questions with AI',
                color: const Color(0xFF6C35DE),
                onTap: () => changePage(1),
              ),

              buildFeatureCard(
                icon: Icons.picture_as_pdf_outlined,
                title: 'PDF Summary',
                subtitle: 'Summarize study PDFs',
                color: Colors.red,
                onTap: () => changePage(2),
              ),

              buildFeatureCard(
                icon: Icons.note_alt_outlined,
                title: 'My Notes',
                subtitle: 'Create and manage notes',
                color: Colors.orange,
                onTap: () => changePage(3),
              ),

              buildFeatureCard(
                icon: Icons.calendar_month_outlined,
                title: 'Study Planner',
                subtitle: 'Plan your study schedule',
                color: Colors.blue,
                onTap: () => changePage(4),
              ),

              buildFeatureCard(
                icon: Icons.mic_none_outlined,
                title: 'Voice Notes',
                subtitle: 'Record your study notes',
                color: Colors.green,
                onTap: () => changePage(5),
              ),

              buildFeatureCard(
                icon: Icons.work_outline,
                title: 'Placement Prep',
                subtitle: 'Prepare for interviews',
                color: Colors.purple,
                onTap: () => changePage(6),
              ),

              buildFeatureCard(
                icon: Icons.bar_chart_outlined,
                title: 'Progress Report',
                subtitle: 'Track your learning progress',
                color: Colors.teal,
                onTap: () => changePage(7),
              ),

              buildFeatureCard(
                icon: Icons.person_outline,
                title: 'My Profile',
                subtitle: 'Manage your profile',
                color: Colors.pink,
                onTap: () => changePage(8),
              ),
            ],
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }

  // SELECTED SCREEN
  Widget getSelectedPage() {
    switch (selectedIndex) {
      case 0:
        return buildHome();
      case 1:
        return const AIChatScreen();
      case 2:
        return const PdfSummaryScreen();
      case 3:
        return const NotesScreen();
      case 4:
        return const StudyPlannerScreen();
      case 5:
        return const VoiceNotesScreen();
      case 6:
        return const PlacementScreen();
      case 7:
        return const ProgressReportScreen();
      case 8:
        return const ProfileScreen();
      default:
        return buildHome();
    }
  }

  // APP BAR TITLE
  String getPageTitle() {
    switch (selectedIndex) {
      case 0:
        return 'AI StudyMate';
      case 1:
        return 'AI Chat';
      case 2:
        return 'PDF Summary';
      case 3:
        return 'My Notes';
      case 4:
        return 'Study Planner';
      case 5:
        return 'Voice Notes';
      case 6:
        return 'Placement Preparation';
      case 7:
        return 'Progress Report';
      case 8:
        return 'My Profile';
      default:
        return 'AI StudyMate';
    }
  }

  // DRAWER ITEM
  Widget drawerItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      selected: selectedIndex == index,
      selectedColor: primaryColor,
      onTap: () {
        Navigator.pop(context);
        changePage(index);
      },
    );
  }

  // BOTTOM NAVIGATION ITEM
  Widget _buildBottomItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final bool isSelected = selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => changePage(index),
        child: SizedBox(
          height: 75,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? primaryColor : Colors.grey,
                size: 20,
              ),
              const SizedBox(height: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected ? primaryColor : Colors.grey,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              if (isSelected)
                Container(
                  height: 3,
                  width: 20,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      // APP BAR
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          getPageTitle(),
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Colors.black87,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () => showComingSoon('Notifications'),
          ),
        ],
      ),

      // DRAWER
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: primaryColor),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(
                  Icons.person,
                  color: Color(0xFF6C35DE),
                  size: 35,
                ),
              ),
              accountName: const Text('Student'),
              accountEmail: const Text('Welcome to AI StudyMate'),
            ),

            drawerItem(
              icon: Icons.home_outlined,
              title: 'Home',
              index: 0,
            ),
            drawerItem(
              icon: Icons.smart_toy_outlined,
              title: 'AI Chat',
              index: 1,
            ),
            drawerItem(
              icon: Icons.picture_as_pdf_outlined,
              title: 'PDF Summary',
              index: 2,
            ),
            drawerItem(
              icon: Icons.note_alt_outlined,
              title: 'My Notes',
              index: 3,
            ),
            drawerItem(
              icon: Icons.calendar_month_outlined,
              title: 'Study Planner',
              index: 4,
            ),

            const Divider(),

            drawerItem(
              icon: Icons.mic_none_outlined,
              title: 'Voice Notes',
              index: 5,
            ),
            drawerItem(
              icon: Icons.work_outline,
              title: 'Placement Prep',
              index: 6,
            ),
            drawerItem(
              icon: Icons.bar_chart_outlined,
              title: 'Progress Report',
              index: 7,
            ),
            drawerItem(
              icon: Icons.person_outline,
              title: 'My Profile',
              index: 8,
            ),

            const Spacer(),
            const Divider(),

            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);

                showDialog(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text(
                      'Are you sure you want to logout?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(dialogContext);

                          await FirebaseAuth.instance.signOut();

                          if (!context.mounted) return;

                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/',
                            (route) => false,
                          );
                        },
                        child: const Text(
                          'Logout',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 15),
          ],
        ),
      ),

      // BODY
      body: getSelectedPage(),

      // BOTTOM NAVIGATION - 9 ITEMS
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 75,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              _buildBottomItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                index: 0,
              ),
              _buildBottomItem(
                icon: Icons.smart_toy_outlined,
                activeIcon: Icons.smart_toy,
                label: 'Chat',
                index: 1,
              ),
              _buildBottomItem(
                icon: Icons.picture_as_pdf_outlined,
                activeIcon: Icons.picture_as_pdf,
                label: 'PDF',
                index: 2,
              ),
              _buildBottomItem(
                icon: Icons.note_alt_outlined,
                activeIcon: Icons.note_alt,
                label: 'Notes',
                index: 3,
              ),
              _buildBottomItem(
                icon: Icons.calendar_month_outlined,
                activeIcon: Icons.calendar_month,
                label: 'Planner',
                index: 4,
              ),
              _buildBottomItem(
                icon: Icons.mic_none_outlined,
                activeIcon: Icons.mic,
                label: 'Voice',
                index: 5,
              ),
              _buildBottomItem(
                icon: Icons.work_outline,
                activeIcon: Icons.work,
                label: 'Jobs',
                index: 6,
              ),
              _buildBottomItem(
                icon: Icons.bar_chart_outlined,
                activeIcon: Icons.bar_chart,
                label: 'Progress',
                index: 7,
              ),
              _buildBottomItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'Profile',
                index: 8,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
