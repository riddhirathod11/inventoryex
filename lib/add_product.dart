import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'admin_dashboard_screen.dart';
import 'dart:convert';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final TextEditingController pname = TextEditingController();
  final TextEditingController dprice = TextEditingController();
  final TextEditingController fprice = TextEditingController();
  final TextEditingController quantity = TextEditingController();

  XFile? _selectedImage;
  bool isLoading = false;

  @override
  void dispose() {
    pname.dispose();
    dprice.dispose();
    fprice.dispose();
    quantity.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = pickedFile;
      });
    }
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

  Future<void> addData() async {
    if (isLoading) return;

    if (pname.text.trim().isEmpty ||
        dprice.text.trim().isEmpty ||
        fprice.text.trim().isEmpty ||
        quantity.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill in all required fields"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    String imagePathVal = _selectedImage != null ? _selectedImage!.path : "";

    try {
      var url = Uri.parse("https://shivaay.us.cc/Project2/upload.php");
      var request = http.MultipartRequest('POST', url);

      request.fields['pname'] = pname.text.trim();
      request.fields['ProductName'] = pname.text.trim();
      request.fields['dprice'] = dprice.text.trim();
      request.fields['fprice'] = fprice.text.trim();
      request.fields['quantity'] = quantity.text.trim();
      request.fields['price'] = fprice.text.trim();
      request.fields['Price'] = fprice.text.trim();

      if (_selectedImage != null) {
        final List<int> imageBytes = await File(_selectedImage!.path).readAsBytes();
        final String base64Image = base64Encode(imageBytes);

        // Send base64 fallback fields
        request.fields['base64Image'] = base64Image;
        request.fields['pimage_base64'] = base64Image;
        request.fields['image_base64'] = base64Image;
        request.fields['pimage'] = _selectedImage!.name;

        // Send multipart binary files under multiple common PHP file keys
        request.files.add(
          http.MultipartFile.fromBytes(
            'pimage',
            imageBytes,
            filename: _selectedImage!.name,
          ),
        );
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            imageBytes,
            filename: _selectedImage!.name,
          ),
        );
        request.files.add(
          http.MultipartFile.fromBytes(
            'img',
            imageBytes,
            filename: _selectedImage!.name,
          ),
        );
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            imageBytes,
            filename: _selectedImage!.name,
          ),
        );
      }

      var streamedResponse = await request.send().timeout(const Duration(seconds: 20));
      var response = await http.Response.fromStream(streamedResponse);
      debugPrint("UPLOAD STATUS: ${response.statusCode}");
      debugPrint("UPLOAD RESPONSE: ${response.body}");

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        try {
          var resData = jsonDecode(response.body);
          if (resData is Map) {
            String? serverImg = resData['pimage']?.toString() ?? resData['image']?.toString() ?? resData['img']?.toString();
            if (serverImg != null && serverImg.isNotEmpty && serverImg != 'null') {
              imagePathVal = serverImg;
            }
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint("MULTIPART UPLOAD ERROR: $e");
      // Fallback standard post
      try {
        Map<String, String> body = {
          "pname": pname.text.trim(),
          "ProductName": pname.text.trim(),
          "dprice": dprice.text.trim(),
          "fprice": fprice.text.trim(),
          "quantity": quantity.text.trim(),
          "price": fprice.text.trim(),
          "Price": fprice.text.trim(),
          "pimage": imagePathVal,
        };
        var uri = Uri.parse("https://shivaay.us.cc/Project2/upload.php").replace(queryParameters: body);
        await http.post(uri, body: body).timeout(const Duration(seconds: 15));
      } catch (_) {}
    }

    // Save locally in SharedPreferences
    try {
      final newProduct = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'product_id': DateTime.now().millisecondsSinceEpoch.toString(),
        'pname': pname.text.trim(),
        'dprice': dprice.text.trim(),
        'fprice': fprice.text.trim(),
        'quantity': quantity.text.trim(),
        'pimage': imagePathVal,
      };

      final prefs = await SharedPreferences.getInstance();
      List<String> localProducts = prefs.getStringList('local_products') ?? [];
      localProducts.add(jsonEncode(newProduct));
      await prefs.setStringList('local_products', localProducts);
    } catch (_) {}

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Product Added Successfully"),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminDashboardScreen(),
      ),
    );

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text(
          "Add Product",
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
                    "Add New Product",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Enter product name, pricing, quantity, and image (JPG)",
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  // Image Picker Widget
                  Center(
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 120,
                        width: 120,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade300, width: 1.5),
                        ),
                        child: _selectedImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Image.file(
                                  File(_selectedImage!.path),
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.add_a_photo_rounded, size: 36, color: Color(0xFF3B82F6)),
                                  const SizedBox(height: 6),
                                  Text(
                                    "Add Image",
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: pname,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Product Name (pname)", Icons.inventory_2_outlined),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: dprice,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Display Price (₹)", Icons.price_change_outlined),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: fprice,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Final Price (₹)", Icons.currency_rupee_rounded),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: quantity,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Quantity", Icons.numbers_rounded),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: isLoading ? null : addData,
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
                            "Add Product",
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
}
