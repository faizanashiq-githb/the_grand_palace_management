import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_language.dart';
import '../models/booking.dart';
import '../services/booking_service.dart';
import '../services/payment_service.dart';

import 'login_screen.dart';
import 'new_booking_screen.dart';
import 'booking_list_screen.dart';
import 'booking_details_screen.dart';
import 'calendar_screen.dart';
import 'reports_screen.dart';
import 'analytics_screen.dart';
import 'customers_screen.dart';
import 'settings_screen.dart';
import 'whatsapp_tent_screen.dart';
import 'vendors_screen.dart';

// ==========================================================
// PAYMENT REMINDER ITEM
// ==========================================================

class PaymentReminderItem {
  final Booking booking;
  final dynamic history;

  PaymentReminderItem({required this.booking, required this.history});
}

// ==========================================================
// DASHBOARD SCREEN
// ==========================================================

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ==========================================================
  // DATA
  // ==========================================================

  List<Booking> bookings = [];

  bool isLoading = true;

  bool isLoadingPaymentReminders = false;

  double totalIncome = 0;

  double totalAdvance = 0;

  double totalBalance = 0;

  int totalCustomers = 0;

  List<PaymentReminderItem> paymentReminders = [];

  // ==========================================================
  // GRAND PALACE TITANIUM / WARNING COLORS
  // ==========================================================

  static const Color titanium = Color(0xff68727C);

  static const Color titaniumDark = Color(0xff3E474F);

  static const Color titaniumLight = Color(0xffAEB7BF);

  static const Color titaniumVeryLight = Color(0xffEEF1F4);

  static const Color silver = Color(0xffD9DEE3);

  static const Color white = Color(0xffffffff);

  static const Color black = Color(0xff20252A);

  static const Color greyText = Color(0xff687078);

  static const Color border = Color(0xffD5DADF);

  static const Color blue = Color(0xff1769E0);

  static const Color blueDark = Color(0xff0D47A1);

  static const Color red = Color(0xffD32F2F);

  static const Color redDark = Color(0xffA61B1B);

  static const Color redLight = Color(0xffffeeee);

  static const Color orange = Color(0xffE88922);

  // ==========================================================
  // LANGUAGE
  // ==========================================================

  String text(String english, String hindi) {
    return AppLanguage.text(english, hindi);
  }

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  Future<void> logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(text("Logout", "लॉगआउट")),
          content: Text(
            text(
              "Are you sure you want to logout?",
              "क्या आप लॉगआउट करना चाहते हैं?",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(text("CANCEL", "रद्द करें")),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(text("LOGOUT", "लॉगआउट")),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('logged_in_user_id');
    await prefs.remove('logged_in_user_name');
    await prefs.remove('session_token');

    await prefs.remove('remembered_user_id');
    await prefs.remove('remember_me');

    if (!mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ==========================================================
  // LOAD DASHBOARD
  // ==========================================================

  Future<void> loadDashboard() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final loadedBookings = await BookingService.loadBookings();

      if (!mounted) {
        return;
      }

      double income = 0;
      double advance = 0;
      double balance = 0;

      final Set<String> customers = {};

      for (final booking in loadedBookings) {
        income += booking.totalAmount;
        advance += booking.advanceAmount;
        balance += booking.balanceAmount;

        if (booking.mobileNumber.trim().isNotEmpty) {
          customers.add(booking.mobileNumber.trim());
        } else if (booking.customerName.trim().isNotEmpty) {
          customers.add(booking.customerName.trim());
        }
      }

      setState(() {
        bookings = loadedBookings;
        totalIncome = income;
        totalAdvance = advance;
        totalBalance = balance;
        totalCustomers = customers.length;
        isLoading = false;
      });

      loadPaymentReminders(loadedBookings);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        isLoadingPaymentReminders = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${text("Could not load dashboard", "डैशबोर्ड लोड नहीं हो सका")}: $error',
          ),
        ),
      );
    }
  }

  // ==========================================================
  // PAYMENT REMINDERS
  // ==========================================================

  Future<void> loadPaymentReminders(List<Booking> loadedBookings) async {
    if (!mounted) {
      return;
    }

    setState(() {
      isLoadingPaymentReminders = true;
    });

    final bookingsWithBalance = loadedBookings
        .where(
          (booking) =>
              booking.receiptNo.trim().isNotEmpty && booking.balanceAmount > 0,
        )
        .toList();

    try {
      final histories = await Future.wait(
        bookingsWithBalance.map((booking) async {
          try {
            final history = await PaymentService.getPaymentHistory(
              booking.receiptNo,
            );

            return PaymentReminderItem(booking: booking, history: history);
          } catch (_) {
            return null;
          }
        }),
      );

      final List<PaymentReminderItem> reminders = [];

      for (final item in histories) {
        if (item == null) {
          continue;
        }

        if (shouldShowPaymentReminder(item.history)) {
          reminders.add(item);
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        paymentReminders = reminders;
        isLoadingPaymentReminders = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        paymentReminders = [];
        isLoadingPaymentReminders = false;
      });
    }
  }

  // ==========================================================
  // PAYMENT REMINDER LOGIC
  // ==========================================================

  bool shouldShowPaymentReminder(dynamic history) {
    if (history == null) {
      return false;
    }

    if (history.balance <= 0) {
      return false;
    }

    if (history.payments.isEmpty) {
      return false;
    }

    final DateTime? lastPaymentDate = getLastPaymentDate(history);

    if (lastPaymentDate == null) {
      return false;
    }

    final now = DateTime.now();

    final difference = DateTime(now.year, now.month, now.day).difference(
      DateTime(
        lastPaymentDate.year,
        lastPaymentDate.month,
        lastPaymentDate.day,
      ),
    );

    return difference.inDays >= 7;
  }

  // ==========================================================
  // LAST PAYMENT DATE
  // ==========================================================

  DateTime? getLastPaymentDate(dynamic history) {
    DateTime? latest;

    for (final payment in history.payments) {
      final parsed = parsePaymentDate(payment.paymentDate);

      if (parsed == null) {
        continue;
      }

      if (latest == null || parsed.isAfter(latest)) {
        latest = parsed;
      }
    }

    return latest;
  }

  // ==========================================================
  // PARSE PAYMENT DATE
  // ==========================================================

  DateTime? parsePaymentDate(String value) {
    final textValue = value.trim();

    if (textValue.isEmpty) {
      return null;
    }

    final slashParts = textValue.split('/');

    if (slashParts.length == 3) {
      final day = int.tryParse(slashParts[0].trim());

      final month = int.tryParse(slashParts[1].trim());

      final year = int.tryParse(slashParts[2].trim());

      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }

    return DateTime.tryParse(textValue);
  }

  // ==========================================================
  // DAYS SINCE LAST PAYMENT
  // ==========================================================

  int getDaysSinceLastPayment(dynamic history) {
    final lastPayment = getLastPaymentDate(history);

    if (lastPayment == null) {
      return 0;
    }

    final now = DateTime.now();

    return DateTime(now.year, now.month, now.day)
        .difference(
          DateTime(lastPayment.year, lastPayment.month, lastPayment.day),
        )
        .inDays;
  }

  // ==========================================================
  // REMINDER LEVEL
  // ==========================================================

  String getReminderLevel(dynamic history) {
    final days = getDaysSinceLastPayment(history);

    if (days >= 21) {
      return text("URGENT", "अति आवश्यक");
    }

    if (days >= 14) {
      return text("HIGH", "महत्वपूर्ण");
    }

    return text("REMINDER", "रिमाइंडर");
  }

  // ==========================================================
  // REMINDER COLOR
  // ==========================================================

  Color getReminderColor(dynamic history) {
    final days = getDaysSinceLastPayment(history);

    if (days >= 21) {
      return redDark;
    }

    if (days >= 14) {
      return orange;
    }

    return red;
  }

  // ==========================================================
  // FORMAT AMOUNT
  // ==========================================================

  String formatAmount(double amount) {
    return "₹${amount.toStringAsFixed(0)}";
  }

  // ==========================================================
  // STAT CARD
  // ==========================================================

  Widget buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.18),
                  color.withValues(alpha: 0.06),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: greyText, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: black,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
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
  // QUICK BUTTON
  //
  // ORIGINAL COLORS PRESERVED
  // ==========================================================

  Widget quickButton(
    IconData icon,
    String textValue,
    Color color,
    VoidCallback onTap,
  ) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 155, maxWidth: 220),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Flexible(
          child: Text(
            textValue,
            textAlign: TextAlign.center,
            softWrap: true,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // OPEN EXACT BOOKING
  // ==========================================================

  Future<void> openBooking(Booking booking) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BookingDetailsScreen(booking: booking)),
    );

    if (!mounted) {
      return;
    }

    await loadDashboard();
  }

  // ==========================================================
  // LATEST BOOKING
  // BLUE / TITANIUM STYLE
  // ==========================================================

  Widget buildLatestBookingCard() {
    if (bookings.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Text(
          text("No bookings available yet.", "अभी कोई बुकिंग उपलब्ध नहीं है।"),
          style: const TextStyle(color: greyText),
        ),
      );
    }

    final Booking latest = bookings.last;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        openBooking(latest);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [blueDark, blue, titanium],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x260D47A1),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white24,
              child: Icon(Icons.event, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text("LATEST BOOKING", "नवीनतम बुकिंग"),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    latest.customerName.trim().isEmpty
                        ? text("Unknown Customer", "अज्ञात ग्राहक")
                        : latest.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "${latest.eventType} • ${latest.eventDate}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  latest.receiptNo.isEmpty ? "—" : latest.receiptNo,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  formatAmount(latest.totalAmount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // EVENT DATE PARSER
  // ==========================================================

  DateTime? parseEventDate(String value) {
    final textValue = value.trim();

    if (textValue.isEmpty) {
      return null;
    }

    final parts = textValue.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0].trim());

      final month = int.tryParse(parts[1].trim());

      final year = int.tryParse(parts[2].trim());

      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }

    return DateTime.tryParse(textValue);
  }

  // ==========================================================
  // UPCOMING EVENTS
  // ==========================================================

  List<Booking> getUpcomingEvents() {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    final upcoming = bookings.where((booking) {
      final date = parseEventDate(booking.eventDate);

      if (date == null) {
        return false;
      }

      final normalized = DateTime(date.year, date.month, date.day);

      return !normalized.isBefore(today);
    }).toList();

    upcoming.sort((a, b) {
      final dateA = parseEventDate(a.eventDate);
      final dateB = parseEventDate(b.eventDate);

      if (dateA == null && dateB == null) {
        return 0;
      }

      if (dateA == null) {
        return 1;
      }

      if (dateB == null) {
        return -1;
      }

      return dateA.compareTo(dateB);
    });

    return upcoming.take(2).toList();
  }

  // ==========================================================
  // UPCOMING EVENT CARD
  // RED WARNING STYLE
  // ==========================================================

  Widget buildUpcomingEventCard(Booking booking) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        openBooking(booking);
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [redDark, red, Color(0xffE45A5A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26D32F2F),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white24,
              child: Icon(Icons.event_available, color: Colors.white, size: 29),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text("UPCOMING EVENT", "आगामी कार्यक्रम"),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    booking.customerName.trim().isEmpty
                        ? text("Unknown Customer", "अज्ञात ग्राहक")
                        : booking.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "${booking.eventType} • ${booking.eventDate}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  booking.receiptNo.isEmpty ? "—" : booking.receiptNo,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 5),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: 15,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // PAYMENT REMINDER SECTION
  // ==========================================================

  Widget buildPaymentReminderSection() {
    if (isLoadingPaymentReminders) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text(
                  "Checking payment reminders...",
                  "भुगतान रिमाइंडर जाँचे जा रहे हैं...",
                ),
                style: const TextStyle(color: greyText),
              ),
            ),
          ],
        ),
      );
    }

    if (paymentReminders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: titaniumVeryLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: titaniumLight),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 21,
              backgroundColor: titanium,
              child: Icon(Icons.check, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text(
                  "No payment reminders right now.",
                  "अभी कोई भुगतान रिमाइंडर नहीं है।",
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: black,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: redLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: red.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 21,
                backgroundColor: red,
                child: Icon(
                  Icons.notifications_active,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "${text("Payment Reminders", "भुगतान रिमाइंडर")} "
                  "(${paymentReminders.length})",
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...paymentReminders.map(buildPaymentReminderCard),
        ],
      ),
    );
  }

  // ==========================================================
  // PAYMENT REMINDER CARD
  // ==========================================================

  Widget buildPaymentReminderCard(PaymentReminderItem item) {
    final booking = item.booking;
    final history = item.history;

    final days = getDaysSinceLastPayment(history);
    final level = getReminderLevel(history);
    final color = getReminderColor(history);

    final lastPayment = getLastPaymentDate(history);

    final lastPaymentText = lastPayment == null
        ? text("Unknown", "अज्ञात")
        : "${lastPayment.day.toString().padLeft(2, '0')}/"
              "${lastPayment.month.toString().padLeft(2, '0')}/"
              "${lastPayment.year}";

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.customerName.trim().isEmpty
                          ? text("Unknown Customer", "अज्ञात ग्राहक")
                          : booking.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${booking.eventType} • ${booking.eventDate}",
                      style: const TextStyle(color: greyText, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${text("Balance", "बकाया")}: "
                      "${formatAmount(history.balance)}",
                      style: const TextStyle(
                        color: red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "${text("Last payment", "अंतिम भुगतान")}: "
                      "$lastPaymentText • "
                      "$days "
                      "${text("days ago", "दिन पहले")}",
                      style: const TextStyle(color: greyText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  level,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    openBooking(booking);
                  },
                  icon: const Icon(Icons.visibility, size: 17),
                  label: Text(text("VIEW", "देखें")),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    openBooking(booking);
                  },
                  icon: const Icon(Icons.add_card, size: 17),
                  label: Text(text("PAY", "भुगतान")),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 48,
                height: 40,
                child: OutlinedButton(
                  onPressed: () {
                    openTentVendorForBooking(booking);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: red,
                    side: const BorderSide(color: red),
                    backgroundColor: redLight,
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.chat, size: 19),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // OPEN TENT VENDOR
  // ==========================================================

  Future<void> openTentVendorForBooking(Booking booking) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WhatsAppTentScreen(booking: booking)),
    );

    if (!mounted) {
      return;
    }

    await loadDashboard();
  }

  // ==========================================================
  // RECENT BOOKING CARD
  // ==========================================================

  Widget recentBookingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: const CircleAvatar(
          backgroundColor: titanium,
          child: Icon(Icons.event, color: Colors.white),
        ),
        title: Text(
          booking.customerName.trim().isEmpty
              ? text("Unknown Customer", "अज्ञात ग्राहक")
              : booking.customerName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, color: black),
        ),
        subtitle: Text("${booking.eventType} • ${booking.eventDate}"),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              booking.receiptNo.isEmpty ? "—" : booking.receiptNo,
              style: const TextStyle(fontSize: 11, color: greyText),
            ),
            const SizedBox(height: 3),
            Text(
              formatAmount(booking.totalAmount),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: titaniumDark,
              ),
            ),
          ],
        ),
        onTap: () {
          openBooking(booking);
        },
      ),
    );
  }

  // ==========================================================
  // TENT VENDOR SELECTOR
  // ==========================================================

  Future<void> openTentWalaWhatsApp() async {
    if (bookings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            text(
              "There are no bookings available.",
              "कोई बुकिंग उपलब्ध नहीं है।",
            ),
          ),
        ),
      );

      return;
    }

    final selectedBooking = await showDialog<Booking>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(text("Select Booking", "बुकिंग चुनें")),
          content: SizedBox(
            width: 450,
            height: 400,
            child: ListView.builder(
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final booking = bookings[bookings.length - 1 - index];

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: titanium,
                      child: Icon(Icons.event, color: Colors.white),
                    ),
                    title: Text(
                      booking.customerName.trim().isEmpty
                          ? text("Unknown Customer", "अज्ञात ग्राहक")
                          : booking.customerName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      "${booking.eventType} • "
                      "${booking.eventDate}",
                    ),
                    trailing: Text(
                      booking.receiptNo.isEmpty ? "—" : booking.receiptNo,
                      style: const TextStyle(fontSize: 12, color: greyText),
                    ),
                    onTap: () {
                      Navigator.pop(dialogContext, booking);
                    },
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(text("CANCEL", "रद्द करें")),
            ),
          ],
        );
      },
    );

    if (selectedBooking == null || !mounted) {
      return;
    }

    await openTentVendorForBooking(selectedBooking);
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.notifier,
      builder: (context, locale, child) {
        final upcomingEvents = getUpcomingEvents();

        return Scaffold(
          backgroundColor: titaniumVeryLight,

          // ==================================================
          // APP BAR
          // ==================================================
          appBar: AppBar(
            centerTitle: true,
            backgroundColor: white,
            foregroundColor: black,
            elevation: 0,
            title: const Text("THE GRAND PALACE"),
            actions: [
              IconButton(
                tooltip: text("Refresh", "रिफ्रेश"),
                onPressed: isLoading ? null : loadDashboard,
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                tooltip: text("Logout", "लॉगआउट"),
                onPressed: logout,
                icon: const Icon(Icons.logout),
              ),
            ],
          ),

          // ==================================================
          // BODY
          // ==================================================
          body: RefreshIndicator(
            color: blue,
            backgroundColor: white,
            onRefresh: loadDashboard,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==========================================
                  // WELCOME
                  // ==========================================
                  Text(
                    text("Welcome Admin 👋", "स्वागत है Admin 👋"),
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: black,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    text(
                      "Guest House Management System",
                      "गेस्ट हाउस प्रबंधन प्रणाली",
                    ),
                    style: const TextStyle(color: greyText, fontSize: 14),
                  ),

                  const SizedBox(height: 18),

                  if (isLoading)
                    const LinearProgressIndicator(
                      color: blue,
                      backgroundColor: silver,
                    ),

                  if (isLoading) const SizedBox(height: 14),

                  // ==========================================
                  // STATISTICS
                  // ==========================================
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale = MediaQuery.textScalerOf(
                        context,
                      ).scale(1.0);

                      final columns = textScale > 1.25
                          ? (constraints.maxWidth >= 650 ? 2 : 1)
                          : (constraints.maxWidth >= 800 ? 3 : 2);

                      const gap = 12.0;

                      final itemWidth = columns == 1
                          ? constraints.maxWidth
                          : (constraints.maxWidth - gap * (columns - 1)) /
                                columns;

                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: buildStatCard(
                              icon: Icons.event,
                              title: text("Total Bookings", "कुल बुकिंग"),
                              value: bookings.length.toString(),
                              color: blue,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: buildStatCard(
                              icon: Icons.currency_rupee,
                              title: text("Booking Value", "बुकिंग राशि"),
                              value: formatAmount(totalIncome),
                              color: titaniumDark,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: buildStatCard(
                              icon: Icons.payments,
                              title: text(
                                "Advance Collected",
                                "प्राप्त अग्रिम",
                              ),
                              value: formatAmount(totalAdvance),
                              color: titanium,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: buildStatCard(
                              icon: Icons.account_balance_wallet,
                              title: text("Balance Due", "बकाया राशि"),
                              value: formatAmount(totalBalance),
                              color: red,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: buildStatCard(
                              icon: Icons.people,
                              title: text("Customers", "ग्राहक"),
                              value: totalCustomers.toString(),
                              color: blue,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: buildStatCard(
                              icon: Icons.meeting_room,
                              title: text("Rooms", "कमरे"),
                              value: "22",
                              color: titaniumLight,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  // ==========================================
                  // LATEST BOOKING
                  // ==========================================
                  const SizedBox(height: 18),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        text("Latest Booking", "नवीनतम बुकिंग"),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: black,
                        ),
                      ),
                      if (bookings.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BookingListScreen(),
                              ),
                            );

                            if (!mounted) {
                              return;
                            }

                            await loadDashboard();
                          },
                          child: Text(text("View All", "सभी देखें")),
                        ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  buildLatestBookingCard(),

                  // ==========================================
                  // UPCOMING EVENTS
                  // ==========================================
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        text("Upcoming Events", "आगामी कार्यक्रम"),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: black,
                        ),
                      ),
                      if (upcomingEvents.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BookingListScreen(),
                              ),
                            );

                            if (!mounted) {
                              return;
                            }

                            await loadDashboard();
                          },
                          child: Text(text("View All", "सभी देखें")),
                        ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  if (upcomingEvents.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: red,
                            child: Icon(
                              Icons.event_available,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              text(
                                "No upcoming events.",
                                "कोई आगामी कार्यक्रम नहीं है।",
                              ),
                              style: const TextStyle(color: greyText),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (upcomingEvents.isNotEmpty)
                    ...upcomingEvents.map(buildUpcomingEventCard),

                  // ==========================================
                  // QUICK ACTIONS
                  // ==========================================
                  const SizedBox(height: 24),

                  Text(
                    text("Quick Actions", "त्वरित कार्य"),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: black,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      quickButton(
                        Icons.add,
                        text("New Booking", "नई बुकिंग"),
                        Colors.indigo,
                        () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NewBookingScreen(),
                            ),
                          );

                          if (result == true && mounted) {
                            await loadDashboard();
                          }
                        },
                      ),

                      quickButton(
                        Icons.event_note,
                        text("Bookings", "बुकिंग"),
                        Colors.blue,
                        () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BookingListScreen(),
                            ),
                          );

                          if (!mounted) {
                            return;
                          }

                          await loadDashboard();
                        },
                      ),

                      quickButton(
                        Icons.calendar_month,
                        text("Calendar", "कैलेंडर"),
                        Colors.green,
                        () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CalendarScreen(),
                            ),
                          );

                          if (!mounted) {
                            return;
                          }

                          await loadDashboard();
                        },
                      ),

                      quickButton(
                        Icons.analytics,
                        text("Analytics", "एनालिटिक्स"),
                        Colors.deepPurple,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AnalyticsScreen(),
                            ),
                          );
                        },
                      ),

                      quickButton(
                        Icons.bar_chart,
                        text("Reports", "रिपोर्ट"),
                        Colors.orange,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReportsScreen(),
                            ),
                          );
                        },
                      ),

                      quickButton(
                        Icons.people,
                        text("Customers", "ग्राहक"),
                        Colors.teal,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CustomersScreen(),
                            ),
                          );
                        },
                      ),

                      quickButton(
                        Icons.store,
                        text("Vendors", "वेंडर"),
                        Colors.brown,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const VendorsScreen(),
                            ),
                          );
                        },
                      ),

                      quickButton(
                        Icons.settings,
                        text("Settings", "सेटिंग्स"),
                        Colors.grey.shade800,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  // ==========================================
                  // PAYMENT REMINDERS
                  // ==========================================
                  const SizedBox(height: 26),

                  Text(
                    text("Payment Reminders", "भुगतान रिमाइंडर"),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: black,
                    ),
                  ),

                  const SizedBox(height: 10),

                  buildPaymentReminderSection(),

                  // ==========================================
                  // RECENT BOOKINGS
                  // ==========================================
                  const SizedBox(height: 26),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        text("Recent Bookings", "हाल की बुकिंग"),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: black,
                        ),
                      ),
                      if (bookings.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BookingListScreen(),
                              ),
                            );

                            if (!mounted) {
                              return;
                            }

                            await loadDashboard();
                          },
                          child: Text(text("View All", "सभी देखें")),
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  if (!isLoading && bookings.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: titanium,
                            child: Icon(Icons.event, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  text(
                                    "No bookings yet",
                                    "अभी कोई बुकिंग नहीं है",
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: black,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  text(
                                    "Your recent bookings will appear here.",
                                    "आपकी हाल की बुकिंग यहाँ दिखाई देंगी।",
                                  ),
                                  style: const TextStyle(color: greyText),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (bookings.isNotEmpty)
                    ...bookings.reversed.take(5).map(recentBookingCard),

                  const SizedBox(height: 5),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
