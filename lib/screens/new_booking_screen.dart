import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_language.dart';
import '../models/booking.dart';
import '../services/booking_service.dart';

class NewBookingScreen extends StatefulWidget {
  const NewBookingScreen({super.key});

  @override
  State<NewBookingScreen> createState() => _NewBookingScreenState();
}

class _NewBookingScreenState extends State<NewBookingScreen> {
  // ==========================================================
  // CENTRAL LANGUAGE
  // ==========================================================

  String tr(String english, String hindi) {
    return AppLanguage.text(english, hindi);
  }

  // ==========================================================
  // CONTROLLERS
  // ==========================================================

  final customerNameController = TextEditingController();
  final mobileController = TextEditingController();
  final addressController = TextEditingController();
  final aadhaarController = TextEditingController();
  final totalAmountController = TextEditingController();
  final advanceController = TextEditingController();
  final balanceController = TextEditingController();
  final notesController = TextEditingController();
  final eventDateController = TextEditingController();

  // ==========================================================
  // EVENT
  // ==========================================================

  String selectedEvent = 'Marriage';

  final List<String> eventTypes = [
    'Marriage',
    'Engagement',
    'Reception',
    'Tilak',
    'Birthday',
    'Meeting',
    'Other',
  ];

  DateTime? selectedDate;

  bool isSaving = false;

  // ==========================================================
  // AADHAAR PHOTO
  // ==========================================================

  final ImagePicker imagePicker = ImagePicker();

  XFile? aadhaarPhoto;
  Uint8List? aadhaarPhotoBytes;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    totalAmountController.addListener(calculateBalance);
    advanceController.addListener(calculateBalance);
  }

  // ==========================================================
  // CALCULATE BALANCE
  // ==========================================================

  void calculateBalance() {
    final double total =
        double.tryParse(totalAmountController.text.trim()) ?? 0;

    final double advance = double.tryParse(advanceController.text.trim()) ?? 0;

    double balance = total - advance;

    if (balance < 0) {
      balance = 0;
    }

    final String newBalance = balance.toStringAsFixed(2);

    if (balanceController.text != newBalance) {
      balanceController.text = newBalance;
    }
  }

  // ==========================================================
  // FORMAT DATE
  // ==========================================================

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // ==========================================================
  // PARSE DATE
  // ==========================================================

  DateTime? parseDate(String value) {
    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    final parts = text.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0].trim());
      final month = int.tryParse(parts[1].trim());
      final year = int.tryParse(parts[2].trim());

      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }

    return DateTime.tryParse(text);
  }

  // ==========================================================
  // DATE PICKER
  // ==========================================================

  Future<void> selectEventDate() async {
    final DateTime now = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      helpText: tr('SELECT EVENT DATE', 'इवेंट की तारीख चुनें'),
      cancelText: tr('CANCEL', 'रद्द करें'),
      confirmText: tr('SELECT', 'चुनें'),
    );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      selectedDate = picked;
      eventDateController.text = formatDate(picked);
    });
  }

  // ==========================================================
  // PICK AADHAAR PHOTO
  // ==========================================================

  Future<void> chooseAadhaarPhoto() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  tr('Aadhaar Photo', 'आधार फोटो'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  tr(
                    'Choose how to attach the Aadhaar photo.',
                    'आधार फोटो जोड़ने का तरीका चुनें।',
                  ),
                ),
              ),

              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: Text(tr('Take Photo', 'फोटो लें')),
                onTap: () {
                  Navigator.pop(sheetContext, ImageSource.camera);
                },
              ),

              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(tr('Choose from Gallery', 'गैलरी से चुनें')),
                onTap: () {
                  Navigator.pop(sheetContext, ImageSource.gallery);
                },
              ),

              if (aadhaarPhoto != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(tr('Remove Photo', 'फोटो हटाएँ')),
                  onTap: () {
                    Navigator.pop(sheetContext);

                    if (!mounted) {
                      return;
                    }

                    setState(() {
                      aadhaarPhoto = null;
                      aadhaarPhotoBytes = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );

    if (source == null) {
      return;
    }

    try {
      final XFile? picked = await imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 75,
      );

      if (picked == null) {
        return;
      }

      final Uint8List bytes = await picked.readAsBytes();

      if (!mounted) {
        return;
      }

      setState(() {
        aadhaarPhoto = picked;
        aadhaarPhotoBytes = bytes;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      showMessage(
        tr(
          'Could not select Aadhaar photo: $error',
          'आधार फोटो चुन नहीं सके: $error',
        ),
      );
    }
  }

  // ==========================================================
  // AADHAAR PHOTO SECTION
  // ==========================================================

  Widget buildAadhaarPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: isSaving ? null : chooseAadhaarPhoto,
          icon: const Icon(Icons.add_a_photo),
          label: Text(
            aadhaarPhoto == null
                ? tr('ADD AADHAAR PHOTO', 'आधार फोटो जोड़ें')
                : tr('CHANGE AADHAAR PHOTO', 'आधार फोटो बदलें'),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),

        if (aadhaarPhotoBytes != null) ...[
          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xffF5F7FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Aadhaar photo attached', 'आधार फोटो संलग्न है'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    aadhaarPhotoBytes!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.contain,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  tr(
                    'This photo is stored only for viewing from Booking Details. It is not used in receipts or PDFs.',
                    'यह फोटो केवल बुकिंग विवरण से देखने के लिए सुरक्षित की जाती है। इसका उपयोग रसीद या PDF में नहीं किया जाता।',
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ==========================================================
  // CHECK DATE CONFLICT
  // ==========================================================

  Future<bool> checkDateConflict() async {
    final DateTime? selected = parseDate(eventDateController.text);

    if (selected == null) {
      return false;
    }

    try {
      final List<Booking> existingBookings =
          await BookingService.loadBookings();

      final List<Booking> conflicts = [];

      for (final Booking booking in existingBookings) {
        final DateTime? existingDate = parseDate(booking.eventDate);

        if (existingDate == null) {
          continue;
        }

        final bool sameDate =
            existingDate.year == selected.year &&
            existingDate.month == selected.month &&
            existingDate.day == selected.day;

        if (sameDate) {
          conflicts.add(booking);
        }
      }

      if (conflicts.isEmpty) {
        return false;
      }

      if (!mounted) {
        return true;
      }

      final bool? continueSaving = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.red),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr('Date Already Booked', 'यह तारीख पहले से बुक है'),
                  ),
                ),
              ],
            ),

            content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr('There is already a booking on', 'इस तारीख पर पहले से एक बुकिंग है')} ${eventDateController.text}.',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 15),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.red.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        children: [
                          ...conflicts.map((Booking booking) {
                            return Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.red,
                                    child: Icon(
                                      Icons.event,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),

                                  const SizedBox(width: 10),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          booking.customerName.trim().isEmpty
                                              ? tr(
                                                  'Unknown Customer',
                                                  'अज्ञात ग्राहक',
                                                )
                                              : booking.customerName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),

                                        const SizedBox(height: 3),

                                        Text(
                                          '${booking.eventType} • '
                                          '${booking.eventDate}',
                                          style: const TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),

                                        if (booking.receiptNo.trim().isNotEmpty)
                                          Text(
                                            booking.receiptNo,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 15),

                    Text(
                      tr(
                        'Normally only one event should be booked for the same date.',
                        'सामान्यतः एक ही तारीख पर केवल एक इवेंट बुक होना चाहिए।',
                      ),
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      tr(
                        'You can cancel and choose another date, or continue if this is intentionally allowed.',
                        'आप तारीख बदल सकते हैं, या यदि यह जानबूझकर अनुमति दी गई है तो आगे बढ़ सकते हैं।',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: Text(tr('CHANGE DATE', 'तारीख बदलें')),
              ),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: Text(tr('SAVE ANYWAY', 'फिर भी सेव करें')),
              ),
            ],
          );
        },
      );

      return continueSaving == true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not check booking date: $error',
                'बुकिंग की तारीख जाँच नहीं सके: $error',
              ),
            ),
          ),
        );
      }

      // Do not block saving if the conflict check itself fails.
      return false;
    }
  }

  // ==========================================================
  // SAVE BOOKING
  // ==========================================================

  Future<void> saveBooking() async {
    if (isSaving) {
      return;
    }

    FocusScope.of(context).unfocus();

    final String customerName = customerNameController.text.trim();

    final String mobile = mobileController.text.trim();

    final String address = addressController.text.trim();

    final String aadhaar = aadhaarController.text.trim();

    final String eventDate = eventDateController.text.trim();

    final double total =
        double.tryParse(totalAmountController.text.trim()) ?? 0;

    final double advance = double.tryParse(advanceController.text.trim()) ?? 0;

    final double balance = double.tryParse(balanceController.text.trim()) ?? 0;

    final String notes = notesController.text.trim();

    // ========================================================
    // VALIDATION
    // ========================================================

    if (customerName.isEmpty) {
      showMessage(
        tr('Please enter customer name.', 'कृपया ग्राहक का नाम दर्ज करें।'),
      );
      return;
    }

    if (mobile.isEmpty) {
      showMessage(
        tr('Please enter mobile number.', 'कृपया मोबाइल नंबर दर्ज करें।'),
      );
      return;
    }

    if (eventDate.isEmpty) {
      showMessage(
        tr('Please select event date.', 'कृपया इवेंट की तारीख चुनें।'),
      );
      return;
    }

    if (total <= 0) {
      showMessage(
        tr(
          'Please enter a valid total amount.',
          'कृपया सही कुल राशि दर्ज करें।',
        ),
      );
      return;
    }

    if (advance < 0) {
      showMessage(
        tr(
          'Advance amount cannot be negative.',
          'एडवांस राशि ऋणात्मक नहीं हो सकती।',
        ),
      );
      return;
    }

    if (advance > total) {
      showMessage(
        tr(
          'Advance cannot be greater than total amount.',
          'एडवांस कुल राशि से अधिक नहीं हो सकता।',
        ),
      );
      return;
    }

    // ========================================================
    // DATE CONFLICT CHECK
    // ========================================================

    setState(() {
      isSaving = true;
    });

    final bool dateConflictWarning = await checkDateConflict();

    if (!mounted) {
      return;
    }

    bool shouldContinue = true;

    try {
      final List<Booking> existingBookings =
          await BookingService.loadBookings();

      final DateTime? selected = parseDate(eventDate);

      if (selected != null) {
        final List<Booking> conflicts = existingBookings.where((
          Booking booking,
        ) {
          final DateTime? existing = parseDate(booking.eventDate);

          if (existing == null) {
            return false;
          }

          return existing.year == selected.year &&
              existing.month == selected.month &&
              existing.day == selected.day;
        }).toList();

        if (conflicts.isNotEmpty && !dateConflictWarning) {
          shouldContinue = false;
        }
      }
    } catch (_) {
      // Do not block saving because the second conflict
      // verification failed.
      shouldContinue = true;
    }

    if (!shouldContinue) {
      setState(() {
        isSaving = false;
      });
      return;
    }

    // ========================================================
    // SAVING DIALOG
    // ========================================================

    if (mounted) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            content: Row(
              children: [
                const SizedBox(
                  width: 25,
                  height: 25,
                  child: CircularProgressIndicator(),
                ),

                const SizedBox(width: 20),

                Expanded(
                  child: Text(
                    tr('Saving booking...', 'बुकिंग सेव हो रही है...'),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    // ========================================================
    // CREATE BOOKING
    // ========================================================

    final Booking booking = Booking(
      customerName: customerName,
      mobileNumber: mobile,
      address: address,
      aadhaarNumber: aadhaar,
      eventType: selectedEvent,
      eventDate: eventDate,
      totalAmount: total,
      advanceAmount: advance,
      balanceAmount: balance,
      notes: notes,
    );

    // ========================================================
    // SAVE TO GOOGLE SHEETS
    // ========================================================

    final bool success = await BookingService.addBooking(booking);

    if (!mounted) {
      return;
    }

    setState(() {
      isSaving = false;
    });

    // Close saving dialog.
    Navigator.pop(context);

    // ========================================================
    // SUCCESS
    // ========================================================

    if (success) {
      // ======================================================
      // AADHAAR PHOTO UPLOAD
      //
      // Booking saving is independent of photo upload.
      // Therefore the user gets the booking confirmation
      // without waiting for Google Drive.
      // ======================================================

      if (aadhaarPhotoBytes != null && booking.receiptNo.trim().isNotEmpty) {
        final Uint8List photoBytes = aadhaarPhotoBytes!;

        final String extension =
            (aadhaarPhoto?.name ?? '').toLowerCase().endsWith('.png')
            ? 'png'
            : 'jpg';

        BookingService.uploadAadhaarPhoto(
              receiptNo: booking.receiptNo,
              bytes: photoBytes,
              fileName: 'Aadhaar_${booking.receiptNo}.$extension',
              mimeType: extension == 'png' ? 'image/png' : 'image/jpeg',
            )
            .then((bool uploaded) {
              if (!uploaded) {
                debugPrint(
                  'Aadhaar photo upload did not complete. '
                  'It can be retried from Booking Details.',
                );
              }
            })
            .catchError((Object error) {
              debugPrint('Background Aadhaar photo upload error: $error');
            });
      }

      if (!mounted) {
        return;
      }

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),

                const SizedBox(width: 10),

                Expanded(child: Text(tr('Booking Saved', 'बुकिंग सेव हो गई'))),
              ],
            ),

            content: Text(
              booking.receiptNo.isEmpty
                  ? tr(
                      'Booking has been saved successfully.',
                      'बुकिंग सफलतापूर्वक सेव हो गई है।',
                    )
                  : '${tr('Booking saved successfully.', 'बुकिंग सफलतापूर्वक सेव हो गई।')}\n\n'
                        '${tr('Receipt No:', 'रसीद नंबर:')} ${booking.receiptNo}',
            ),

            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.pop(context, true);
                },
                child: Text(tr('OK', 'ठीक है')),
              ),
            ],
          );
        },
      );
    } else {
      showMessage(
        tr(
          'Could not save booking. Please check your internet connection.',
          'बुकिंग सेव नहीं हो सकी। कृपया अपना इंटरनेट कनेक्शन जाँचें।',
        ),
      );
    }
  }

  // ==========================================================
  // MESSAGE
  // ==========================================================

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    customerNameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    aadhaarController.dispose();
    totalAmountController.dispose();
    advanceController.dispose();
    balanceController.dispose();
    notesController.dispose();
    eventDateController.dispose();

    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.notifier,
      builder: (context, locale, child) {
        return Scaffold(
          backgroundColor: const Color(0xffF5F7FA),

          appBar: AppBar(title: Text(tr('New Booking', 'नई बुकिंग'))),

          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                // ==================================================
                // CUSTOMER NAME
                // ==================================================
                TextField(
                  controller: customerNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: tr('Customer Name', 'ग्राहक का नाम'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.person),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // MOBILE
                // ==================================================
                TextField(
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: InputDecoration(
                    labelText: tr('Mobile Number', 'मोबाइल नंबर'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.phone),
                    counterText: '',
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // ADDRESS
                // ==================================================
                TextField(
                  controller: addressController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: tr('Address', 'पता'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.home),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // AADHAAR NUMBER
                // ==================================================
                TextField(
                  controller: aadhaarController,
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  decoration: InputDecoration(
                    labelText: tr('Aadhaar Number', 'आधार नंबर'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.badge),
                    counterText: '',
                  ),
                ),

                const SizedBox(height: 10),

                // ==================================================
                // AADHAAR PHOTO
                // ==================================================
                buildAadhaarPhotoSection(),

                const SizedBox(height: 15),

                // ==================================================
                // EVENT TYPE
                // ==================================================
                DropdownButtonFormField<String>(
                  initialValue: selectedEvent,

                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: tr('Event Type', 'इवेंट का प्रकार'),
                    prefixIcon: const Icon(Icons.celebration),
                  ),

                  items: eventTypes.map((String event) {
                    final Map<String, String> hindiNames = {
                      'Marriage': 'विवाह',
                      'Engagement': 'सगाई',
                      'Reception': 'रिसेप्शन',
                      'Tilak': 'तिलक',
                      'Birthday': 'जन्मदिन',
                      'Meeting': 'मीटिंग',
                      'Other': 'अन्य',
                    };

                    return DropdownMenuItem<String>(
                      value: event,
                      child: Text(tr(event, hindiNames[event] ?? event)),
                    );
                  }).toList(),

                  onChanged: (String? value) {
                    if (value == null) {
                      return;
                    }

                    setState(() {
                      selectedEvent = value;
                    });
                  },
                ),

                const SizedBox(height: 15),

                // ==================================================
                // EVENT DATE
                // ==================================================
                TextField(
                  controller: eventDateController,
                  readOnly: true,
                  onTap: selectEventDate,
                  decoration: InputDecoration(
                    labelText: tr('Event Date', 'इवेंट की तारीख'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.calendar_today),
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // TOTAL AMOUNT
                // ==================================================
                TextField(
                  controller: totalAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: tr('Total Amount', 'कुल राशि'),
                    hintText: tr('Enter total amount', 'कुल राशि दर्ज करें'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.currency_rupee),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // ADVANCE
                // ==================================================
                TextField(
                  controller: advanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: tr('Advance Paid', 'एडवांस भुगतान'),
                    hintText: tr(
                      'Enter advance amount',
                      'एडवांस राशि दर्ज करें',
                    ),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.payments),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // BALANCE
                // ==================================================
                TextField(
                  controller: balanceController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: tr('Balance Amount', 'बाकी राशि'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.account_balance_wallet),
                    filled: true,
                    fillColor: const Color(0xffF3F4F6),
                    helperText: tr(
                      'Automatically calculated: Total − Advance',
                      'स्वचालित गणना: कुल राशि − एडवांस',
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // NOTES
                // ==================================================
                TextField(
                  controller: notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr('Notes', 'नोट्स'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.note),
                  ),
                ),

                const SizedBox(height: 30),

                // ==================================================
                // SAVE BUTTON
                // ==================================================
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: isSaving ? null : saveBooking,

                    icon: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save),

                    label: Text(
                      isSaving
                          ? tr('CHECKING...', 'जाँच हो रही है...')
                          : tr('SAVE BOOKING', 'बुकिंग सेव करें'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}
