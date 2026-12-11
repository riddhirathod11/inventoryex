import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'edit_product.dart';

class ViewProductScreen extends StatefulWidget {
  const ViewProductScreen({super.key});

  @override
  State<ViewProductScreen> createState() => _ViewProductScreenState();
}

class _ViewProductScreenState extends State<ViewProductScreen> {
  late Future<List<dynamic>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = _fetchProducts();
  }

  Future<List<dynamic>> _fetchProducts() async {
    List<dynamic> allProducts = [];
    final prefs = await SharedPreferences.getInstance();

    List<String> deletedIds = prefs.getStringList('deleted_product_ids') ?? [];
    List<String> deletedNames = prefs.getStringList('deleted_product_names') ?? [];

    List<String> updatedProductsList = prefs.getStringList('updated_products') ?? [];
    Map<String, Map<String, dynamic>> updatedMap = {};
    for (var pStr in updatedProductsList) {
      try {
        var pMap = jsonDecode(pStr);
        String pId = pMap['id']?.toString() ?? pMap['product_id']?.toString() ?? '';
        String pName = pMap['pname']?.toString() ?? pMap['ProductName']?.toString() ?? '';
        if (pId.isNotEmpty) updatedMap[pId] = Map<String, dynamic>.from(pMap);
        if (pName.isNotEmpty) updatedMap[pName] = Map<String, dynamic>.from(pMap);
      } catch (_) {}
    }

    // 1. Fetch remote products from server side
    List<String> serverEndpoints = [
      'https://shivaay.us.cc/Project2/product_view.php',
      'https://shivaay.us.cc/Project2/view.php',
      'https://shivaay.us.cc/Project2/view_product.php',
    ];

    for (var endpoint in serverEndpoints) {
      try {
        final response = await http.get(
          Uri.parse(endpoint),
        ).timeout(const Duration(seconds: 15));

        if (response.statusCode == 200 && response.body.isNotEmpty) {
          String rawBody = response.body.trim();
          int startIdx = rawBody.indexOf(RegExp(r'[\[{]'));
          int endIdx = rawBody.lastIndexOf(RegExp(r'[\]}]'));
          if (startIdx != -1 && endIdx != -1 && endIdx >= startIdx) {
            rawBody = rawBody.substring(startIdx, endIdx + 1);
          }

          final data = jsonDecode(rawBody);
          List<dynamic> remoteProducts = [];
          if (data is List) {
            remoteProducts = data;
          } else if (data is Map) {
            if (data.containsKey('products') && data['products'] is List) {
              remoteProducts = data['products'];
            } else if (data.containsKey('data') && data['data'] is List) {
              remoteProducts = data['data'];
            } else if (data.containsKey('result') && data['result'] is List) {
              remoteProducts = data['result'];
            } else if (data.containsKey('items') && data['items'] is List) {
              remoteProducts = data['items'];
            } else if (data.containsKey('product') && data['product'] is List) {
              remoteProducts = data['product'];
            } else {
              remoteProducts = [data];
            }
          }

          for (var remoteProduct in remoteProducts) {
            if (remoteProduct is! Map) continue;
            var prodMap = Map<String, dynamic>.from(remoteProduct);
            String rId = prodMap['id']?.toString() ?? prodMap['product_id']?.toString() ?? '';
            String rName = prodMap['pname']?.toString() ?? prodMap['ProductName']?.toString() ?? '';

            if (deletedIds.contains(rId) || deletedNames.contains(rName)) {
              continue;
            }

            if (updatedMap.containsKey(rId)) {
              prodMap.addAll(updatedMap[rId]!);
            } else if (updatedMap.containsKey(rName)) {
              prodMap.addAll(updatedMap[rName]!);
            }

            bool exists = allProducts.any((p) =>
              (rId.isNotEmpty && (p['id']?.toString() == rId || p['product_id']?.toString() == rId)) ||
              (rName.isNotEmpty && (p['pname']?.toString() == rName || p['ProductName']?.toString() == rName))
            );

            if (!exists) {
              allProducts.add(prodMap);
            }
          }
        }
      } catch (e) {
        debugPrint("FETCH REMOTE PRODUCTS ERROR $endpoint: $e");
      }
    }

    // 2. Load locally added products
    try {
      List<String> localProductsJson = prefs.getStringList('local_products') ?? [];
      for (var productStr in localProductsJson) {
        var localProd = jsonDecode(productStr);
        String lId = localProd['id']?.toString() ?? localProd['product_id']?.toString() ?? '';
        String lName = localProd['pname']?.toString() ?? localProd['ProductName']?.toString() ?? '';

        if (deletedIds.contains(lId) || deletedNames.contains(lName)) {
          continue;
        }

        if (updatedMap.containsKey(lId)) {
          localProd.addAll(updatedMap[lId]!);
        } else if (updatedMap.containsKey(lName)) {
          localProd.addAll(updatedMap[lName]!);
        }

        bool exists = allProducts.any((p) => 
          (p['pname'] != null && localProd['pname'] != null && p['pname'].toString() == localProd['pname'].toString()) ||
          (p['ProductName'] != null && localProd['ProductName'] != null && p['ProductName'].toString() == localProd['ProductName'].toString()) ||
          (p['id'] != null && localProd['id'] != null && p['id'].toString() == localProd['id'].toString())
        );

        if (!exists) {
          allProducts.add(localProd);
        }
      }
    } catch (_) {}

    return allProducts;
  }

  Future<void> _refreshProducts() async {
    setState(() {
      _productsFuture = _fetchProducts();
    });
  }

  Future<void> _deleteProduct(Map<String, dynamic> product, int index) async {
    String defaultProductId = product['id']?.toString() ??
        product['product_id']?.toString() ??
        product['ProductID']?.toString() ??
        product['product_ID']?.toString() ??
        product['ID']?.toString() ??
        product['productId']?.toString() ??
        '';
    String pname = product['pname']?.toString() ?? product['ProductName']?.toString() ?? product['name']?.toString() ?? 'Product';

    final TextEditingController deleteIdController = TextEditingController(text: defaultProductId);

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Product', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Are you sure you want to delete $pname?'),
            const SizedBox(height: 16),
            TextFormField(
              controller: deleteIdController,
              style: const TextStyle(color: Colors.black, fontSize: 15),
              decoration: InputDecoration(
                hintText: "Enter Product ID to Delete",
                prefixIcon: const Icon(Icons.badge_outlined, color: Colors.redAccent),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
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
                    content: Text("Please enter Product ID"),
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      String productId = deleteIdController.text.trim();

      try {
        var baseUrl = "https://shivaay.us.cc/Project2/delete.php";
        Map<String, String> body = {
          "id": productId,
          "product_id": productId,
          "ProductID": productId,
          "product_ID": productId,
          "ID": productId,
          "productId": productId,
          "pname": pname,
          "ProductName": pname,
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

        debugPrint("DELETE PRODUCT STATUS: ${resp.statusCode}");
        debugPrint("DELETE PRODUCT RESPONSE: ${resp.body}");
      } catch (e) {
        debugPrint("DELETE PRODUCT API ERROR: $e");
      }

      final prefs = await SharedPreferences.getInstance();

      List<String> deletedIds = prefs.getStringList('deleted_product_ids') ?? [];
      List<String> deletedNames = prefs.getStringList('deleted_product_names') ?? [];
      if (productId.isNotEmpty && !deletedIds.contains(productId)) deletedIds.add(productId);
      if (pname.isNotEmpty && !deletedNames.contains(pname)) deletedNames.add(pname);
      await prefs.setStringList('deleted_product_ids', deletedIds);
      await prefs.setStringList('deleted_product_names', deletedNames);

      try {
        List<String> localProducts = prefs.getStringList('local_products') ?? [];
        localProducts.removeWhere((pStr) {
          try {
            var p = jsonDecode(pStr);
            return (p['id']?.toString() == productId) || (p['product_id']?.toString() == productId) || (p['pname']?.toString() == pname);
          } catch (_) {
            return false;
          }
        });
        await prefs.setStringList('local_products', localProducts);
      } catch (_) {}

      try {
        List<String> updatedProducts = prefs.getStringList('updated_products') ?? [];
        updatedProducts.removeWhere((pStr) {
          try {
            var p = jsonDecode(pStr);
            return (p['id']?.toString() == productId) || (p['product_id']?.toString() == productId) || (p['pname']?.toString() == pname);
          } catch (_) {
            return false;
          }
        });
        await prefs.setStringList('updated_products', updatedProducts);
      } catch (_) {}

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product deleted successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      _refreshProducts();
    }
  }

  Future<void> _updateProductStock(Map<String, dynamic> product, int newStock) async {
    String productId = product['id']?.toString() ??
        product['product_id']?.toString() ??
        product['ProductID']?.toString() ??
        product['product_ID']?.toString() ??
        product['ID']?.toString() ??
        product['productId']?.toString() ??
        '';
    String pname = product['pname']?.toString() ?? product['ProductName']?.toString() ?? product['name']?.toString() ?? '';
    String dprice = product['dprice']?.toString() ?? product['DisplayPrice']?.toString() ?? product['Price']?.toString() ?? '';
    String fprice = product['fprice']?.toString() ?? product['FinalPrice']?.toString() ?? product['Price']?.toString() ?? '';
    String pimage = product['pimage']?.toString() ?? product['image']?.toString() ?? product['img']?.toString() ?? product['Image']?.toString() ?? '';

    // 1. Update live API server permanently
    Map<String, String> body = {
      "id": productId,
      "product_id": productId,
      "ProductID": productId,
      "product_ID": productId,
      "ID": productId,
      "productId": productId,
      "pname": pname,
      "ProductName": pname,
      "dprice": dprice,
      "fprice": fprice,
      "quantity": newStock.toString(),
      "Qty": newStock.toString(),
      "Quantity": newStock.toString(),
      "price": fprice,
      "Price": fprice,
      "pimage": pimage,
      "image": pimage,
    };

    List<String> endpoints = [
      'https://shivaay.us.cc/Project2/update.php',
      'https://shivaay.us.cc/Project2/upload.php',
      'https://shivaay.us.cc/Project2/view.php',
    ];

    for (var endpoint in endpoints) {
      try {
        var uri = Uri.parse(endpoint).replace(queryParameters: body);
        var resp = await http.post(
          uri,
          headers: {
            "Content-Type": "application/x-www-form-urlencoded",
            "Accept": "application/json",
          },
          body: body,
        ).timeout(const Duration(seconds: 10));
        debugPrint("UPDATE STOCK $endpoint STATUS: ${resp.statusCode}, BODY: ${resp.body}");
      } catch (e) {
        debugPrint("UPDATE STOCK ERROR $endpoint: $e");
      }
    }

    // 2. Save updated product quantity in SharedPreferences locally
    try {
      final prefs = await SharedPreferences.getInstance();

      // Update in updated_products
      List<String> updatedProducts = prefs.getStringList('updated_products') ?? [];
      updatedProducts.removeWhere((item) {
        try {
          final Map<String, dynamic> p = jsonDecode(item);
          String id = p['id']?.toString() ?? p['product_id']?.toString() ?? '';
          String name = p['pname']?.toString() ?? p['ProductName']?.toString() ?? '';
          return (productId.isNotEmpty && id == productId) || (pname.isNotEmpty && name == pname);
        } catch (_) {
          return false;
        }
      });

      Map<String, dynamic> updatedProductMap = Map<String, dynamic>.from(product);
      updatedProductMap['quantity'] = newStock.toString();
      updatedProductMap['Qty'] = newStock.toString();
      updatedProductMap['Quantity'] = newStock.toString();
      updatedProducts.add(jsonEncode(updatedProductMap));
      await prefs.setStringList('updated_products', updatedProducts);

      // Also update in local_products if present
      List<String> localProducts = prefs.getStringList('local_products') ?? [];
      List<String> updatedLocalList = [];
      for (var item in localProducts) {
        try {
          var p = jsonDecode(item);
          String id = p['id']?.toString() ?? p['product_id']?.toString() ?? '';
          String name = p['pname']?.toString() ?? p['ProductName']?.toString() ?? '';
          if ((productId.isNotEmpty && id == productId) || (pname.isNotEmpty && name == pname)) {
            p['quantity'] = newStock.toString();
            p['Qty'] = newStock.toString();
            p['Quantity'] = newStock.toString();
          }
          updatedLocalList.add(jsonEncode(p));
        } catch (_) {
          updatedLocalList.add(item);
        }
      }
      await prefs.setStringList('local_products', updatedLocalList);
    } catch (e) {
      debugPrint("LOCAL PREFS UPDATE ERROR: $e");
    }

    _refreshProducts();
  }

  Future<void> _showReduceQuantityDialog(Map<String, dynamic> product) async {
    String pname = product['pname']?.toString() ?? product['ProductName']?.toString() ?? product['name']?.toString() ?? 'Product';
    String qtyStr = product['quantity']?.toString() ?? product['Qty']?.toString() ?? product['Quantity']?.toString() ?? '0';
    int currentStock = int.tryParse(qtyStr) ?? 0;

    int selectedQuantity = 1;
    final TextEditingController qtyInputController = TextEditingController(text: '1');

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            int newStock = currentStock - selectedQuantity;
            if (newStock < 0) newStock = 0;

            void updateQty(int val) {
              if (val < 1) val = 1;
              if (val > currentStock && currentStock > 0) val = currentStock;
              setDialogState(() {
                selectedQuantity = val;
                qtyInputController.text = val.toString();
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shopping_cart_checkout_rounded, color: Color(0xFF6366F1), size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Select Quantity',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pname,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Current Stock:', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                          Text(
                            '$currentStock units',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Select quantity to reduce/buy:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 12),

                    // Counter widget with - and +
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        InkWell(
                          onTap: selectedQuantity > 1 ? () => updateQty(selectedQuantity - 1) : null,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: selectedQuantity > 1 ? const Color(0xFFEEF2FF) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: selectedQuantity > 1 ? const Color(0xFFC7D2FE) : Colors.grey.shade300),
                            ),
                            child: Icon(
                              Icons.remove_rounded,
                              color: selectedQuantity > 1 ? const Color(0xFF4F46E5) : Colors.grey.shade400,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 70,
                          child: TextField(
                            controller: qtyInputController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A)),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(vertical: 8),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
                              ),
                            ),
                            onChanged: (val) {
                              int? parsed = int.tryParse(val);
                              if (parsed != null) {
                                if (parsed > currentStock && currentStock > 0) parsed = currentStock;
                                if (parsed < 1) parsed = 1;
                                setDialogState(() {
                                  selectedQuantity = parsed!;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        InkWell(
                          onTap: (selectedQuantity < currentStock || currentStock == 0)
                              ? () => updateQty(selectedQuantity + 1)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (selectedQuantity < currentStock || currentStock == 0) ? const Color(0xFFEEF2FF) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: (selectedQuantity < currentStock || currentStock == 0) ? const Color(0xFFC7D2FE) : Colors.grey.shade300),
                            ),
                            child: Icon(
                              Icons.add_rounded,
                              color: (selectedQuantity < currentStock || currentStock == 0) ? const Color(0xFF4F46E5) : Colors.grey.shade400,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Quick select chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [1, 2, 3, 5, 10].map((q) {
                        bool isSelected = selectedQuantity == q;
                        return ChoiceChip(
                          label: Text('$q'),
                          selected: isSelected,
                          selectedColor: const Color(0xFF6366F1),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : const Color(0xFF334155),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (bool selected) {
                            if (selected) updateQty(q);
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 18),

                    // Live Stock Result Preview
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Remaining Stock:', style: TextStyle(color: Color(0xFF047857), fontSize: 12, fontWeight: FontWeight.w500)),
                              Text('After reduction', style: TextStyle(color: Color(0xFF059669), fontSize: 10)),
                            ],
                          ),
                          Text(
                            '$newStock units',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF047857)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton.icon(
                  onPressed: currentStock <= 0
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.pop(dialogContext);

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Updating stock on live server... ($currentStock -> $newStock)'),
                              backgroundColor: const Color(0xFF6366F1),
                              duration: const Duration(seconds: 2),
                            ),
                          );

                          await _updateProductStock(product, newStock);

                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Stock reduced by $selectedQuantity! New stock: $newStock (Updated live server)'),
                              backgroundColor: Colors.green,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('Confirm & Reduce Stock'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildProductThumbnail(Map<String, dynamic> product) {
    String pimage = product['pimage']?.toString() ??
        product['image']?.toString() ??
        product['img']?.toString() ??
        product['Image']?.toString() ??
        '';

    Widget fallback = Container(
      height: 52,
      width: 52,
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.inventory_2_rounded, color: Color(0xFF6366F1), size: 24),
    );

    if (pimage.isEmpty || pimage == 'null') return fallback;

    String img = pimage.trim();
    Widget imageWidget;

    if (img.startsWith('http://') || img.startsWith('https://')) {
      imageWidget = Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    } else if (File(img).existsSync()) {
      imageWidget = Image.file(
        File(img),
        fit: BoxFit.cover,
      );
    } else {
      String fullUrl = img.contains('/')
          ? "https://shivaay.us.cc/Project2/$img"
          : "https://shivaay.us.cc/Project2/uploads/$img";

      imageWidget = Image.network(
        fullUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    return Container(
      height: 54,
      width: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: imageWidget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Product Catalog",
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF10B981)),
            tooltip: 'Refresh Products',
            onPressed: _refreshProducts,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProducts,
        color: const Color(0xFF6366F1),
        child: FutureBuilder<List<dynamic>>(
          future: _productsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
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
                        'Failed to load products',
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
                        onPressed: _refreshProducts,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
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
                    Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    const Text(
                      'No Products Found',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add a new product to see them listed here.',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    ),
                  ],
                ),
              );
            }

            final products = snapshot.data!;

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index] is Map ? Map<String, dynamic>.from(products[index]) : <String, dynamic>{};
                final pname = product['pname'] ?? product['ProductName'] ?? product['name'] ?? 'Unknown Product';
                final dprice = product['dprice'] ?? product['DisplayPrice'] ?? product['Price'] ?? 'N/A';
                final fprice = product['fprice'] ?? product['FinalPrice'] ?? product['Price'] ?? 'N/A';
                final quantity = product['quantity'] ?? product['Qty'] ?? product['Quantity'] ?? 'N/A';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildProductThumbnail(product),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 2,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    text: "Display: ",
                                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                                    children: [
                                      TextSpan(
                                        text: "₹$dprice",
                                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                                      ),
                                    ],
                                  ),
                                ),
                                Text.rich(
                                  TextSpan(
                                    text: "Final: ",
                                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                                    children: [
                                      TextSpan(
                                        text: "₹$fprice",
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () => _showReduceQuantityDialog(product),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1).withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.2)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.layers_outlined, size: 12, color: Color(0xFF6366F1)),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        "Qty: $quantity in stock",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Color(0xFF4F46E5), fontSize: 11, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.arrow_drop_down_rounded, size: 16, color: Color(0xFF6366F1)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Select Quantity / Reduce Stock Button
                          IconButton(
                            icon: const Icon(Icons.shopping_cart_checkout_rounded, color: Color(0xFF10B981), size: 19),
                            tooltip: 'Select Quantity / Reduce Stock',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () => _showReduceQuantityDialog(product),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_rounded, color: Color(0xFF6366F1), size: 19),
                            tooltip: 'Edit Product',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () async {
                              bool? updated = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => EditProductScreen(product: product),
                                ),
                              );
                              if (updated == true) {
                                _refreshProducts();
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 19),
                            tooltip: 'Delete Product',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () => _deleteProduct(product, index),
                          ),
                        ],
                      ),
                    ],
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
