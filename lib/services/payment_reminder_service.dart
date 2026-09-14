import '../models/payment.dart';

class PaymentReminderService {
  // ==========================================================
  // REMINDER INTERVAL
  // ==========================================================

  static const int reminderDays = 7;

  // ==========================================================
  // SHOULD SHOW REMINDER?
  // ==========================================================

  static bool shouldShowReminder(PaymentHistory? history) {
    if (history == null) {
      return false;
    }

    // Payment already completed.
    if (history.balance <= 0) {
      return false;
    }

    // --------------------------------------------------------
    // FIND LAST PAYMENT DATE
    // --------------------------------------------------------

    final DateTime? lastPaymentDate = getLastPaymentDate(history);

    // If we don't have a usable payment date yet,
    // don't show a reminder here.
    if (lastPaymentDate == null) {
      return false;
    }

    final DateTime today = DateTime.now();

    final DateTime todayOnly = DateTime(today.year, today.month, today.day);

    final DateTime paymentDay = DateTime(
      lastPaymentDate.year,
      lastPaymentDate.month,
      lastPaymentDate.day,
    );

    final int daysSincePayment = todayOnly.difference(paymentDay).inDays;

    return daysSincePayment >= reminderDays;
  }

  // ==========================================================
  // GET LAST PAYMENT DATE
  // ==========================================================

  static DateTime? getLastPaymentDate(PaymentHistory history) {
    if (history.payments.isEmpty) {
      return null;
    }

    DateTime? latestDate;

    for (final payment in history.payments) {
      final DateTime? paymentDate = parsePaymentDate(payment.paymentDate);

      if (paymentDate == null) {
        continue;
      }

      if (latestDate == null || paymentDate.isAfter(latestDate)) {
        latestDate = paymentDate;
      }
    }

    return latestDate;
  }

  // ==========================================================
  // DAYS SINCE LAST PAYMENT
  // ==========================================================

  static int? daysSinceLastPayment(PaymentHistory history) {
    final DateTime? lastPaymentDate = getLastPaymentDate(history);

    if (lastPaymentDate == null) {
      return null;
    }

    final DateTime today = DateTime.now();

    final DateTime todayOnly = DateTime(today.year, today.month, today.day);

    final DateTime paymentDay = DateTime(
      lastPaymentDate.year,
      lastPaymentDate.month,
      lastPaymentDate.day,
    );

    return todayOnly.difference(paymentDay).inDays;
  }

  // ==========================================================
  // PARSE PAYMENT DATE
  // ==========================================================

  static DateTime? parsePaymentDate(String value) {
    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    // --------------------------------------------------------
    // EXPECTED FORMAT:
    //
    // DD/MM/YYYY
    // --------------------------------------------------------

    final parts = text.split('/');

    if (parts.length == 3) {
      final int? day = int.tryParse(parts[0].trim());
      final int? month = int.tryParse(parts[1].trim());
      final int? year = int.tryParse(parts[2].trim());

      if (day != null &&
          month != null &&
          year != null &&
          year >= 2000 &&
          month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31) {
        try {
          return DateTime(year, month, day);
        } catch (_) {
          return null;
        }
      }
    }

    // --------------------------------------------------------
    // FALLBACK
    // --------------------------------------------------------

    try {
      return DateTime.parse(text);
    } catch (_) {
      return null;
    }
  }

  // ==========================================================
  // REMINDER TEXT
  // ==========================================================

  static String getReminderText(PaymentHistory history) {
    final int? days = daysSinceLastPayment(history);

    if (days == null) {
      return "Payment follow-up required";
    }

    if (days == 1) {
      return "1 day since last payment";
    }

    return "$days days since last payment";
  }

  // ==========================================================
  // REMINDER LEVEL
  // ==========================================================

  static String getReminderLevel(PaymentHistory history) {
    final int days = daysSinceLastPayment(history) ?? 0;

    if (days >= 21) {
      return "Urgent";
    }

    if (days >= 14) {
      return "High";
    }

    return "Due";
  }
}
