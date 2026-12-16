import 'dart:async';

import 'package:flutter/material.dart';

import '../services/admin_user_service.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() =>
      _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  static const Color primary = Color(0xFF7047EB);
  static const Color background = Color(0xFFF7F5FC);

  final AdminUserService _service = AdminUserService();
  final TextEditingController _searchController =
      TextEditingController();

  Timer? _searchTimer;

  List<Map<String, dynamic>> _users = [];

  Map<String, dynamic> _stats = {};

  bool _loading = true;
  String? _error;

  int _page = 1;
  int _totalPages = 1;

  String _role = 'All Roles';
  String _status = 'All Status';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _service.getUsers(
        page: _page,
        limit: 10,
        search: _searchController.text.trim(),
        role: _role,
        status: _status,
      );

      if (!mounted) return;

      final rawUsers = result['users'] as List? ?? [];

      final pagination =
          Map<String, dynamic>.from(
        result['pagination'] ?? {},
      );

      setState(() {
        _users = rawUsers
            .map(
              (item) => Map<String, dynamic>.from(item),
            )
            .toList();

        _stats = Map<String, dynamic>.from(
          result['stats'] ?? {},
        );

        _page = pagination['page'] ?? 1;
        _totalPages = pagination['pages'] ?? 1;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();

    _searchTimer = Timer(
      const Duration(milliseconds: 500),
      () {
        if (!mounted) return;

        setState(() {
          _page = 1;
        });

        _loadUsers();
      },
    );
  }

  Future<void> _changeUserStatus(
    Map<String, dynamic> user,
    bool newStatus,
  ) async {
    final name = user['name']?.toString() ?? 'Student';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            newStatus ? 'Activate Account?' : 'Deactivate Account?',
          ),
          content: Text(
            newStatus
                ? 'Do you want to activate $name account?'
                : 'Do you want to deactivate $name account?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.updateUserStatus(
        userId: user['_id'].toString(),
        isActive: newStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$name account ${newStatus ? 'activated' : 'deactivated'} successfully.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await _loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFECE8F5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 155,
          child: DropdownButtonFormField<String>(
            value: _role,
            decoration: InputDecoration(
              labelText: 'Role',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'All Roles',
                child: Text('All Roles'),
              ),
              DropdownMenuItem(
                value: 'Student',
                child: Text('Student'),
              ),
              DropdownMenuItem(
                value: 'Admin',
                child: Text('Admin'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _role = value;
                _page = 1;
              });

              _loadUsers();
            },
          ),
        ),
        SizedBox(
          width: 155,
          child: DropdownButtonFormField<String>(
            value: _status,
            decoration: InputDecoration(
              labelText: 'Status',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'All Status',
                child: Text('All Status'),
              ),
              DropdownMenuItem(
                value: 'Active',
                child: Text('Active'),
              ),
              DropdownMenuItem(
                value: 'Inactive',
                child: Text('Inactive'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _status = value;
                _page = 1;
              });

              _loadUsers();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final name = user['name']?.toString() ?? 'Student';
    final email = user['email']?.toString() ?? 'No email';
    final role = user['role']?.toString() ?? 'Student';
    final provider = user['provider']?.toString() ?? 'unknown';
    final isActive = user['isActive'] == true;

    final photoURL = user['photoURL']?.toString() ?? '';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(
          color: Color(0xFFECE8F5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFFF0EBFF),
              backgroundImage: photoURL.isNotEmpty
                  ? NetworkImage(photoURL)
                  : null,
              child: photoURL.isEmpty
                  ? const Icon(
                      Icons.person,
                      color: primary,
                    )
                  : null,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: [
                      _tag(role, primary),
                      _tag(provider, Colors.blueGrey),
                      _tag(
                        isActive ? 'Active' : 'Inactive',
                        isActive ? Colors.green : Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (role.toLowerCase() != 'admin')
              Switch(
                value: isActive,
                activeThumbColor: primary,
                onChanged: (value) {
                  _changeUserStatus(user, value);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPagination() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: _page > 1
              ? () {
                  setState(() => _page--);
                  _loadUsers();
                }
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          'Page $_page of $_totalPages',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        IconButton(
          onPressed: _page < _totalPages
              ? () {
                  setState(() => _page++);
                  _loadUsers();
                }
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Manage Users',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadUsers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: primary,
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: _loadUsers,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadUsers,
                  color: primary,
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      const Text(
                        'User Overview',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _statCard(
                            'Total Users',
                            '${_stats['totalUsers'] ?? 0}',
                            Icons.people,
                            primary,
                          ),
                          _statCard(
                            'Active Users',
                            '${_stats['activeUsers'] ?? 0}',
                            Icons.check_circle_outline,
                            Colors.green,
                          ),
                          _statCard(
                            'Inactive Users',
                            '${_stats['inactiveUsers'] ?? 0}',
                            Icons.block,
                            Colors.red,
                          ),
                          _statCard(
                            'Admin Users',
                            '${_stats['adminUsers'] ?? 0}',
                            Icons.admin_panel_settings,
                            Colors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),
                      const Text(
                        'All Accounts',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Search name, email or provider...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: primary,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () {
                              _searchTimer?.cancel();
                              _searchController.clear();
                              setState(() => _page = 1);
                              _loadUsers();
                            },
                            icon: const Icon(Icons.clear),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      _buildFilters(),
                      const SizedBox(height: 20),
                      if (_users.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: Text(
                              'No users found.',
                              style: TextStyle(
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        )
                      else
                        ..._users.map(_buildUserCard),
                      if (_users.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildPagination(),
                      ],
                    ],
                  ),
                ),
    );
  }
}
