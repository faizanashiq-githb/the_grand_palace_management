import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/vendor.dart';

class VendorsScreen extends StatefulWidget {
  const VendorsScreen({super.key});

  @override
  State<VendorsScreen> createState() => _VendorsScreenState();
}

class _VendorsScreenState extends State<VendorsScreen> {
  // ==========================================================
  // GRAND PALACE THEME
  // ==========================================================

  static const Color darkPink = Color(0xffB83B68);
  static const Color lightPink = Color(0xffF8DCE6);
  static const Color veryLightPink = Color(0xffFDF1F5);
  static const Color cream = Color(0xffFCF8F3);
  static const Color darkText = Color(0xff292124);
  static const Color mutedText = Color(0xff766C70);

  // ==========================================================
  // GOOGLE APPS SCRIPT URL
  // ==========================================================

  static const String googleScriptUrl =
      'https://script.google.com/macros/s/AKfycbxz-wGeZRJV6vGwjr9GOk6w52nx7dzvhmSPE_ernViNi5ZMXriq6kpqSdw9SmHrIwyJ/exec';

  // ==========================================================
  // DATA
  // ==========================================================

  final List<Vendor> vendors = [];

  bool isLoading = false;
  bool isSaving = false;

  String searchText = '';
  String selectedFilter = 'All';

  final Set<String> preferredVendorIds = {};

  final List<String> categories = [
    'Tent Provider',
    'Decorator',
    'Cleaner',
    'Generator Provider',
    'Water Can Provider',
    'Light Decorator',
    'Other',
  ];

  // ==========================================================
  // INITIALIZE
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadVendors();
  }

  // ==========================================================
  // FILTERED VENDORS
  // ==========================================================

  List<Vendor> get filteredVendors {
    final query = searchText.trim().toLowerCase();

    Iterable<Vendor> result = vendors;

    if (selectedFilter != 'All') {
      result = result.where((vendor) => vendor.category == selectedFilter);
    }

    if (query.isNotEmpty) {
      result = result.where((vendor) {
        return vendor.name.toLowerCase().contains(query) ||
            vendor.category.toLowerCase().contains(query) ||
            vendor.mobileNumber.contains(query) ||
            vendor.whatsappNumber.contains(query) ||
            vendor.address.toLowerCase().contains(query);
      });
    }

    return result.toList();
  }

  // ==========================================================
  // COUNTS
  // ==========================================================

  int get totalVendors => vendors.length;

  int get preferredCount => preferredVendorIds.length;

  int get whatsappReadyCount {
    return vendors.where((vendor) {
      return vendor.whatsappNumber.trim().isNotEmpty;
    }).length;
  }

  // ==========================================================
  // LOAD VENDORS
  // ==========================================================

  Future<void> loadVendors() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final uri = Uri.parse(googleScriptUrl).replace(
        queryParameters: {
          'action': 'get_vendors',
          '_t': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );

      debugPrint('Loading vendors from: $uri');

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 30));

      debugPrint('Vendor response status: ${response.statusCode}');
      debugPrint('Vendor response body: ${response.body}');

      if (response.statusCode != 200) {
        throw Exception('Server returned HTTP ${response.statusCode}');
      }

      final dynamic decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        throw Exception('Invalid response received from Google Sheets.');
      }

      if (decoded['success'] != true) {
        throw Exception(
          decoded['message']?.toString() ?? 'Google Sheets returned an error.',
        );
      }

      final dynamic rawVendors = decoded['vendors'];

      final List<Vendor> loadedVendors = [];

      if (rawVendors is List) {
        for (final item in rawVendors) {
          if (item is! Map) {
            continue;
          }

          final String id = item['id']?.toString() ?? '';
          final String name = item['name']?.toString() ?? '';
          final String category = item['category']?.toString() ?? 'Other';
          final String mobileNumber = item['mobileNumber']?.toString() ?? '';
          final String whatsappNumber =
              item['whatsappNumber']?.toString() ?? '';
          final String address = item['address']?.toString() ?? '';
          final String notes = item['notes']?.toString() ?? '';

          if (id.isEmpty && name.isEmpty) {
            continue;
          }

          loadedVendors.add(
            Vendor(
              id: id,
              name: name,
              category: category,
              mobileNumber: mobileNumber,
              whatsappNumber: whatsappNumber,
              address: address,
              notes: notes,
            ),
          );
        }
      }

      if (!mounted) return;

      setState(() {
        vendors.clear();
        vendors.addAll(loadedVendors);
        isLoading = false;
      });

      debugPrint('Loaded ${loadedVendors.length} vendors.');
    } catch (error) {
      debugPrint('ERROR loading vendors: $error');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load vendors: $error'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // ==========================================================
  // POST VENDOR ACTION
  // ==========================================================

  Future<Map<String, dynamic>> postVendorAction(
    Map<String, dynamic> data,
  ) async {
    debugPrint('========================================');
    debugPrint('VENDOR POST REQUEST');
    debugPrint(jsonEncode(data));
    debugPrint('========================================');

    final client = http.Client();

    try {
      final request = http.Request('POST', Uri.parse(googleScriptUrl));

      request.followRedirects = false;

      request.headers['Content-Type'] = 'application/json';
      request.headers['Accept'] = 'application/json';

      request.body = jsonEncode(data);

      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 30));

      int statusCode = streamedResponse.statusCode;
      Map<String, String> headers = streamedResponse.headers;

      String body = await streamedResponse.stream.bytesToString();

      debugPrint('VENDOR FIRST RESPONSE STATUS: $statusCode');
      debugPrint('VENDOR FIRST RESPONSE BODY: $body');

      int redirectCount = 0;

      while (_isRedirect(statusCode) && redirectCount < 8) {
        redirectCount++;

        final location = headers['location'];

        if (location == null || location.trim().isEmpty) {
          throw Exception(
            'Server returned HTTP $statusCode but redirect location was missing.',
          );
        }

        Uri redirectUri;

        try {
          redirectUri = Uri.parse(location);

          if (!redirectUri.hasScheme) {
            redirectUri = Uri.parse(googleScriptUrl).resolve(location);
          }
        } catch (error) {
          throw Exception('Invalid server redirect: $error');
        }

        debugPrint('VENDOR REDIRECT #$redirectCount: $redirectUri');

        final redirectedResponse = await client
            .get(redirectUri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 30));

        statusCode = redirectedResponse.statusCode;
        headers = redirectedResponse.headers;
        body = redirectedResponse.body;

        debugPrint('VENDOR REDIRECT #$redirectCount STATUS: $statusCode');

        debugPrint('VENDOR REDIRECT #$redirectCount BODY: $body');

        if (statusCode == 200) {
          break;
        }
      }

      if (_isRedirect(statusCode)) {
        throw Exception('Too many server redirects.');
      }

      if (statusCode != 200) {
        throw Exception('Server returned HTTP $statusCode');
      }

      final dynamic decoded = jsonDecode(body);

      if (decoded is! Map) {
        throw Exception('Invalid response from Google Sheets.');
      }

      final result = Map<String, dynamic>.from(decoded);

      if (result['success'] != true) {
        throw Exception(
          result['message']?.toString() ?? 'Vendor operation failed.',
        );
      }

      return result;
    } catch (error) {
      debugPrint('VENDOR POST ERROR: $error');
      rethrow;
    } finally {
      client.close();
    }
  }

  // ==========================================================
  // REDIRECT CHECK
  // ==========================================================

  bool _isRedirect(int statusCode) {
    return statusCode == 301 ||
        statusCode == 302 ||
        statusCode == 303 ||
        statusCode == 307 ||
        statusCode == 308;
  }

  // ==========================================================
  // ADD / EDIT VENDOR FORM
  // ==========================================================

  void showVendorForm({Vendor? existingVendor}) {
    final nameController = TextEditingController(
      text: existingVendor?.name ?? '',
    );

    final mobileController = TextEditingController(
      text: existingVendor?.mobileNumber ?? '',
    );

    final whatsappController = TextEditingController(
      text: existingVendor?.whatsappNumber ?? '',
    );

    final addressController = TextEditingController(
      text: existingVendor?.address ?? '',
    );

    final notesController = TextEditingController(
      text: existingVendor?.notes ?? '',
    );

    String selectedCategory = existingVendor?.category ?? categories.first;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: lightPink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.business, color: darkPink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      existingVendor == null ? 'Add Vendor' : 'Edit Vendor',
                      style: const TextStyle(
                        color: darkText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _formField(
                        controller: nameController,
                        label: 'Vendor Name',
                        icon: Icons.person_outline,
                      ),

                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        decoration: _inputDecoration(
                          'Category',
                          Icons.category_outlined,
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            selectedCategory = value;
                          });
                        },
                      ),

                      const SizedBox(height: 14),

                      _formField(
                        controller: mobileController,
                        label: 'Mobile Number',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),

                      const SizedBox(height: 14),

                      _formField(
                        controller: whatsappController,
                        label: 'WhatsApp Number',
                        icon: Icons.chat_outlined,
                        keyboardType: TextInputType.phone,
                      ),

                      const SizedBox(height: 14),

                      _formField(
                        controller: addressController,
                        label: 'Address',
                        icon: Icons.location_on_outlined,
                        maxLines: 2,
                      ),

                      const SizedBox(height: 14),

                      _formField(
                        controller: notesController,
                        label: 'Notes',
                        icon: Icons.notes_outlined,
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: mutedText),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkPink,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();

                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter vendor name.'),
                              ),
                            );

                            return;
                          }

                          final vendor = Vendor(
                            id: existingVendor?.id ?? '',
                            name: name,
                            category: selectedCategory,
                            mobileNumber: mobileController.text.trim(),
                            whatsappNumber: whatsappController.text.trim(),
                            address: addressController.text.trim(),
                            notes: notesController.text.trim(),
                          );

                          setState(() {
                            isSaving = true;
                          });

                          try {
                            final result = await postVendorAction({
                              'action': existingVendor == null
                                  ? 'add_vendor'
                                  : 'update_vendor',
                              if (existingVendor != null)
                                'id': existingVendor.id,
                              'name': vendor.name,
                              'category': vendor.category,
                              'mobileNumber': vendor.mobileNumber,
                              'whatsappNumber': vendor.whatsappNumber,
                              'address': vendor.address,
                              'notes': vendor.notes,
                            });

                            if (!mounted) return;

                            setState(() {
                              isSaving = false;
                            });

                            Navigator.pop(dialogContext);

                            await loadVendors();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: darkPink,
                                content: Text(
                                  result['message']?.toString() ??
                                      'Vendor saved successfully.',
                                ),
                              ),
                            );
                          } catch (error) {
                            if (!mounted) return;

                            setState(() {
                              isSaving = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not save vendor: $error'),
                              ),
                            );
                          }
                        },
                  icon: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    existingVendor == null ? 'Save Vendor' : 'Update Vendor',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================================
  // FORM FIELD
  // ==========================================================

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: _inputDecoration(label, icon),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: darkPink),
      filled: true,
      fillColor: veryLightPink,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: lightPink),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: darkPink, width: 1.5),
      ),
    );
  }

  // ==========================================================
  // DELETE VENDOR
  // ==========================================================

  void deleteVendor(Vendor vendor) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Delete Vendor',
            style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Are you sure you want to delete "${vendor.name}"?',
            style: const TextStyle(color: mutedText),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel', style: TextStyle(color: mutedText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: darkPink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await postVendorAction({
                    'action': 'delete_vendor',
                    'id': vendor.id,
                  });

                  if (!mounted) return;

                  await loadVendors();

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: darkPink,
                      content: Text('Vendor deleted successfully.'),
                    ),
                  );
                } catch (error) {
                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not delete vendor: $error')),
                  );
                }
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // VENDOR DETAILS
  // ==========================================================

  void showVendorDetails(Vendor vendor) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: lightPink,
                child: Icon(categoryIcon(vendor.category), color: darkPink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  vendor.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: darkText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('Category', vendor.category),
                _detailRow('Mobile', vendor.mobileNumber),
                _detailRow('WhatsApp', vendor.whatsappNumber),
                _detailRow('Address', vendor.address),
                _detailRow('Notes', vendor.notes),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close', style: TextStyle(color: mutedText)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: darkPink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                showVendorForm(existingVendor: vendor);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // DETAIL ROW
  // ==========================================================

  Widget _detailRow(String title, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: veryLightPink,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: darkPink,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isEmpty ? 'Not provided' : value,
            style: const TextStyle(fontSize: 15, color: darkText),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CATEGORY ICON
  // ==========================================================

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Tent Provider':
        return Icons.home_work_outlined;

      case 'Decorator':
        return Icons.auto_awesome;

      case 'Cleaner':
        return Icons.cleaning_services_outlined;

      case 'Generator Provider':
        return Icons.electrical_services_outlined;

      case 'Water Can Provider':
        return Icons.water_drop_outlined;

      case 'Light Decorator':
        return Icons.lightbulb_outline;

      default:
        return Icons.business_outlined;
    }
  }

  // ==========================================================
  // PREFERRED
  // ==========================================================

  void togglePreferred(Vendor vendor) {
    setState(() {
      if (preferredVendorIds.contains(vendor.id)) {
        preferredVendorIds.remove(vendor.id);
      } else {
        preferredVendorIds.add(vendor.id);
      }
    });
  }

  // ==========================================================
  // STAT CARD
  // ==========================================================

  Widget statCard({
    required IconData icon,
    required String value,
    required String label,
    required Color iconBackground,
    required Color iconColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lightPink.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: darkPink.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: mutedText, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // FILTER CHIP
  // ==========================================================

  Widget filterChip(String title) {
    final bool selected = selectedFilter == title;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(title),
        selected: selected,
        onSelected: (_) {
          setState(() {
            selectedFilter = title;
          });
        },
        selectedColor: darkPink,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? darkPink : lightPink),
        labelStyle: TextStyle(
          color: selected ? Colors.white : darkText,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  // ==========================================================
  // VENDOR CARD
  // ==========================================================

  Widget vendorCard(Vendor vendor, bool isPreferred, double textScale) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: lightPink.withValues(alpha: 0.8)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          showVendorDetails(vendor);
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 390 || textScale > 1.25;

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _vendorMainInfo(vendor, isPreferred),
                    const SizedBox(height: 12),
                    _vendorActions(vendor, isPreferred, compact: true),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _vendorMainInfo(vendor, isPreferred)),
                  const SizedBox(width: 10),
                  _vendorActions(vendor, isPreferred, compact: false),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // VENDOR MAIN INFO
  // ==========================================================

  Widget _vendorMainInfo(Vendor vendor, bool isPreferred) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: lightPink,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(categoryIcon(vendor.category), color: darkPink, size: 25),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vendor.name,
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: veryLightPink,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  vendor.category,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: darkPink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (vendor.mobileNumber.trim().isNotEmpty) ...[
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 15,
                      color: mutedText,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        vendor.mobileNumber,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: mutedText, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
              if (vendor.whatsappNumber.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.chat_outlined, size: 15, color: darkPink),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        vendor.whatsappNumber,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: darkPink, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // VENDOR ACTIONS
  // ==========================================================

  Widget _vendorActions(
    Vendor vendor,
    bool isPreferred, {
    required bool compact,
  }) {
    if (compact) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: isPreferred ? darkPink : mutedText,
              side: BorderSide(color: isPreferred ? darkPink : lightPink),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            onPressed: () {
              togglePreferred(vendor);
            },
            icon: Icon(
              isPreferred ? Icons.star : Icons.star_border,
              color: isPreferred ? darkPink : mutedText,
            ),
            label: const Text('Preferred'),
          ),
          _moreMenu(vendor),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        IconButton(
          onPressed: () {
            togglePreferred(vendor);
          },
          icon: Icon(
            isPreferred ? Icons.star : Icons.star_border,
            color: isPreferred ? darkPink : mutedText,
          ),
          tooltip: isPreferred ? 'Remove preferred' : 'Mark preferred',
        ),
        _moreMenu(vendor),
      ],
    );
  }

  // ==========================================================
  // MORE MENU
  // ==========================================================

  Widget _moreMenu(Vendor vendor) {
    return PopupMenuButton<String>(
      color: Colors.white,
      icon: const Icon(Icons.more_horiz, color: mutedText),
      onSelected: (value) {
        if (value == 'view') {
          showVendorDetails(vendor);
        }

        if (value == 'edit') {
          showVendorForm(existingVendor: vendor);
        }

        if (value == 'delete') {
          deleteVendor(vendor);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'view',
          child: Row(
            children: [
              Icon(Icons.visibility_outlined, color: darkPink, size: 20),
              SizedBox(width: 10),
              Text('View'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, color: darkPink, size: 20),
              SizedBox(width: 10),
              Text('Edit'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, color: Colors.red, size: 20),
              SizedBox(width: 10),
              Text('Delete'),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final displayedVendors = filteredVendors;

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Scaffold(
      backgroundColor: cream,

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkText,
        elevation: 0,
        surfaceTintColor: Colors.transparent,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Vendors & Providers',
            style: TextStyle(color: darkText, fontWeight: FontWeight.bold),
          ),
        ),

        actions: [
          IconButton(
            onPressed: isLoading ? null : loadVendors,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh vendors',
          ),
          IconButton(
            onPressed: () {
              showVendorForm();
            },
            icon: const Icon(Icons.person_add_outlined),
            tooltip: 'Add Vendor',
          ),
        ],
      ),

      // ========================================================
      // ADD VENDOR
      // ========================================================
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: darkPink,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: () {
          showVendorForm();
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Vendor',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: Column(
        children: [
          // ====================================================
          // HEADER
          // ====================================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Service Network',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Manage your vendors and service providers',
                  style: TextStyle(color: mutedText, fontSize: 13),
                ),

                const SizedBox(height: 16),

                // ==================================================
                // STAT CARDS
                // ==================================================
                LayoutBuilder(
                  builder: (context, constraints) {
                    final gap = 10.0;

                    final columns = constraints.maxWidth >= 620 ? 2 : 1;

                    final cardWidth = columns == 1
                        ? constraints.maxWidth
                        : (constraints.maxWidth - gap) / 2;

                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: statCard(
                            icon: Icons.groups_outlined,
                            value: totalVendors.toString(),
                            label: 'Total Vendors',
                            iconBackground: lightPink,
                            iconColor: darkPink,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: statCard(
                            icon: Icons.star_outline,
                            value: preferredCount.toString(),
                            label: 'Preferred',
                            iconBackground: const Color(0xfffff0df),
                            iconColor: Colors.orange,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: statCard(
                            icon: Icons.chat_outlined,
                            value: whatsappReadyCount.toString(),
                            label: 'WhatsApp Ready',
                            iconBackground: lightPink,
                            iconColor: darkPink,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          // ====================================================
          // SEARCH
          // ====================================================
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 8),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  searchText = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search vendors...',
                hintStyle: const TextStyle(color: mutedText),
                prefixIcon: const Icon(Icons.search, color: darkPink),
                suffixIcon: searchText.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          setState(() {
                            searchText = '';
                          });
                        },
                        icon: const Icon(Icons.clear, color: mutedText),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 15,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: lightPink),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: darkPink, width: 1.5),
                ),
              ),
            ),
          ),

          // ====================================================
          // FILTERS
          // ====================================================
          SizedBox(
            height: textScale > 1.25 ? 54 : 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [filterChip('All'), ...categories.map(filterChip)],
            ),
          ),

          // ====================================================
          // VENDOR LIST
          // ====================================================
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: darkPink),
                  )
                : displayedVendors.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: lightPink,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.groups_outlined,
                              size: 48,
                              color: darkPink,
                            ),
                          ),

                          const SizedBox(height: 18),

                          Text(
                            vendors.isEmpty
                                ? 'No vendors added yet'
                                : 'No vendors found',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: darkText,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            vendors.isEmpty
                                ? 'Add your tent providers, decorators and other service providers.'
                                : 'Try another search or category.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: mutedText),
                          ),

                          const SizedBox(height: 20),

                          if (vendors.isEmpty)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: darkPink,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                showVendorForm();
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add First Vendor'),
                            ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                    itemCount: displayedVendors.length,
                    itemBuilder: (context, index) {
                      final vendor = displayedVendors[index];

                      final bool isPreferred = preferredVendorIds.contains(
                        vendor.id,
                      );

                      return vendorCard(vendor, isPreferred, textScale);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
