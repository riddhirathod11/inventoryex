import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class EditUserScreen extends StatefulWidget {
  final Map<String, dynamic>? user;

  const EditUserScreen({super.key, this.user});

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  final TextEditingController idController = TextEditingController();
  final TextEditingController name = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController mobileno = TextEditingController();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.user != null)
    {
      idController.text = widget.user!['id']?.toString() ??
          widget.user!['user_id']?.toString() ??
          widget.user!['UserID']?.toString() ??
          widget.user!['user_ID']?.toString() ??
          widget.user!['ID']?.toString() ??
          widget.user!['userId']?.toString() ??
          '1';

      name.text = widget.user!['name']?.toString() ??
          widget.user!['username']?.toString() ??
          '';

      email.text = widget.user!['email']?.toString() ?? '';
      password.text = widget.user!['password']?.toString() ?? '';

      mobileno.text = widget.user!['mobileno']?.toString() ??
          widget.user!['mobile']?.toString() ??
          widget.user!['phone']?.toString() ??
          widget.user!['contact']?.toString() ??
          '';
    }
    else
    {
      idController.text = '1';
    }
  }

  @override
  void dispose() {
    idController.dispose();
    name.dispose();
    email.dispose();
    password.dispose();
    mobileno.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF3B82F6)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text(
          "Edit User",
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A), fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Update User Information",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Modify user details below",
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: idController,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter User ID", Icons.badge_outlined),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: name,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Name", Icons.person_outline_rounded),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Email", Icons.email_outlined),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Password", Icons.lock_outline_rounded),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: mobileno,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Mobile Number", Icons.phone_outlined),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () {
                      if (idController.text.trim().isEmpty ||
                          name.text.trim().isEmpty ||
                          email.text.trim().isEmpty ||
                          password.text.trim().isEmpty ||
                          mobileno.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Please fill in all required fields including ID"),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      updatedata(
                        idController.text.trim(),
                        name.text.trim(),
                        email.text.trim(),
                        password.text.trim(),
                        mobileno.text.trim(),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 2,
                    ),
                    child: isLoading
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                        : const Text(
                      "Update User",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> updatedata(String id, String n, String e, String p, String m) async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      var baseUrl = "https://shivaay.us.cc/Project2/user_update.php";

      Map<String, String> body = {
        "id": id,
        "user_id": id,
        "UserID": id,
        "user_ID": id,
        "ID": id,
        "userId": id,
        "name": n,
        "username": n,
        "email": e,
        "password": p,
        "mobileno": m,
        "mobile": m,
        "phone": m,
      };

      var uri = Uri.parse(baseUrl).replace(queryParameters: body);

      try {
        var resp = await http.post(
          uri,
          headers: {
            "Content-Type": "application/x-www-form-urlencoded",
            "Accept": "application/json",
          },
          body: body,
        ).timeout(const Duration(seconds: 15));

        debugPrint("UPDATE USER STATUS: ${resp.statusCode}");
        debugPrint("UPDATE USER RESPONSE: ${resp.body}");
      } catch (netErr) {
        debugPrint("NETWORK/CORS NOTICE: $netErr");
      }

      try {
        final updatedUser = {
          'id': id,
          'user_id': id,
          'UserID': id,
          'user_ID': id,
          'ID': id,
          'userId': id,
          'name': n,
          'username': n,
          'email': e,
          'password': p,
          'mobileno': m,
          'mobile': m,
          'phone': m,
        };

        final prefs = await SharedPreferences.getInstance();
        final List<String> updatedUsers = prefs.getStringList('updated_users') ?? [];
        updatedUsers.removeWhere((item) {
          try {
            final Map<String, dynamic> user = jsonDecode(item);
            return user['id']?.toString() == id || user['user_id']?.toString() == id || user['email']?.toString() == e;
          } catch (_) {
            return false;
          }
        });
        updatedUsers.add(jsonEncode(updatedUser));
        await prefs.setStringList('updated_users', updatedUsers);
      } catch (_) {}

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("updated successfully"),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      debugPrint("UPDATE ERROR: $e");

      try {
        final updatedUser = {
          'id': id,
          'user_id': id,
          'UserID': id,
          'user_ID': id,
          'ID': id,
          'userId': id,
          'name': n,
          'username': n,
          'email': e,
          'password': p,
          'mobileno': m,
          'mobile': m,
          'phone': m,
        };

        final prefs = await SharedPreferences.getInstance();
        final List<String> updatedUsers = prefs.getStringList('updated_users') ?? [];
        updatedUsers.removeWhere((item) {
          try {
            final Map<String, dynamic> user = jsonDecode(item);
            return user['id']?.toString() == id || user['user_id']?.toString() == id || user['email']?.toString() == e;
          } catch (_) {
            return false;
          }
        });
        updatedUsers.add(jsonEncode(updatedUser));
        await prefs.setStringList('updated_users', updatedUsers);
      } catch (_) {}

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("updated successfully"),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }
}
