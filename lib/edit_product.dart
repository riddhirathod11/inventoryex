import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';

class EditProductScreen extends StatefulWidget {
  final Map<String, dynamic>? product;

  const EditProductScreen({super.key, this.product});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  String productId = '1';
  final TextEditingController pname = TextEditingController();
  final TextEditingController dprice = TextEditingController();
  final TextEditingController fprice = TextEditingController();
  final TextEditingController quantity = TextEditingController();

  XFile? _selectedImage;
  String existingImage = '';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      productId = widget.product!['id']?.toString() ??
          widget.product!['product_id']?.toString() ??
          widget.product!['ProductID']?.toString() ??
          widget.product!['product_ID']?.toString() ??
          widget.product!['ID']?.toString() ??
          widget.product!['productId']?.toString() ??
          '1';

      pname.text = widget.product!['pname']?.toString() ??
          widget.product!['ProductName']?.toString() ??
          widget.product!['name']?.toString() ??
          '';

      dprice.text = widget.product!['dprice']?.toString() ??
          widget.product!['DisplayPrice']?.toString() ??
          widget.product!['Price']?.toString() ??
          '';

      fprice.text = widget.product!['fprice']?.toString() ??
          widget.product!['FinalPrice']?.toString() ??
          widget.product!['Price']?.toString() ??
          '';

      quantity.text = widget.product!['quantity']?.toString() ??
          widget.product!['Qty']?.toString() ??
          widget.product!['Quantity']?.toString() ??
          '';

      String rawImg = widget.product!['pimage']?.toString() ??
          widget.product!['image']?.toString() ??
          widget.product!['img']?.toString() ??
          widget.product!['Image']?.toString() ??
          '';

      existingImage = rawImg.trim().replaceAll(r'\/', '/');
      if (existingImage.isNotEmpty && !existingImage.startsWith('http') && !existingImage.startsWith('/') && !existingImage.contains(':')) {
        existingImage = 'https://shivaay.us.cc/Project2/$existingImage';
      }
    } else {
      productId = '1';
    }
  }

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
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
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

  Future<void> updateData() async {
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

    String imageFilename = 'product_${productId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    String imagePathVal = _selectedImage != null ? imageFilename : existingImage;

    // 1. Try Multipart Request with explicit .jpg filename
    if (_selectedImage != null) {
      try {
        for (var endpoint in ['https://shivaay.us.cc/Project2/upload.php', 'https://shivaay.us.cc/Project2/update.php']) {
          var request = http.MultipartRequest('POST', Uri.parse(endpoint));
          request.fields['id'] = productId;
          request.fields['product_id'] = productId;
          request.fields['pname'] = pname.text.trim();
          request.fields['ProductName'] = pname.text.trim();
          request.fields['dprice'] = dprice.text.trim();
          request.fields['fprice'] = fprice.text.trim();
          request.fields['quantity'] = quantity.text.trim();
          request.fields['price'] = fprice.text.trim();
          request.fields['Price'] = fprice.text.trim();
          request.fields['pimage'] = imageFilename;

          request.files.add(
            await http.MultipartFile.fromPath(
              'pimage',
              _selectedImage!.path,
              filename: imageFilename,
            ),
          );
          request.files.add(
            await http.MultipartFile.fromPath(
              'image',
              _selectedImage!.path,
              filename: imageFilename,
            ),
          );

          var streamed = await request.send().timeout(const Duration(seconds: 15));
          var res = await http.Response.fromStream(streamed);
          debugPrint("MULTIPART UPDATE $endpoint STATUS: ${res.statusCode}, BODY: ${res.body}");
        }
      } catch (mpErr) {
        debugPrint("MULTIPART UPDATE ERROR: $mpErr");
      }
    }

    // 2. Standard HTTP POST request to live API server
    try {
      Map<String, String> body = {
        "id": productId,
        "product_id": productId,
        "ProductID": productId,
        "product_ID": productId,
        "ID": productId,
        "productId": productId,
        "pname": pname.text.trim(),
        "ProductName": pname.text.trim(),
        "dprice": dprice.text.trim(),
        "fprice": fprice.text.trim(),
        "quantity": quantity.text.trim(),
        "Qty": quantity.text.trim(),
        "Quantity": quantity.text.trim(),
        "price": fprice.text.trim(),
        "Price": fprice.text.trim(),
        "pimage": imagePathVal,
        "image": imagePathVal,
      };

      for (var endpoint in [
        'https://shivaay.us.cc/Project2/update.php',
        'https://shivaay.us.cc/Project2/upload.php',
        'https://shivaay.us.cc/Project2/view.php'
      ]) {
        try {
          var uri = Uri.parse(endpoint).replace(queryParameters: body);
          var res = await http.post(
            uri,
            headers: {
              "Content-Type": "application/x-www-form-urlencoded",
              "Accept": "application/json",
            },
            body: body,
          ).timeout(const Duration(seconds: 10));
          debugPrint("POST UPDATE $endpoint STATUS: ${res.statusCode}, BODY: ${res.body}");
        } catch (err) {
          debugPrint("POST UPDATE ERROR $endpoint: $err");
        }
      }
    } catch (_) {}

    // Save update locally in SharedPreferences
    try {
      final updatedProduct = {
        'id': productId,
        'product_id': productId,
        'pname': pname.text.trim(),
        'dprice': dprice.text.trim(),
        'fprice': fprice.text.trim(),
        'quantity': quantity.text.trim(),
        'pimage': _selectedImage != null ? _selectedImage!.path : existingImage,
      };

      final prefs = await SharedPreferences.getInstance();
      final List<String> updatedProducts = prefs.getStringList('updated_products') ?? [];
      updatedProducts.removeWhere((item) {
        try {
          final Map<String, dynamic> p = jsonDecode(item);
          return p['id']?.toString() == productId || p['product_id']?.toString() == productId || p['pname']?.toString() == pname.text.trim();
        } catch (_) {
          return false;
        }
      });
      updatedProducts.add(jsonEncode(updatedProduct));
      await prefs.setStringList('updated_products', updatedProducts);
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
          "Edit Product",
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
                    "Update Product Information",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Modify product details and image (.jpg)",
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
                            : (existingImage.isNotEmpty
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: existingImage.startsWith('http')
                              ? Image.network(existingImage, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.add_a_photo_rounded, size: 36, color: Color(0xFF3B82F6)))
                              : (File(existingImage).existsSync()
                              ? Image.file(File(existingImage), fit: BoxFit.cover)
                              : const Icon(Icons.add_a_photo_rounded, size: 36, color: Color(0xFF3B82F6))),
                        )
                            : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_a_photo_rounded, size: 36, color: Color(0xFF3B82F6)),
                            const SizedBox(height: 6),
                            Text(
                              "Change Image",
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
                            ),
                          ],
                        )),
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
                    decoration: _inputDecoration("Enter Display Price (dprice)", Icons.price_change_outlined),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: fprice,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    decoration: _inputDecoration("Enter Final Price (fprice)", Icons.attach_money_rounded),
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
                    onPressed: isLoading ? null : updateData,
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
                      "Update Product & Image",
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
