import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/booking.dart';
import '../models/vendor.dart';
import '../services/vendor_service.dart';

class WhatsAppTentScreen extends StatefulWidget {
  final Booking booking;

  const WhatsAppTentScreen({super.key, required this.booking});

  @override
  State<WhatsAppTentScreen> createState() => _WhatsAppTentScreenState();
}

class _WhatsAppTentScreenState extends State<WhatsAppTentScreen> {
  // ==========================================================
  // VENDOR DATA
  // ==========================================================

  List<Vendor> tentVendors = [];

  Vendor? selectedVendor;

  bool isLoadingVendors = true;

  bool isSending = false;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    loadTentVendors();
  }

  // ==========================================================
  // LOAD TENT VENDORS
  //
  // CACHE-FIRST
  //
  // If vendors have already been loaded before, they appear
  // immediately instead of waiting for Google Sheets.
  // ==========================================================

  Future<void> loadTentVendors() async {
    try {
      // --------------------------------------------------------
      // Ask VendorService for cached vendors.
      // --------------------------------------------------------

      final List<Vendor> allVendors = await VendorService.getVendors();

      final List<Vendor> filtered = allVendors.where((vendor) {
        return vendor.category.trim().toLowerCase() == 'tent provider';
      }).toList();

      if (!mounted) {
        return;
      }

      setState(() {
        tentVendors = filtered;

        if (filtered.isNotEmpty) {
          selectedVendor ??= filtered.first;
        }

        isLoadingVendors = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoadingVendors = false;
      });

      showMessage('Could not load Tent Providers: $error');
    }
  }

  // ==========================================================
  // WHATSAPP NUMBER
  // ==========================================================

  String vendorWhatsAppNumber(Vendor vendor) {
    final String whatsapp = vendor.whatsappNumber.trim();

    if (whatsapp.isNotEmpty) {
      return whatsapp;
    }

    return vendor.mobileNumber.trim();
  }

  // ==========================================================
  // CLEAN PHONE NUMBER
  // ==========================================================

  String cleanPhoneNumber(String number) {
    String mobile = number.replaceAll(RegExp(r'[^0-9]'), '');

    if (mobile.length == 10) {
      mobile = '91$mobile';
    }

    return mobile;
  }

  // ==========================================================
  // WHATSAPP MESSAGE
  //
  // FINAL REQUIREMENT:
  //
  // ONLY:
  // - Event Type
  // - Event Date
  // - Receipt Number
  // - English message
  // - Hindi message
  //
  // NO:
  // - Customer name
  // - Customer mobile
  // - Customer address
  // - Charges confirmation
  // - Availability confirmation
  // - PDF
  // ==========================================================

  String buildMessage() {
    final Booking booking = widget.booking;

    final String eventType = booking.eventType.trim().isEmpty
        ? 'Not provided'
        : booking.eventType.trim();

    final String eventDate = booking.eventDate.trim().isEmpty
        ? 'Not provided'
        : booking.eventDate.trim();

    final String receiptNo = booking.receiptNo.trim().isEmpty
        ? 'Not provided'
        : booking.receiptNo.trim();

    final StringBuffer message = StringBuffer();

    // ========================================================
    // ENGLISH
    // ========================================================

    message.writeln('THE GRAND PALACE');

    message.writeln();

    message.writeln('TENT & EVENT REQUIREMENT');

    message.writeln();

    message.writeln('Event Type: $eventType');

    message.writeln('Event Date: $eventDate');

    message.writeln('Receipt No: $receiptNo');

    message.writeln();

    message.writeln(
      'Please arrange the required tent, decoration, utensils and other event materials for the above event.',
    );

    message.writeln();

    message.writeln('Thank you.');

    message.writeln('THE GRAND PALACE');

    // ========================================================
    // SEPARATOR
    // ========================================================

    message.writeln();

    message.writeln('━━━━━━━━━━━━━━━━━━━━');

    message.writeln();

    // ========================================================
    // HINDI
    // ========================================================

    message.writeln('द ग्रैंड पैलेस');

    message.writeln();

    message.writeln('टेंट एवं कार्यक्रम की आवश्यकता');

    message.writeln();

    message.writeln('कार्यक्रम: $eventType');

    message.writeln('कार्यक्रम की तारीख: $eventDate');

    message.writeln('रसीद नंबर: $receiptNo');

    message.writeln();

    message.writeln(
      'कृपया उपरोक्त कार्यक्रम के लिए आवश्यक टेंट, सजावट, बर्तन एवं अन्य कार्यक्रम सामग्री की व्यवस्था करें।',
    );

    message.writeln();

    message.writeln('धन्यवाद।');

    message.writeln('द ग्रैंड पैलेस');

    return message.toString();
  }

  // ==========================================================
  // SEND WHATSAPP
  // ==========================================================

  Future<void> sendWhatsApp() async {
    if (isSending) {
      return;
    }

    final vendor = selectedVendor;

    if (vendor == null) {
      showMessage('Please select a Tent Vendor.');

      return;
    }

    final String rawNumber = vendorWhatsAppNumber(vendor);

    final String mobile = cleanPhoneNumber(rawNumber);

    if (mobile.isEmpty) {
      showMessage(
        'The selected Tent Vendor does not have a WhatsApp number saved.',
      );

      return;
    }

    if (mobile.length < 10) {
      showMessage('The selected Tent Vendor has an invalid WhatsApp number.');

      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      isSending = true;
    });

    try {
      final String message = buildMessage();

      final Uri whatsappUri = Uri.parse(
        'https://wa.me/$mobile'
        '?text=${Uri.encodeComponent(message)}',
      );

      final bool launched = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );

      if (!mounted) {
        return;
      }

      if (!launched) {
        showMessage('Could not open WhatsApp.');

        return;
      }

      // ======================================================
      // IMPORTANT:
      //
      // Do NOT wait for Google Sheets history before opening
      // WhatsApp. WhatsApp has already opened.
      //
      // History is saved in the background.
      // ======================================================

      unawaited(saveVendorHistory());

      showMessage('WhatsApp opened for ${vendor.name}.');
    } catch (error) {
      if (!mounted) {
        return;
      }

      showMessage('Could not open WhatsApp: $error');
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  // ==========================================================
  // SAVE VENDOR HISTORY
  // ==========================================================

  Future<bool> saveVendorHistory() async {
    final vendor = selectedVendor;

    if (vendor == null) {
      return false;
    }

    try {
      final Booking booking = widget.booking;

      return await VendorService.addVendorHistory(
        vendorId: vendor.id,
        vendorName: vendor.name,
        receiptNo: booking.receiptNo,
        eventDate: booking.eventDate,
        eventType: booking.eventType,

        // Kept only for compatibility with your
        // existing Apps Script vendor history.
        //
        // No PDF is sent.
        pdfLanguage: 'English + Hindi Message',
      );
    } catch (error) {
      debugPrint('VENDOR HISTORY ERROR: $error');

      return false;
    }
  }

  // ==========================================================
  // MESSAGE
  // ==========================================================

  void showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  // ==========================================================
  // BOOKING ROW
  // ==========================================================

  Widget bookingRow({required String title, required String value}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              title,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not provided' : value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // VENDOR CARD
  // ==========================================================

  Widget vendorCard(Vendor vendor) {
    final bool selected = selectedVendor?.id == vendor.id;

    final String phone = vendorWhatsAppNumber(vendor);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: selected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? const Color(0xff25D366) : Colors.grey.shade300,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isSending
            ? null
            : () {
                setState(() {
                  selectedVendor = vendor;
                });
              },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: selected
                    ? const Color(0xff25D366)
                    : Colors.grey.shade200,
                child: Icon(
                  selected ? Icons.check : Icons.person,
                  color: selected ? Colors.white : Colors.grey.shade700,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vendor.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      vendor.category,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),

                    if (phone.isNotEmpty) const SizedBox(height: 4),

                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),

              if (selected)
                const Icon(Icons.check_circle, color: Color(0xff25D366)),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final Booking booking = widget.booking;

    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),

      appBar: AppBar(title: const Text('Forward to Tent Vendor')),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // HEADER
            // ==================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xff25D366).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(0xff25D366),
                    child: Icon(Icons.chat, color: Colors.white, size: 27),
                  ),

                  SizedBox(width: 14),

                  Expanded(
                    child: Text(
                      'Send the event requirement directly to the Tent Vendor on WhatsApp.',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ==================================================
            // BOOKING
            // ==================================================
            const Text(
              'BOOKING',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Customer can still be displayed
                    // on the app page if you want to see
                    // the booking.
                    //
                    // It is NOT included in WhatsApp message.
                    bookingRow(title: 'Customer', value: booking.customerName),

                    bookingRow(title: 'Event', value: booking.eventType),

                    bookingRow(title: 'Event Date', value: booking.eventDate),

                    if (booking.receiptNo.trim().isNotEmpty)
                      bookingRow(
                        title: 'Receipt No.',
                        value: booking.receiptNo,
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ==================================================
            // SELECT VENDOR
            // ==================================================
            const Text(
              'SELECT TENT VENDOR',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (isLoadingVendors)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              ),

            if (!isLoadingVendors && tentVendors.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'No Tent Provider is saved yet. Add a vendor with the category "Tent Provider" first.',
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            if (!isLoadingVendors && tentVendors.isNotEmpty)
              ...tentVendors.map(vendorCard),

            const SizedBox(height: 22),

            // ==================================================
            // SELECTED VENDOR
            // ==================================================
            if (selectedVendor != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xff25D366).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xff25D366).withValues(alpha: 0.30),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xff25D366)),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Selected Vendor: ${selectedVendor!.name}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 22),

            // ==================================================
            // MESSAGE PREVIEW
            // ==================================================
            const Text(
              'WHATSAPP MESSAGE',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                buildMessage(),
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ),

            const SizedBox(height: 22),

            // ==================================================
            // SEND BUTTON
            // ==================================================
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff25D366),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),

                onPressed:
                    isSending ||
                        isLoadingVendors ||
                        tentVendors.isEmpty ||
                        selectedVendor == null
                    ? null
                    : sendWhatsApp,

                icon: isSending
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),

                label: Text(
                  isSending
                      ? 'OPENING WHATSAPP...'
                      : 'SEND MESSAGE ON WHATSAPP',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Center(
              child: Text(
                'Only the English + Hindi message will be sent. No PDF will be attached.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
