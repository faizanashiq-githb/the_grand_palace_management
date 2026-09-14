class Payment {
  final int paymentNumber;
  final double amount;
  final String paymentDate;
  final String method;
  final String note;

  const Payment({
    required this.paymentNumber,
    required this.amount,
    required this.paymentDate,
    required this.method,
    required this.note,
  });

  // ============================================================
  // FROM JSON
  // ============================================================

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      paymentNumber: _toInt(json['paymentNumber']),
      amount: _toDouble(json['amount']),
      paymentDate: json['paymentDate']?.toString() ?? '',
      method: json['method']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
    );
  }

  // ============================================================
  // TO JSON
  // ============================================================

  Map<String, dynamic> toJson() {
    return {
      'paymentNumber': paymentNumber,
      'amount': amount,
      'paymentDate': paymentDate,
      'method': method,
      'note': note,
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  Payment copyWith({
    int? paymentNumber,
    double? amount,
    String? paymentDate,
    String? method,
    String? note,
  }) {
    return Payment(
      paymentNumber: paymentNumber ?? this.paymentNumber,
      amount: amount ?? this.amount,
      paymentDate: paymentDate ?? this.paymentDate,
      method: method ?? this.method,
      note: note ?? this.note,
    );
  }

  // ============================================================
  // DOUBLE CONVERSION
  // ============================================================

  static double _toDouble(dynamic value) {
    if (value == null) {
      return 0;
    }

    String text = value.toString();

    text = text.replaceAll(',', '');
    text = text.replaceAll('₹', '');
    text = text.trim();

    return double.tryParse(text) ?? 0;
  }

  // ============================================================
  // INTEGER CONVERSION
  // ============================================================

  static int _toInt(dynamic value) {
    if (value == null) {
      return 0;
    }

    return int.tryParse(value.toString()) ?? 0;
  }
}

// ================================================================
// PAYMENT HISTORY
// ================================================================

class PaymentHistory {
  final String receiptNo;
  final String customerName;
  final String eventDate;

  final double totalAmount;
  final String paymentStatus;

  final double totalPaid;
  final double balance;

  final String updatedAt;

  final List<Payment> payments;

  const PaymentHistory({
    required this.receiptNo,
    required this.customerName,
    required this.eventDate,
    required this.totalAmount,
    required this.paymentStatus,
    required this.totalPaid,
    required this.balance,
    required this.updatedAt,
    required this.payments,
  });

  // ============================================================
  // FROM JSON
  // ============================================================

  factory PaymentHistory.fromJson(
    Map<String, dynamic> json, {
    List<Payment>? payments,
  }) {
    final dynamic paymentList = json['payments'];

    List<Payment> parsedPayments = payments ?? [];

    if (paymentList is List) {
      parsedPayments = paymentList
          .whereType<Map>()
          .map((item) => Payment.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    return PaymentHistory(
      receiptNo: json['receiptNo']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? '',
      eventDate: json['eventDate']?.toString() ?? '',
      totalAmount: Payment._toDouble(json['totalAmount']),
      paymentStatus: json['paymentStatus']?.toString() ?? '',
      totalPaid: Payment._toDouble(json['totalPaid']),
      balance: Payment._toDouble(json['balance']),
      updatedAt: json['updatedAt']?.toString() ?? '',
      payments: parsedPayments,
    );
  }

  // ============================================================
  // TO JSON
  // ============================================================

  Map<String, dynamic> toJson() {
    return {
      'receiptNo': receiptNo,
      'customerName': customerName,
      'eventDate': eventDate,
      'totalAmount': totalAmount,
      'paymentStatus': paymentStatus,
      'totalPaid': totalPaid,
      'balance': balance,
      'updatedAt': updatedAt,
      'payments': payments.map((payment) => payment.toJson()).toList(),
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  PaymentHistory copyWith({
    String? receiptNo,
    String? customerName,
    String? eventDate,
    double? totalAmount,
    String? paymentStatus,
    double? totalPaid,
    double? balance,
    String? updatedAt,
    List<Payment>? payments,
  }) {
    return PaymentHistory(
      receiptNo: receiptNo ?? this.receiptNo,
      customerName: customerName ?? this.customerName,
      eventDate: eventDate ?? this.eventDate,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      totalPaid: totalPaid ?? this.totalPaid,
      balance: balance ?? this.balance,
      updatedAt: updatedAt ?? this.updatedAt,
      payments: payments ?? this.payments,
    );
  }
}
