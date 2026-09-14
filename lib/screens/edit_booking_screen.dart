import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/booking.dart';

class EditBookingScreen extends StatefulWidget {
  final Booking booking;

  const EditBookingScreen({super.key, required this.booking});

  @override
  State<EditBookingScreen> createState() => _EditBookingScreenState();
}

class _EditBookingScreenState extends State<EditBookingScreen> {
  late final TextEditingController customerNameController;

  late final TextEditingController mobileController;

  late final TextEditingController addressController;

  late final TextEditingController aadhaarController;

  late final TextEditingController eventDateController;

  late final TextEditingController totalAmountController;

  late final TextEditingController advanceController;

  late final TextEditingController balanceController;

  late final TextEditingController notesController;

  late String selectedEvent;

  // Only GrandPalace_Official can change Total Amount or Advance Paid
  // after a booking has already been created.
  bool canEditAmounts = false;

  final List<String> eventTypes = [
    "Marriage",
    "Engagement",
    "Reception",
    "Tilak",
    "Birthday",
    "Meeting",
    "Other",
  ];

  @override
  void initState() {
    super.initState();

    customerNameController = TextEditingController(
      text: widget.booking.customerName,
    );

    mobileController = TextEditingController(text: widget.booking.mobileNumber);

    addressController = TextEditingController(text: widget.booking.address);

    aadhaarController = TextEditingController(
      text: widget.booking.aadhaarNumber,
    );

    eventDateController = TextEditingController(text: widget.booking.eventDate);

    totalAmountController = TextEditingController(
      text: widget.booking.totalAmount.toStringAsFixed(2),
    );

    advanceController = TextEditingController(
      text: widget.booking.advanceAmount.toStringAsFixed(2),
    );

    balanceController = TextEditingController(
      text: widget.booking.balanceAmount.toStringAsFixed(2),
    );

    notesController = TextEditingController(text: widget.booking.notes);

    selectedEvent = widget.booking.eventType.trim();

    if (!eventTypes.contains(selectedEvent)) {
      selectedEvent = "Other";
    }

    loadAmountEditPermission();
  }

  Future<void> loadAmountEditPermission() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getString('logged_in_user_id') ?? '';

    if (!mounted) {
      return;
    }

    setState(() {
      canEditAmounts = userId == "GrandPalace_Official";
    });
  }

  // ==========================================================
  // CALCULATE BALANCE
  // ==========================================================

  void calculateBalance() {
    final double total =
        double.tryParse(totalAmountController.text.trim()) ?? 0;

    final double advance = double.tryParse(advanceController.text.trim()) ?? 0;

    // Keep any payments already made after the original advance.
    // advanceAmount is the original advance; totalPaidAmount includes
    // every payment. Therefore only the original advance changes here.
    final otherPayments =
        (widget.booking.totalPaidAmount - widget.booking.advanceAmount)
            .clamp(0, double.infinity)
            .toDouble();

    final newTotalPaid = otherPayments + advance;

    double balance = total - newTotalPaid;

    if (balance < 0) {
      balance = 0;
    }

    final String newBalance = balance.toStringAsFixed(2);

    if (balanceController.text != newBalance) {
      balanceController.value = balanceController.value.copyWith(
        text: newBalance,
        selection: TextSelection.collapsed(offset: newBalance.length),
        composing: TextRange.empty,
      );
    }
  }

  // ==========================================================
  // SELECT EVENT DATE
  // ==========================================================

  Future<void> selectEventDate() async {
    DateTime initialDate = DateTime.now();

    final String dateText = eventDateController.text.trim();

    final List<String> parts = dateText.split("/");

    if (parts.length == 3) {
      final int? day = int.tryParse(parts[0].trim());

      final int? month = int.tryParse(parts[1].trim());

      final int? year = int.tryParse(parts[2].trim());

      if (day != null &&
          month != null &&
          year != null &&
          month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31 &&
          year >= 1900 &&
          year <= 2100) {
        final DateTime candidate = DateTime(year, month, day);

        if (candidate.year == year &&
            candidate.month == month &&
            candidate.day == day) {
          initialDate = candidate;
        }
      }
    }

    final DateTime today = DateTime.now();

    if (initialDate.isBefore(DateTime(2020))) {
      initialDate = today;
    }

    if (initialDate.isAfter(DateTime(2100))) {
      initialDate = today;
    }

    final DateTime? selectedDate = await showDatePicker(
      context: context,

      initialDate: initialDate,

      firstDate: DateTime(2020),

      lastDate: DateTime(2100),

      helpText: "SELECT EVENT DATE",

      cancelText: "CANCEL",

      confirmText: "SELECT",
    );

    if (selectedDate == null) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      eventDateController.text =
          "${selectedDate.day.toString().padLeft(2, '0')}/"
          "${selectedDate.month.toString().padLeft(2, '0')}/"
          "${selectedDate.year}";
    });
  }

  // ==========================================================
  // SAVE CHANGES
  // ==========================================================

  void saveChanges() {
    final String customerName = customerNameController.text.trim();

    final String mobile = mobileController.text.trim();

    final String address = addressController.text.trim();

    final String aadhaar = aadhaarController.text.trim();

    final String eventDate = eventDateController.text.trim();

    final double total =
        double.tryParse(totalAmountController.text.trim()) ?? 0;

    final double advance = double.tryParse(advanceController.text.trim()) ?? 0;

    final String notes = notesController.text.trim();

    // ========================================================
    // VALIDATION
    // ========================================================

    if (customerName.isEmpty) {
      showMessage("Please enter customer name.");
      return;
    }

    if (mobile.isEmpty) {
      showMessage("Please enter mobile number.");
      return;
    }

    if (mobile.length != 10) {
      showMessage("Please enter a valid 10-digit mobile number.");
      return;
    }

    if (eventDate.isEmpty) {
      showMessage("Please select event date.");
      return;
    }

    if (total <= 0) {
      showMessage("Please enter a valid total amount.");
      return;
    }

    if (advance < 0) {
      showMessage("Advance amount cannot be negative.");
      return;
    }

    if (advance > total) {
      showMessage("Advance cannot be greater than total amount.");
      return;
    }

    if (aadhaar.isNotEmpty && aadhaar.length != 12) {
      showMessage("Aadhaar number must contain 12 digits.");
      return;
    }

    // Keep any payments already made after the original advance.
    // advanceAmount is the original advance; totalPaidAmount includes
    // every payment. Therefore only the original advance changes here.
    final otherPayments =
        (widget.booking.totalPaidAmount - widget.booking.advanceAmount)
            .clamp(0, double.infinity)
            .toDouble();

    final newTotalPaid = otherPayments + advance;

    double balance = total - newTotalPaid;

    if (balance < 0) {
      balance = 0;
    }

    // ========================================================
    // CREATE A COPY — NEVER MUTATE THE ORIGINAL BOOKING BEFORE
    // GOOGLE SHEETS CONFIRMS THE UPDATE.
    // ========================================================

    final updatedBooking = widget.booking.copyWith(
      customerName: customerName,
      mobileNumber: mobile,
      address: address,
      aadhaarNumber: aadhaar,
      eventType: selectedEvent,
      eventDate: eventDate,
      totalAmount: total,
      advanceAmount: advance,
      balanceAmount: balance,
      totalPaidAmount: newTotalPaid,
      notes: notes,
    );

    // ========================================================
    // RETURN ONLY THE EDITED COPY
    // ========================================================

    if (!mounted) return;

    Navigator.pop(context, updatedBooking);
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
    eventDateController.dispose();
    totalAmountController.dispose();
    advanceController.dispose();
    balanceController.dispose();
    notesController.dispose();

    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Booking")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            // =================================================
            // RECEIPT NUMBER
            // =================================================
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(15),

              decoration: BoxDecoration(
                color: Colors.indigo.withValues(alpha: 0.08),

                borderRadius: BorderRadius.circular(12),
              ),

              child: Row(
                children: [
                  const Icon(Icons.receipt_long, color: Colors.indigo),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      widget.booking.receiptNo.isEmpty
                          ? "Receipt No: —"
                          : "Receipt No: "
                                "${widget.booking.receiptNo}",

                      style: const TextStyle(
                        color: Colors.indigo,

                        fontWeight: FontWeight.bold,

                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // CUSTOMER NAME
            // =================================================
            TextField(
              controller: customerNameController,

              textCapitalization: TextCapitalization.words,

              decoration: const InputDecoration(
                labelText: "Customer Name",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.person),
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // MOBILE
            // =================================================
            TextField(
              controller: mobileController,

              keyboardType: TextInputType.phone,

              maxLength: 10,

              inputFormatters: [FilteringTextInputFormatter.digitsOnly],

              decoration: const InputDecoration(
                labelText: "Mobile Number",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.phone),

                counterText: "",
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // ADDRESS
            // =================================================
            TextField(
              controller: addressController,

              textCapitalization: TextCapitalization.sentences,

              maxLines: 2,

              decoration: const InputDecoration(
                labelText: "Address",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.home),
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // AADHAAR
            // =================================================
            TextField(
              controller: aadhaarController,

              keyboardType: TextInputType.number,

              maxLength: 12,

              inputFormatters: [FilteringTextInputFormatter.digitsOnly],

              decoration: const InputDecoration(
                labelText: "Aadhaar Number",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.badge),

                counterText: "",
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // EVENT TYPE
            // =================================================
            DropdownButtonFormField<String>(
              initialValue: selectedEvent,

              decoration: const InputDecoration(
                labelText: "Event Type",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.celebration),
              ),

              items: eventTypes.map((String event) {
                return DropdownMenuItem<String>(
                  value: event,

                  child: Text(event),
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

            // =================================================
            // EVENT DATE
            // =================================================
            TextField(
              controller: eventDateController,

              readOnly: true,

              onTap: selectEventDate,

              decoration: const InputDecoration(
                labelText: "Event Date",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.calendar_today),

                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // TOTAL AMOUNT
            // =================================================
            TextField(
              controller: totalAmountController,

              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),

              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],

              readOnly: !canEditAmounts,

              onChanged: (_) {
                calculateBalance();
              },

              decoration: InputDecoration(
                labelText: "Total Amount",

                hintText: "Enter total amount",

                border: OutlineInputBorder(),

                prefixIcon: const Icon(Icons.currency_rupee),

                helperText: canEditAmounts
                    ? "Editable by GrandPalace Official"
                    : "Locked. Only GrandPalace Official can edit the amount.",
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // ADVANCE
            // =================================================
            TextField(
              controller: advanceController,

              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),

              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],

              readOnly: !canEditAmounts,

              onChanged: (_) {
                calculateBalance();
              },

              decoration: InputDecoration(
                labelText: "Advance Paid",

                hintText: "Enter advance amount",

                border: OutlineInputBorder(),

                prefixIcon: const Icon(Icons.payments),

                helperText: canEditAmounts
                    ? "Editable by GrandPalace Official"
                    : "Locked. Only GrandPalace Official can edit the amount.",
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // BALANCE
            // =================================================
            TextField(
              controller: balanceController,

              readOnly: true,

              decoration: const InputDecoration(
                labelText: "Balance Amount",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.account_balance_wallet),

                filled: true,

                fillColor: Color(0xffF3F4F6),

                helperText: "Automatically calculated: Total − Advance",
              ),
            ),

            const SizedBox(height: 15),

            // =================================================
            // NOTES
            // =================================================
            TextField(
              controller: notesController,

              textCapitalization: TextCapitalization.sentences,

              maxLines: 3,

              decoration: const InputDecoration(
                labelText: "Notes",

                border: OutlineInputBorder(),

                prefixIcon: Icon(Icons.note),
              ),
            ),

            const SizedBox(height: 30),

            // =================================================
            // SAVE CHANGES
            // =================================================
            SizedBox(
              width: double.infinity,

              height: 55,

              child: ElevatedButton.icon(
                onPressed: saveChanges,

                icon: const Icon(Icons.save),

                label: const Text(
                  "SAVE CHANGES",

                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
