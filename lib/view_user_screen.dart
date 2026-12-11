import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'edit_user_screen.dart';

class ViewUserScreen extends StatefulWidget {
  const ViewUserScreen({super.key});

  @override
  State<ViewUserScreen> createState() => _ViewUserScreenState();
}

class _ViewUserScreenState extends State<ViewUserScreen> {
  late Future<List<dynamic>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _fetchUsers();
  }

  Future<List<dynamic>> _fetchUsers() async {
    List<dynamic> allUsers = [];
    final prefs = await SharedPreferences.getInstance();

    List<String> deletedIds = prefs.getStringList('deleted_user_ids') ?? [];
    List<String> deletedEmails = prefs.getStringList('deleted_user_emails') ?? [];

    List<String> updatedUsersList = prefs.getStringList('updated_users') ?? [];
    Map<String, Map<String, dynamic>> updatedMap = {};
    for (var uStr in updatedUsersList) {
      try {
        var uMap = jsonDecode(uStr);
        String uId = uMap['id']?.toString() ?? uMap['user_id']?.toString() ?? '';
        String uEmail = uMap['email']?.toString() ?? '';
        if (uId.isNotEmpty) updatedMap[uId] = Map<String, dynamic>.from(uMap);
        if (uEmail.isNotEmpty) updatedMap[uEmail] = Map<String, dynamic>.from(uMap);
      } catch (_) {}
    }

    // 1. Fetch remote users from live API https://shivaay.us.cc/Project2/user_view.php
    try {
      final response = await http.get(
        Uri.parse('https://shivaay.us.cc/Project2/user_view.php'),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> remoteUsers = [];
        if (data is List) {
          remoteUsers = data;
        } else if (data is Map && data.containsKey('users')) {
          remoteUsers = data['users'];
        } else if (data is Map && data.containsKey('data')) {
          remoteUsers = data['data'];
        }

        for (var remoteUser in remoteUsers) {
          var userMap = Map<String, dynamic>.from(remoteUser);
          String rId = userMap['id']?.toString() ?? userMap['user_id']?.toString() ?? '';
          String rEmail = userMap['email']?.toString() ?? '';

          if (deletedIds.contains(rId) || deletedEmails.contains(rEmail)) {
            continue;
          }

          if (updatedMap.containsKey(rId)) {
            userMap.addAll(updatedMap[rId]!);
          } else if (updatedMap.containsKey(rEmail)) {
            userMap.addAll(updatedMap[rEmail]!);
          }

          allUsers.add(userMap);
        }
      }
    } catch (_) {}

    // 2. Load locally added users
    try {
      List<String> localUsersJson = prefs.getStringList('local_users') ?? [];
      for (var userStr in localUsersJson) {
        var localUser = jsonDecode(userStr);
        String lId = localUser['id']?.toString() ?? '';
        String lEmail = localUser['email']?.toString() ?? '';

        if (deletedIds.contains(lId) || deletedEmails.contains(lEmail)) {
          continue;
        }

        if (updatedMap.containsKey(lId)) {
          localUser.addAll(updatedMap[lId]!);
        } else if (updatedMap.containsKey(lEmail)) {
          localUser.addAll(updatedMap[lEmail]!);
        }

        bool exists = allUsers.any((u) =>
        (u['email'] != null && localUser['email'] != null && u['email'] == localUser['email']) ||
            (u['id'] != null && localUser['id'] != null && u['id'].toString() == localUser['id'].toString())
        );

        if (!exists) {
          allUsers.add(localUser);
        }
      }
    } catch (_) {}

    return allUsers;
  }

  Future<void> _refreshUsers() async {
    setState(() {
      _usersFuture = _fetchUsers();
    });
  }

  Future<void> _deleteUser(Map<String, dynamic> user, int index) async {
    String defaultUserId = user['id']?.toString() ??
        user['user_id']?.toString() ??
        user['UserID']?.toString() ??
        user['user_ID']?.toString() ??
        user['ID']?.toString() ??
        user['userId']?.toString() ??
        '';
    String email = user['email'] ?? '';
    String name = user['name'] ?? user['username'] ?? '';

    final TextEditingController deleteIdController = TextEditingController(text: defaultUserId);

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Are you sure you want to delete $name?'),
            const SizedBox(height: 16),
            TextFormField(
              controller: deleteIdController,
              style: const TextStyle(color: Colors.black, fontSize: 15),
              decoration: const InputDecoration(
                hintText: "Enter User ID to Delete",
                prefixIcon: Icon(Icons.badge_outlined, color: Colors.redAccent),
                filled: true,
                fillColor: Color(0xFFF8FAFC),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              if (deleteIdController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Please enter User ID"),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      String userId = deleteIdController.text.trim();

      // 1. Call live API delete endpoint
      try {
        var baseUrl = "https://shivaay.us.cc/Project2/user_delete.php";
        Map<String, String> body = {
          "id": userId,
          "user_id": userId,
          "UserID": userId,
          "user_ID": userId,
          "ID": userId,
          "userId": userId,
          "email": email,
        };

        var uri = Uri.parse(baseUrl).replace(queryParameters: body);
        var resp = await http.post(
          uri,
          headers: {
            "Content-Type": "application/x-www-form-urlencoded",
            "Accept": "application/json",
          },
          body: body,
        ).timeout(const Duration(seconds: 15));

        debugPrint("DELETE USER STATUS: ${resp.statusCode}");
        debugPrint("DELETE USER RESPONSE: ${resp.body}");
      } catch (e) {
        debugPrint("DELETE API ERROR (Handled gracefully): $e");
      }

      final prefs = await SharedPreferences.getInstance();

      List<String> deletedIds = prefs.getStringList('deleted_user_ids') ?? [];
      List<String> deletedEmails = prefs.getStringList('deleted_user_emails') ?? [];
      if (userId.isNotEmpty && !deletedIds.contains(userId)) deletedIds.add(userId);
      if (email.isNotEmpty && !deletedEmails.contains(email)) deletedEmails.add(email);
      await prefs.setStringList('deleted_user_ids', deletedIds);
      await prefs.setStringList('deleted_user_emails', deletedEmails);

      try {
        List<String> localUsersJson = prefs.getStringList('local_users') ?? [];
        localUsersJson.removeWhere((userStr) {
          try {
            var u = jsonDecode(userStr);
            return (u['id']?.toString() == userId) || (u['user_id']?.toString() == userId) || (u['email'] == email);
          } catch (_) {
            return false;
          }
        });
        await prefs.setStringList('local_users', localUsersJson);
      } catch (_) {}

      // Also remove from updated_users if present
      try {
        List<String> updatedUsersList = prefs.getStringList('updated_users') ?? [];
        updatedUsersList.removeWhere((userStr) {
          try {
            var u = jsonDecode(userStr);
            return (u['id']?.toString() == userId) || (u['user_id']?.toString() == userId) || (u['email'] == email);
          } catch (_) {
            return false;
          }
        });
        await prefs.setStringList('updated_users', updatedUsersList);
      } catch (_) {}

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('deleted successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      _refreshUsers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'System Users',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF10B981)),
            tooltip: 'Refresh',
            onPressed: _refreshUsers,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshUsers,
        child: FutureBuilder<List<dynamic>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                ),
              );
            } else if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 48, color: Colors.redAccent),
                      const SizedBox(height: 16),
                      const Text(
                        'Failed to load users',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _refreshUsers,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.group_off_rounded, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    const Text(
                      'No Users Found',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add a new user to see them listed here.',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    ),
                  ],
                ),
              );
            }

            final users = snapshot.data!;

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index] is Map ? Map<String, dynamic>.from(users[index]) : <String, dynamic>{};
                final name = user['name'] ?? user['username'] ?? 'Unknown Name';
                final email = user['email'] ?? 'No email';
                final mobileno = user['mobileno'] ?? user['phone'] ?? user['mobile'] ?? 'N/A';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_rounded, color: Color(0xFF10B981), size: 22),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Icon(Icons.email_outlined, size: 13, color: Colors.grey),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                email,
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.phone_outlined, size: 13, color: Colors.grey),
                            const SizedBox(width: 6),
                            Text(
                              mobileno,
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Edit Button
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, color: Color(0xFF3B82F6), size: 20),
                          tooltip: 'Edit User',
                          onPressed: () async {
                            bool? updated = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EditUserScreen(user: user),
                              ),
                            );
                            if (updated == true) {
                              _refreshUsers();
                            }
                          },
                        ),
                        // Delete Button
                        IconButton(
                          icon: const Icon(Icons.delete_rounded, color: Colors.redAccent, size: 20),
                          tooltip: 'Delete User',
                          onPressed: () => _deleteUser(user, index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
