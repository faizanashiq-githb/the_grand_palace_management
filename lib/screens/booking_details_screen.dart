import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:printing/printing.dart';

import '../models/booking.dart';
import '../models/payment.dart';
import '../services/booking_service.dart';
import '../services/payment_service.dart';
import 'edit_booking_screen.dart';
import 'whatsapp_tent_screen.dart';

class BookingDetailsScreen extends StatefulWidget {
  final Booking booking;

  const BookingDetailsScreen({super.key, required this.booking});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  late Booking booking;

  // ==========================================================
  // PAYMENT
  // ==========================================================

  PaymentHistory? paymentHistory;

  bool isLoadingPayments = false;

  bool isPaymentOperationRunning = false;

  // ==========================================================
  // SHARE PDF
  // ==========================================================

  bool isSharingPdf = false;

  // ==========================================================
  // AADHAAR PHOTO
  // ==========================================================

  Uint8List? aadhaarPhotoBytes;

  bool isLoadingAadhaarPhoto = false;

  bool aadhaarPhotoLoadAttempted = false;

  final ImagePicker imagePicker = ImagePicker();

  // Trace accounts can view everything but cannot modify booking data.
  bool isTraceUser = false;

  bool isUploadingAadhaarPhoto = false;

  @override
  void initState() {
    super.initState();

    booking = widget.booking;

    _loadTraceAccess();

    // Load normal booking details on entry.
    // Aadhaar photo is loaded only when VIEW is tapped so a large
    // private image cannot slow down opening this screen.
    loadPaymentHistory();

    loadSecurityDamage();
  }

  Future<void> _loadTraceAccess() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('logged_in_user_id') ?? '';

      if (!mounted) return;

      setState(() {
        isTraceUser = userId == 'GrandPalace_Trace';
      });
    } catch (_) {
      // If the session cannot be read, keep normal editing behavior.
    }
  }

  void _showTraceNotAllowed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Not Allowed — confidential booking information cannot be modified from Trace ID.',
        ),
      ),
    );
  }

  Widget _traceLockedAction({
    required Widget child,
    required VoidCallback onTap,
  }) {
    if (!isTraceUser) return child;

    return Stack(
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 1.8, sigmaY: 1.8),
          child: IgnorePointer(child: child),
        ),
        Positioned(
          right: 8,
          top: 8,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.lock_rounded,
                  size: 17,
                  color: Colors.redAccent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // LOAD AADHAAR PHOTO
  // ==========================================================

  Future<void> loadAadhaarPhoto() async {
    if (booking.receiptNo.trim().isEmpty) {
      return;
    }

    if (mounted) {
      setState(() {
        isLoadingAadhaarPhoto = true;
        aadhaarPhotoLoadAttempted = true;
      });
    }

    try {
      final bytes = await BookingService.loadAadhaarPhoto(
        booking.receiptNo.trim(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        aadhaarPhotoBytes = bytes;
        isLoadingAadhaarPhoto = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        aadhaarPhotoBytes = null;
        isLoadingAadhaarPhoto = false;
      });
    }
  }

  // ==========================================================
  // UPLOAD / REPLACE AADHAAR PHOTO
  // ==========================================================

  Future<void> uploadAadhaarPhotoFromDetails() async {
    if (isTraceUser) {
      _showTraceNotAllowed();
      return;
    }

    if (isUploadingAadhaarPhoto) {
      return;
    }

    if (booking.receiptNo.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking does not have a receipt number.'),
        ),
      );
      return;
    }

    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(sheetContext, 'camera');
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(sheetContext, 'gallery');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (choice == null || !mounted) {
      return;
    }

    try {
      final XFile? picked = await imagePicker.pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );

      if (picked == null) {
        return;
      }

      final bytes = await picked.readAsBytes();

      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The selected photo is empty.')),
        );
        return;
      }

      setState(() {
        isUploadingAadhaarPhoto = true;
      });

      final extension = picked.name.toLowerCase().endsWith('.png')
          ? 'png'
          : 'jpg';

      final success = await BookingService.uploadAadhaarPhoto(
        receiptNo: booking.receiptNo.trim(),
        bytes: bytes,
        fileName: 'Aadhaar_${booking.receiptNo.trim()}.$extension',
        mimeType: extension == 'png' ? 'image/png' : 'image/jpeg',
      );

      if (!mounted) {
        return;
      }

      if (success) {
        setState(() {
          aadhaarPhotoBytes = bytes;
          aadhaarPhotoLoadAttempted = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aadhaar photo uploaded successfully.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Aadhaar photo could not be uploaded. Please try again.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not upload Aadhaar photo: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploadingAadhaarPhoto = false;
        });
      }
    }
  }

  // ==========================================================
  // VIEW AADHAAR PHOTO
  // ==========================================================

  Future<void> viewAadhaarPhoto() async {
    if (isLoadingAadhaarPhoto) {
      return;
    }

    if (aadhaarPhotoBytes == null) {
      await loadAadhaarPhoto();
    }

    if (!mounted) {
      return;
    }

    if (aadhaarPhotoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No Aadhaar photo is attached to this booking.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Aadhaar Photo',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4,
                    child: Image.memory(
                      aadhaarPhotoBytes!,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Stored only for booking verification. Not included in receipts or PDFs.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================================
  // AADHAAR PHOTO TILE
  // ==========================================================

  Widget buildAadhaarPhotoTile() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xffF5F7FA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.photo_camera_back,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aadhaar Photo',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isLoadingAadhaarPhoto
                          ? 'Loading photo...'
                          : aadhaarPhotoBytes == null
                          ? 'No photo attached'
                          : 'Photo attached and available',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isUploadingAadhaarPhoto || isLoadingAadhaarPhoto
                      ? null
                      : viewAadhaarPhoto,
                  icon: const Icon(Icons.visibility, size: 18),
                  label: const Text('VIEW'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _traceLockedAction(
                  onTap: _showTraceNotAllowed,
                  child: ElevatedButton.icon(
                    onPressed: isUploadingAadhaarPhoto
                        ? null
                        : uploadAadhaarPhotoFromDetails,
                    icon: isUploadingAadhaarPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.upload_file, size: 18),
                    label: Text(
                      isUploadingAadhaarPhoto
                          ? 'UPLOADING...'
                          : aadhaarPhotoBytes == null
                          ? 'UPLOAD'
                          : 'REPLACE',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // FORMAT AMOUNT
  // ==========================================================

  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  // ==========================================================
  // BOOKING STATUS
  // ==========================================================

  String getStatus() {
    return booking.balanceAmount <= 0 ? 'Paid' : 'Balance Due';
  }

  Color getStatusColor() {
    return booking.balanceAmount <= 0 ? Colors.green : Colors.orange;
  }

  // ==========================================================
  // PAYMENT STATUS COLOR
  // ==========================================================

  Color paymentStatusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'payment completed':
      case 'paid':
      case 'completed':
        return Colors.green;

      case 'partially paid':
        return Colors.orange;

      default:
        return Colors.red;
    }
  }

  // ==========================================================
  // SECURITY USED
  // ==========================================================

  double get securityUsed {
    if (booking.damageAmount <= 0) {
      return 0;
    }

    return booking.damageAmount < booking.securityAmount
        ? booking.damageAmount
        : booking.securityAmount;
  }

  // ==========================================================
  // EXTRA DAMAGE DUE
  // ==========================================================

  double get extraDamageDue {
    final value = booking.damageAmount - securityUsed;

    return value > 0 ? value : 0;
  }

  // ==========================================================
  // SECURITY STATUS COLOR
  // ==========================================================

  Color securityStatusColor() {
    switch (booking.securityStatus.trim()) {
      case 'Returned':
        return Colors.green;

      case 'Not Returned':
        return Colors.red;

      case 'Deposited':
        return Colors.orange;

      default:
        return Colors.grey;
    }
  }

  // ==========================================================
  // DATE PARSER
  // ==========================================================

  DateTime? _parseDate(String value) {
    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    final parts = text.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);

      final month = int.tryParse(parts[1]);

      final year = int.tryParse(parts[2]);

      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }

    return DateTime.tryParse(text);
  }

  // ==========================================================
  // DATE FORMATTER
  // ==========================================================

  String _formatDate(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year}';
  }

  // ==========================================================
  // LOAD PAYMENT HISTORY
  // ==========================================================

  Future<void> loadPaymentHistory() async {
    if (booking.receiptNo.trim().isEmpty) {
      return;
    }

    if (mounted) {
      setState(() {
        isLoadingPayments = true;
      });
    }

    try {
      final history = await PaymentService.getPaymentHistory(booking.receiptNo);

      if (!mounted) {
        return;
      }

      setState(() {
        paymentHistory = history;

        if (history != null) {
          booking.totalAmount = history.totalAmount;
          booking.totalPaidAmount = history.totalPaid;
          booking.balanceAmount = history.balance;
        }

        isLoadingPayments = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoadingPayments = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load payment history: $error')),
      );
    }
  }

  // ==========================================================
  // LOAD SECURITY / DAMAGE
  // ==========================================================

  Future<void> loadSecurityDamage() async {
    if (booking.receiptNo.trim().isEmpty) {
      return;
    }

    final success = await BookingService.loadSecurityDamage(booking);

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {});
    }
  }

  // ==========================================================
  // SECURITY + DAMAGE EDIT DIALOG
  // ==========================================================

  Future<void> showSecurityDamageDialog() async {
    if (isTraceUser) {
      _showTraceNotAllowed();
      return;
    }

    final securityController = TextEditingController(
      text: booking.securityAmount.toStringAsFixed(0),
    );

    final damageController = TextEditingController(
      text: booking.damageAmount > 0
          ? booking.damageAmount.toStringAsFixed(0)
          : '',
    );

    final noteController = TextEditingController(text: booking.damageNote);

    String selectedSecurityStatus =
        const {
          'Deposited',
          'Returned',
          'Not Returned',
        }.contains(booking.securityStatus)
        ? booking.securityStatus
        : 'Deposited';

    String selectedDamageStatus = booking.damageAmount > 0
        ? (booking.damageStatus.isEmpty ? 'Recorded' : booking.damageStatus)
        : 'No Damage';

    DateTime? refundDate = _parseDate(booking.securityRefundDate);

    DateTime? damageDate = _parseDate(booking.damageDate);

    bool saving = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final securityAmount =
                double.tryParse(securityController.text.trim()) ?? 0;

            final damageAmount =
                double.tryParse(damageController.text.trim()) ?? 0;

            final used = damageAmount <= 0
                ? 0.0
                : damageAmount < securityAmount
                ? damageAmount
                : securityAmount;

            final extra = (damageAmount - used)
                .clamp(0, double.infinity)
                .toDouble();

            return AlertDialog(
              title: const Text('Security & Damage'),

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // =================================================
                    // SECURITY AMOUNT
                    // =================================================
                    TextField(
                      controller: securityController,
                      enabled: !saving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Security Amount',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) {
                        setDialogState(() {});
                      },
                    ),

                    const SizedBox(height: 12),

                    // =================================================
                    // SECURITY STATUS
                    // =================================================
                    DropdownButtonFormField<String>(
                      initialValue: selectedSecurityStatus,
                      decoration: const InputDecoration(
                        labelText: 'Security Status',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Deposited',
                          child: Text('Deposited'),
                        ),
                        DropdownMenuItem(
                          value: 'Returned',
                          child: Text('Returned'),
                        ),
                        DropdownMenuItem(
                          value: 'Not Returned',
                          child: Text('Not Returned'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }

                        setDialogState(() {
                          selectedSecurityStatus = value;

                          if (value == 'Returned') {
                            damageController.clear();

                            noteController.clear();

                            selectedDamageStatus = 'No Damage';

                            damageDate = null;
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 8),

                    // =================================================
                    // REFUND DATE
                    // =================================================
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_month),
                      title: const Text('Refund Date'),
                      subtitle: Text(
                        refundDate == null
                            ? 'Not set'
                            : _formatDate(refundDate!),
                      ),
                      onTap: selectedSecurityStatus == 'Returned'
                          ? () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: refundDate ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );

                              if (picked != null && dialogContext.mounted) {
                                setDialogState(() {
                                  refundDate = picked;
                                });
                              }
                            }
                          : null,
                    ),

                    const Divider(),

                    const SizedBox(height: 8),

                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Damage / Recovery',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // =================================================
                    // DAMAGE AMOUNT
                    // =================================================
                    TextField(
                      controller: damageController,
                      enabled: !saving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Damage Amount',
                        prefixText: '₹ ',
                        hintText: 'Enter any amount',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        final amount = double.tryParse(value.trim()) ?? 0;

                        setDialogState(() {
                          if (amount > 0) {
                            selectedSecurityStatus = 'Not Returned';

                            if (selectedDamageStatus == 'No Damage') {
                              selectedDamageStatus = 'Recorded';
                            }

                            damageDate ??= DateTime.now();
                          } else {
                            selectedDamageStatus = 'No Damage';

                            damageDate = null;
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    // =================================================
                    // DAMAGE STATUS
                    // =================================================
                    DropdownButtonFormField<String>(
                      initialValue: selectedDamageStatus,
                      decoration: const InputDecoration(
                        labelText: 'Damage Status',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'No Damage',
                          child: Text('No Damage'),
                        ),
                        DropdownMenuItem(
                          value: 'Recorded',
                          child: Text('Recorded'),
                        ),
                        DropdownMenuItem(
                          value: 'Recovered',
                          child: Text('Recovered'),
                        ),
                      ],
                      onChanged: damageAmount > 0
                          ? (value) {
                              if (value == null) {
                                return;
                              }

                              setDialogState(() {
                                selectedDamageStatus = value;

                                if (value == 'Recorded') {
                                  selectedSecurityStatus = 'Not Returned';

                                  damageDate ??= DateTime.now();
                                }
                              });
                            }
                          : null,
                    ),

                    const SizedBox(height: 8),

                    // =================================================
                    // DAMAGE DATE
                    // =================================================
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_note),
                      title: const Text('Damage Date'),
                      subtitle: Text(
                        damageDate == null
                            ? 'Not set'
                            : _formatDate(damageDate!),
                      ),
                      onTap: damageAmount > 0
                          ? () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: damageDate ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );

                              if (picked != null && dialogContext.mounted) {
                                setDialogState(() {
                                  damageDate = picked;
                                });
                              }
                            }
                          : null,
                    ),

                    const SizedBox(height: 6),

                    // =================================================
                    // DAMAGE NOTE
                    // =================================================
                    TextField(
                      controller: noteController,
                      enabled: !saving,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Damage Note',
                        hintText: 'Describe the damage or recovery',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // =================================================
                    // DAMAGE SUMMARY
                    // =================================================
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Security Used: '
                            '${formatAmount(used)}',
                          ),

                          const SizedBox(height: 6),

                          Text(
                            'Extra Damage Due: '
                            '${formatAmount(extra)}',
                            style: TextStyle(
                              color: extra > 0 ? Colors.red : Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          if (damageAmount > securityAmount)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                'Damage exceeds the security deposit. The remaining amount is extra damage due.',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('CANCEL'),
                ),

                ElevatedButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          final parsedSecurity =
                              double.tryParse(securityController.text.trim()) ??
                              0;

                          final parsedDamage =
                              double.tryParse(
                                damageController.text.trim().isEmpty
                                    ? '0'
                                    : damageController.text.trim(),
                              ) ??
                              0;

                          if (parsedSecurity < 0 || parsedDamage < 0) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              const SnackBar(
                                content: Text('Amounts cannot be negative.'),
                              ),
                            );
                            return;
                          }

                          if (parsedDamage > 0) {
                            selectedSecurityStatus = 'Not Returned';

                            if (selectedDamageStatus == 'No Damage') {
                              selectedDamageStatus = 'Recorded';
                            }

                            damageDate ??= DateTime.now();
                          }

                          final refundText =
                              selectedSecurityStatus == 'Returned'
                              ? _formatDate(refundDate ?? DateTime.now())
                              : '';

                          final damageDateText = parsedDamage > 0
                              ? _formatDate(damageDate ?? DateTime.now())
                              : '';

                          final noteText = noteController.text.trim();

                          setDialogState(() {
                            saving = true;
                          });

                          final success =
                              await BookingService.updateSecurityDamage(
                                booking: booking,
                                securityAmount: parsedSecurity,
                                securityStatus: selectedSecurityStatus,
                                securityRefundDate: refundText,
                                damageAmount: parsedDamage,
                                damageStatus: parsedDamage > 0
                                    ? selectedDamageStatus
                                    : 'No Damage',
                                damageDate: damageDateText,
                                damageNote: noteText,
                              );

                          if (!dialogContext.mounted) {
                            return;
                          }

                          if (success) {
                            Navigator.pop(dialogContext);

                            if (!mounted) {
                              return;
                            }

                            setState(() {});

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Security and damage details updated.',
                                ),
                              ),
                            );
                          } else {
                            setDialogState(() {
                              saving = false;
                            });

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not update security and damage details.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(saving ? 'SAVING...' : 'SAVE'),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      securityController.dispose();

      damageController.dispose();

      noteController.dispose();
    }
  }

  // ==========================================================
  // DETAIL ROW
  // ==========================================================

  Widget detailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.indigo, size: 21),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),

                const SizedBox(height: 4),

                Text(
                  value.isEmpty ? 'Not provided' : value,
                  maxLines: 8,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PAYMENT DETAIL ROW
  // ==========================================================

  Widget paymentDetailRow(
    String title,
    String value, {
    bool bold = false,
    Color? color,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1.0);

        final stack = constraints.maxWidth < 390 || scale > 1.20;

        final titleStyle = TextStyle(
          fontSize: bold ? 17 : 16,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        );

        final valueStyle = TextStyle(
          fontSize: bold ? 19 : 17,
          fontWeight: FontWeight.bold,
          color: color,
        );

        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: titleStyle,
              ),

              const SizedBox(height: 5),

              Text(
                value,
                maxLines: 4,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: titleStyle,
              ),
            ),

            const SizedBox(width: 12),

            Flexible(
              child: Text(
                value,
                maxLines: 3,
                softWrap: true,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // EDIT BOOKING
  // ==========================================================

  Future<void> editBooking() async {
    if (isTraceUser) {
      _showTraceNotAllowed();
      return;
    }

    final editedBooking = await Navigator.push<Booking>(
      context,
      MaterialPageRoute(
        builder: (context) => EditBookingScreen(booking: booking),
      ),
    );

    if (editedBooking == null) {
      return;
    }

    final success = await BookingService.updateBooking(editedBooking);

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        booking = editedBooking;
      });

      await loadPaymentHistory();

      await loadSecurityDamage();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking updated successfully.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update booking.')),
      );
    }
  }

  // ==========================================================
  // DELETE BOOKING
  // ==========================================================

  Future<void> deleteBooking() async {
    if (isTraceUser) {
      _showTraceNotAllowed();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Booking?'),
        content: Text(
          'Are you sure you want to delete '
          '${booking.receiptNo.isEmpty ? 'this booking' : booking.receiptNo}?\n\n'
          'This will also delete the booking from Google Sheets.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    if (booking.receiptNo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking does not have a receipt number.'),
        ),
      );

      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Deleting booking...')),
          ],
        ),
      ),
    );

    final success = await BookingService.deleteBooking(booking.receiptNo);

    if (!mounted) {
      return;
    }

    Navigator.pop(context);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking deleted successfully.')),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete booking.')),
      );
    }
  }

  // ==========================================================
  // ADD PAYMENT
  // ==========================================================

  Future<void> showAddPaymentDialog() async {
    if (isTraceUser) {
      _showTraceNotAllowed();
      return;
    }

    if (booking.receiptNo.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking does not have a receipt number.'),
        ),
      );
      return;
    }

    if (isPaymentOperationRunning) {
      return;
    }

    final amountController = TextEditingController();
    final noteController = TextEditingController();
    String selectedMethod = 'Cash';
    DateTime selectedDate = DateTime.now();

    try {
      final result = await showDialog<Map<String, String>>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          bool submitting = false;

          return StatefulBuilder(
            builder: (dialogBuildContext, setDialogState) {
              return AlertDialog(
                title: const Text('Add Payment'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Balance: ${formatAmount(paymentHistory?.balance ?? booking.balanceAmount)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: amountController,
                        enabled: !submitting,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Payment Amount',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: selectedMethod,
                        decoration: const InputDecoration(
                          labelText: 'Payment Method',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                          DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                          DropdownMenuItem(
                            value: 'Bank Transfer',
                            child: Text('Bank Transfer'),
                          ),
                          DropdownMenuItem(
                            value: 'Cheque',
                            child: Text('Cheque'),
                          ),
                          DropdownMenuItem(
                            value: 'Other',
                            child: Text('Other'),
                          ),
                        ],
                        onChanged: submitting
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedMethod = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      ListTile(
                        enabled: !submitting,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_month),
                        title: const Text('Payment Date'),
                        subtitle: Text(_formatDate(selectedDate)),
                        onTap: submitting
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: dialogBuildContext,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null && dialogContext.mounted) {
                                  setDialogState(() {
                                    selectedDate = picked;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: noteController,
                        enabled: !submitting,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Note',
                          hintText: 'Optional',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: submitting
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('CANCEL'),
                  ),
                  ElevatedButton.icon(
                    onPressed: submitting
                        ? null
                        : () {
                            final amount = double.tryParse(
                              amountController.text.trim(),
                            );

                            if (amount == null || amount <= 0) {
                              ScaffoldMessenger.of(
                                dialogBuildContext,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Enter a valid payment amount.',
                                  ),
                                ),
                              );
                              return;
                            }

                            final currentBalance =
                                paymentHistory?.balance ??
                                booking.balanceAmount;

                            if (amount > currentBalance + 0.0001) {
                              ScaffoldMessenger.of(
                                dialogBuildContext,
                              ).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Payment cannot be greater than the remaining balance of ${formatAmount(currentBalance)}.',
                                  ),
                                ),
                              );
                              return;
                            }

                            setDialogState(() {
                              submitting = true;
                            });

                            // IMPORTANT: close the dialog BEFORE starting the
                            // network operation. This prevents the dialog's
                            // element tree from being modified while the
                            // parent screen is refreshing.
                            Navigator.pop(dialogContext, {
                              'amount': amount.toString(),
                              'method': selectedMethod,
                              'note': noteController.text.trim(),
                              'paymentDate': _formatDate(selectedDate),
                            });
                          },
                    icon: submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add),
                    label: Text(submitting ? 'PREPARING...' : 'ADD PAYMENT'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == null || !mounted) {
        return;
      }

      final amount = double.tryParse(result['amount'] ?? '');
      if (amount == null || amount <= 0) {
        return;
      }

      await addPayment(
        amount: amount,
        method: result['method'] ?? 'Cash',
        note: result['note'] ?? '',
        paymentDate: result['paymentDate'] ?? _formatDate(DateTime.now()),
      );
    } finally {
      amountController.dispose();
      noteController.dispose();
    }
  }

  // ==========================================================
  // ADD PAYMENT REQUEST
  // ==========================================================

  Future<bool> addPayment({
    required double amount,
    required String method,
    required String note,
    required String paymentDate,
  }) async {
    if (isPaymentOperationRunning) {
      return false;
    }

    if (!mounted) {
      return false;
    }

    setState(() {
      isPaymentOperationRunning = true;
    });

    try {
      final updatedHistory = await PaymentService.addPayment(
        receiptNo: booking.receiptNo,
        amount: amount,
        method: method,
        note: note,
        paymentDate: paymentDate,
      );

      if (!mounted) {
        return false;
      }

      if (updatedHistory == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not add payment.')));

        return false;
      }

      setState(() {
        paymentHistory = updatedHistory;

        booking.totalAmount = updatedHistory.totalAmount;
        booking.totalPaidAmount = updatedHistory.totalPaid;
        booking.balanceAmount = updatedHistory.balance;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment added successfully.')),
      );

      return true;
    } catch (error) {
      if (!mounted) {
        return false;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not add payment: $error')));

      return false;
    } finally {
      if (mounted) {
        setState(() {
          isPaymentOperationRunning = false;
        });
      }
    }
  }

  // ==========================================================
  // PAYMENT SECTION
  // ==========================================================

  Widget buildPaymentSection() {
    if (isLoadingPayments) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xffF5F7FA),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading payment history...'),
          ],
        ),
      );
    }

    final history = paymentHistory;

    final total = history?.totalAmount ?? booking.totalAmount;

    final totalPaid = history?.totalPaid ?? booking.totalPaidAmount;

    final balance = history?.balance ?? booking.balanceAmount;

    final status =
        history?.paymentStatus ??
        (balance <= 0
            ? 'Payment Completed'
            : totalPaid <= 0
            ? 'Payment Pending'
            : 'Partially Paid');

    final payments = history?.payments ?? [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xffF5F7FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          paymentDetailRow('Total Amount', formatAmount(total)),

          const SizedBox(height: 14),

          paymentDetailRow(
            'Total Paid',
            formatAmount(totalPaid),
            color: Colors.green,
          ),

          const SizedBox(height: 14),

          const Divider(),

          const SizedBox(height: 14),

          paymentDetailRow(
            'Balance Amount',
            formatAmount(balance),
            bold: true,
            color: balance > 0 ? Colors.red : Colors.green,
          ),

          const SizedBox(height: 16),

          Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: paymentStatusColor(status).withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              maxLines: 3,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: paymentStatusColor(status),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 20),

          if (payments.isNotEmpty) ...[
            const Text(
              'Payment History',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            ...payments.map(
              (payment) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.indigo.withOpacity(0.10),
                      child: Text(
                        '${payment.paymentNumber}',
                        style: const TextStyle(
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatAmount(payment.amount),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            payment.paymentDate.isEmpty
                                ? 'Date not provided'
                                : payment.paymentDate,
                            maxLines: 2,
                            softWrap: true,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.grey),
                          ),

                          if (payment.method.trim().isNotEmpty)
                            Text(
                              payment.method,
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.grey),
                            ),

                          if (payment.note.trim().isNotEmpty)
                            Text(
                              payment.note,
                              maxLines: 4,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.grey),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            const Text(
              'No payment records found.',
              style: TextStyle(color: Colors.grey),
            ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: _traceLockedAction(
              onTap: _showTraceNotAllowed,
              child: ElevatedButton.icon(
                onPressed: isPaymentOperationRunning || balance <= 0
                    ? null
                    : showAddPaymentDialog,
                icon: const Icon(Icons.add_card),
                label: Text(
                  balance <= 0 ? 'PAYMENT COMPLETED' : 'ADD PAYMENT',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  maxLines: 3,
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  minimumSize: const Size(double.infinity, 52),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isPaymentOperationRunning ? null : loadPaymentHistory,
              icon: const Icon(Icons.refresh),
              label: const Text(
                'REFRESH PAYMENT HISTORY',
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 3,
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                minimumSize: const Size(double.infinity, 52),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // FORWARD TO TENT VENDOR
  // ==========================================================

  void forwardToTentVendor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WhatsAppTentScreen(booking: booking),
      ),
    );
  }

  // ==========================================================
  // PDF CREATION
  // ==========================================================

  Future<Uint8List> createBookingPdf() async {
    final logoData = await rootBundle.load(
      'assets/images/grand_palace_logo.png',
    );

    final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

    final regularFont = await PdfGoogleFonts.notoSansRegular();

    final boldFont = await PdfGoogleFonts.notoSansBold();

    final pdf = pw.Document();

    final currentDate = _formatDate(DateTime.now());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        margin: const pw.EdgeInsets.all(30),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 12),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey600, width: 1.5),
                ),
              ),
              child: pw.Row(
                children: [
                  pw.SizedBox(
                    width: 100,
                    height: 85,
                    child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                  ),

                  pw.SizedBox(width: 15),

                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'THE GRAND PALACE',
                          style: pw.TextStyle(
                            fontSize: 23,
                            fontWeight: pw.FontWeight.bold,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),

                        pw.SizedBox(height: 3),

                        pw.Text(
                          'Marriage Hall / Guest House',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),

                        pw.SizedBox(height: 5),

                        pw.Text(
                          'Bank of Baroda ke saamne, Tehsil Road, Maudaha, District Hamirpur',
                          style: const pw.TextStyle(fontSize: 9),
                          textAlign: pw.TextAlign.center,
                        ),

                        pw.SizedBox(height: 4),

                        pw.Text(
                          'Mob: 8455065663   Tel: 05284359444',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 15),

            pw.Center(
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 7,
                ),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black),
                ),
                child: pw.Text(
                  'BOOKING RECEIPT',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ),

            pw.SizedBox(height: 15),

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Receipt No: ${booking.receiptNo}',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text('Date: $currentDate'),
              ],
            ),

            pw.SizedBox(height: 15),

            pdfSectionTitle('CUSTOMER INFORMATION'),

            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(2.8),
              },
              children: [
                pdfTableRow('Customer Name', booking.customerName),
                pdfTableRow('Mobile No.', booking.mobileNumber),
                pdfTableRow('Address', booking.address),
                pdfTableRow('Aadhaar No.', booking.aadhaarNumber),
              ],
            ),

            pw.SizedBox(height: 15),

            pdfSectionTitle('EVENT INFORMATION'),

            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(1.3),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(1.3),
              },
              children: [
                pw.TableRow(
                  children: [
                    pdfTableCell('Event Type', bold: true),

                    pdfTableCell(booking.eventType),

                    pdfTableCell('Event Date', bold: true),

                    pdfTableCell(booking.eventDate),
                  ],
                ),
              ],
            ),

            pw.SizedBox(height: 15),

            pdfSectionTitle('PAYMENT INFORMATION'),

            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
              },
              children: [
                pdfPaymentRow(
                  'Total Amount',
                  formatAmount(booking.totalAmount),
                ),
                pdfPaymentRow(
                  'Advance Paid',
                  formatAmount(booking.advanceAmount),
                ),
                pdfPaymentRow(
                  'Balance Amount',
                  formatAmount(booking.balanceAmount),
                ),
              ],
            ),

            pw.SizedBox(height: 12),

            pdfSectionTitle('SECURITY DEPOSIT'),

            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
              },
              children: [
                pdfPaymentRow(
                  'Security Amount',
                  formatAmount(booking.securityAmount),
                ),

                pdfPaymentRow('Security Status', booking.securityStatus),

                if (booking.securityRefundDate.trim().isNotEmpty)
                  pdfPaymentRow('Refund Date', booking.securityRefundDate),

                pdfPaymentRow(
                  'Damage Amount',
                  formatAmount(booking.damageAmount),
                ),

                pdfPaymentRow(
                  'Damage Status',
                  booking.damageStatus.isEmpty
                      ? 'No Damage'
                      : booking.damageStatus,
                ),

                if (booking.damageDate.trim().isNotEmpty)
                  pdfPaymentRow('Damage Date', booking.damageDate),

                if (booking.damageNote.trim().isNotEmpty)
                  pdfPaymentRow('Damage Note', booking.damageNote),

                if (booking.damageAmount > 0)
                  pdfPaymentRow('Security Used', formatAmount(securityUsed)),

                if (booking.damageAmount > 0)
                  pdfPaymentRow(
                    'Extra Damage Due',
                    formatAmount(extraDamageDue),
                  ),
              ],
            ),

            pw.SizedBox(height: 12),

            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey500),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Payment Status',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),

                  pw.Text(
                    '${getStatus()}    '
                    '${formatAmount(booking.balanceAmount)}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),

            if (booking.notes.trim().isNotEmpty) ...[
              pw.SizedBox(height: 15),

              pdfSectionTitle('NOTES'),

              pw.SizedBox(height: 8),

              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey500),
                ),
                child: pw.Text(booking.notes),
              ),
            ],

            pw.Spacer(),

            pw.SizedBox(height: 25),

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.SizedBox(width: 130, child: pw.Divider()),
                    pw.Text(
                      'Customer Signature',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),

                pw.Column(
                  children: [
                    pw.SizedBox(width: 130, child: pw.Divider()),
                    pw.Text(
                      'Authorized Signature',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),

            pw.SizedBox(height: 15),

            pw.Container(
              padding: const pw.EdgeInsets.only(top: 8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(color: PdfColors.grey500)),
              ),
              child: pw.Center(
                child: pw.Text(
                  'Thank you for choosing The Grand Palace.',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  // ==========================================================
  // PDF SECTION TITLE
  // ==========================================================

  pw.Widget pdfSectionTitle(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      color: PdfColors.grey200,
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  // ==========================================================
  // PDF TABLE ROW
  // ==========================================================

  pw.TableRow pdfTableRow(String title, String value) {
    return pw.TableRow(
      children: [
        pdfTableCell(title, bold: true),
        pdfTableCell(value.isEmpty ? 'Not provided' : value),
      ],
    );
  }

  // ==========================================================
  // PDF TABLE CELL
  // ==========================================================

  pw.Widget pdfTableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text.isEmpty ? 'Not provided' : text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  // ==========================================================
  // PDF PAYMENT ROW
  // ==========================================================

  pw.TableRow pdfPaymentRow(String title, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(9),
          child: pw.Text(
            title,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ),

        pw.Padding(
          padding: const pw.EdgeInsets.all(9),
          child: pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ),
      ],
    );
  }

  // ==========================================================
  // SHARE BOOKING PDF
  // ==========================================================

  Future<void> shareBookingPdf() async {
    if (isSharingPdf) {
      return;
    }

    if (booking.receiptNo.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking does not have a receipt number.'),
        ),
      );

      return;
    }

    setState(() {
      isSharingPdf = true;
    });

    try {
      final pdfBytes = await createBookingPdf();

      final fileName = 'Booking_${booking.receiptNo.trim()}.pdf';

      final tempDirectory = await getTemporaryDirectory();

      final pdfFileOnDisk = File(
        '${tempDirectory.path}'
        '${Platform.pathSeparator}'
        '$fileName',
      );

      await pdfFileOnDisk.writeAsBytes(pdfBytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              pdfFileOnDisk.path,
              mimeType: 'application/pdf',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          title:
              'Booking Receipt - '
              '${booking.receiptNo}',
          subject:
              'Booking Receipt - '
              '${booking.receiptNo}',
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share booking PDF: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSharingPdf = false;
        });
      }
    }
  }

  // ==========================================================
  // PRINT RECEIPT
  // ==========================================================

  Future<void> printReceipt() async {
    if (isSharingPdf) {
      return;
    }

    if (booking.receiptNo.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking does not have a receipt number.'),
        ),
      );
      return;
    }

    // Create the same receipt PDF, but do not directly open the Android
    // printer service. On phones without a printer service that causes
    // the "No printer" message.
    //
    // The Android share/save sheet lets the user save the PDF, open it
    // in a PDF app, send it, or choose Print if a printer is available.
    setState(() {
      isSharingPdf = true;
    });

    try {
      final pdfBytes = await createBookingPdf();

      final fileName = 'Booking_${booking.receiptNo.trim()}.pdf';

      final tempDirectory = await getTemporaryDirectory();

      final pdfFileOnDisk = File(
        '${tempDirectory.path}'
        '${Platform.pathSeparator}'
        '$fileName',
      );

      await pdfFileOnDisk.writeAsBytes(pdfBytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              pdfFileOnDisk.path,
              mimeType: 'application/pdf',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          title: 'Print Receipt - ${booking.receiptNo}',
          subject: 'Booking Receipt - ${booking.receiptNo}',
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create receipt: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSharingPdf = false;
        });
      }
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Booking Details'),
        ),

        actions: [
          IconButton(
            tooltip: 'Share Booking PDF',
            onPressed: isSharingPdf ? null : shareBookingPdf,
            icon: isSharingPdf
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share),
          ),

          const SizedBox(width: 4),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // =================================================
            // HEADER
            // =================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.indigo,
                borderRadius: BorderRadius.circular(18),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'THE GRAND PALACE',
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    booking.receiptNo.isEmpty
                        ? 'Receipt No: —'
                        : 'Receipt No: '
                              '${booking.receiptNo}',
                    maxLines: 3,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    constraints: const BoxConstraints(maxWidth: 280),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      getStatus(),
                      maxLines: 3,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: getStatusColor(),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // =================================================
            // CUSTOMER
            // =================================================
            const Text(
              'Customer Information',
              maxLines: 3,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 18),

            detailRow(
              icon: Icons.person,
              title: 'Customer Name',
              value: booking.customerName,
            ),

            detailRow(
              icon: Icons.phone,
              title: 'Mobile Number',
              value: booking.mobileNumber,
            ),

            detailRow(
              icon: Icons.home,
              title: 'Address',
              value: booking.address,
            ),

            detailRow(
              icon: Icons.badge,
              title: 'Aadhaar Number',
              value: booking.aadhaarNumber,
            ),

            const SizedBox(height: 2),

            buildAadhaarPhotoTile(),

            const SizedBox(height: 8),

            // =================================================
            // EVENT
            // =================================================
            const Text(
              'Event Information',
              maxLines: 3,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 18),

            detailRow(
              icon: Icons.celebration,
              title: 'Event Type',
              value: booking.eventType,
            ),

            detailRow(
              icon: Icons.calendar_month,
              title: 'Event Date',
              value: booking.eventDate,
            ),

            const SizedBox(height: 8),

            // =================================================
            // PAYMENT
            // =================================================
            const Text(
              'Payment Information',
              maxLines: 3,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 18),

            buildPaymentSection(),

            const SizedBox(height: 25),

            // =================================================
            // SECURITY
            // =================================================
            const Text(
              'Security Deposit',
              maxLines: 3,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xffF5F7FA),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  paymentDetailRow(
                    'Security Amount',
                    formatAmount(booking.securityAmount),
                  ),

                  const SizedBox(height: 14),

                  // =================================================
                  // RESPONSIVE SECURITY STATUS + EDIT BUTTON
                  // =================================================
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final scale = MediaQuery.textScalerOf(context).scale(1.0);

                      if (constraints.maxWidth < 420 || scale > 1.20) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            paymentDetailRow(
                              'Security Status',
                              booking.securityStatus,
                              color: securityStatusColor(),
                            ),

                            const SizedBox(height: 10),

                            Align(
                              alignment: Alignment.centerLeft,
                              child: _traceLockedAction(
                                onTap: _showTraceNotAllowed,
                                child: OutlinedButton.icon(
                                  onPressed: showSecurityDamageDialog,
                                  icon: const Icon(Icons.edit, size: 18),
                                  label: const Text('EDIT SECURITY'),
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: paymentDetailRow(
                              'Security Status',
                              booking.securityStatus,
                              color: securityStatusColor(),
                            ),
                          ),

                          const SizedBox(width: 10),

                          _traceLockedAction(
                            onTap: _showTraceNotAllowed,
                            child: OutlinedButton.icon(
                              onPressed: showSecurityDamageDialog,
                              icon: const Icon(Icons.edit, size: 18),
                              label: const Text('EDIT SECURITY'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  if (booking.securityRefundDate.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),

                    paymentDetailRow('Refund Date', booking.securityRefundDate),
                  ],

                  const Divider(height: 28),

                  // =================================================
                  // DAMAGE
                  // =================================================
                  const Text(
                    'Damage / Recovery',
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  paymentDetailRow(
                    'Damage Amount',
                    formatAmount(booking.damageAmount),
                    color: booking.damageAmount > 0 ? Colors.red : Colors.green,
                  ),

                  const SizedBox(height: 12),

                  paymentDetailRow(
                    'Damage Status',
                    booking.damageStatus.isEmpty
                        ? 'No Damage'
                        : booking.damageStatus,
                  ),

                  if (booking.damageDate.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),

                    paymentDetailRow('Damage Date', booking.damageDate),
                  ],

                  if (booking.damageNote.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),

                    paymentDetailRow('Damage Note', booking.damageNote),
                  ],

                  if (booking.damageAmount > 0) ...[
                    const SizedBox(height: 14),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          paymentDetailRow(
                            'Security Used',
                            formatAmount(securityUsed),
                          ),

                          const SizedBox(height: 10),

                          paymentDetailRow(
                            'Extra Damage Due',
                            formatAmount(extraDamageDue),
                            bold: true,
                            color: extraDamageDue > 0
                                ? Colors.red
                                : Colors.green,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 25),

            // =================================================
            // NOTES
            // =================================================
            if (booking.notes.trim().isNotEmpty) ...[
              const Text(
                'Notes',
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  booking.notes,
                  maxLines: 20,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(height: 25),
            ],

            // =================================================
            // EDIT BOOKING
            // =================================================
            SizedBox(
              width: double.infinity,
              child: _traceLockedAction(
                onTap: _showTraceNotAllowed,
                child: ElevatedButton.icon(
                  onPressed: editBooking,
                  icon: const Icon(Icons.edit),
                  label: const Text(
                    'EDIT BOOKING',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    maxLines: 3,
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    minimumSize: const Size(double.infinity, 52),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // =================================================
            // FORWARD TO TENT VENDOR
            // =================================================
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: forwardToTentVendor,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text(
                  'FORWARD TO TENT VENDOR',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  maxLines: 3,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  minimumSize: const Size(double.infinity, 52),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // =================================================
            // PRINT
            // =================================================
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: printReceipt,
                icon: const Icon(Icons.print),
                label: const Text(
                  'PRINT RECEIPT',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  maxLines: 3,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  minimumSize: const Size(double.infinity, 52),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // =================================================
            // DELETE
            // =================================================
            SizedBox(
              width: double.infinity,
              child: _traceLockedAction(
                onTap: _showTraceNotAllowed,
                child: OutlinedButton.icon(
                  onPressed: deleteBooking,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text(
                    'DELETE BOOKING',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    maxLines: 3,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    minimumSize: const Size(double.infinity, 52),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
