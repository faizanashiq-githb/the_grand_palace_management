class Booking {
  String receiptNo;

  String customerName;
  String mobileNumber;
  String address;
  String aadhaarNumber;

  String eventType;
  String eventDate;

  double totalAmount;
  double advanceAmount;
  double balanceAmount;

  // Total amount actually paid across all payment-history entries.
  // This is separate from advanceAmount, which always means the
  // original booking advance.
  double totalPaidAmount;

  String notes;

  // ============================================================
  // SECURITY DEPOSIT
  // ============================================================

  double securityAmount;
  String securityStatus;
  String securityRefundDate;

  // ============================================================
  // DAMAGE / RECOVERY
  // ============================================================

  double damageAmount;
  String damageStatus;
  String damageDate;
  String damageNote;

  Booking({
    this.receiptNo = '',

    required this.customerName,
    required this.mobileNumber,
    required this.address,
    required this.aadhaarNumber,

    required this.eventType,
    required this.eventDate,

    required this.totalAmount,
    required this.advanceAmount,
    required this.balanceAmount,
    double? totalPaidAmount,

    required this.notes,

    // ==========================================================
    // SECURITY DEFAULTS
    // ==========================================================
    this.securityAmount = 0,
    this.securityStatus = 'Not Paid',
    this.securityRefundDate = '',

    // ==========================================================
    // DAMAGE DEFAULTS
    // ==========================================================
    this.damageAmount = 0,
    this.damageStatus = 'No Damage',
    this.damageDate = '',
    this.damageNote = '',
  }) : totalPaidAmount = totalPaidAmount ?? advanceAmount;

  Booking copyWith({
    String? receiptNo,
    String? customerName,
    String? mobileNumber,
    String? address,
    String? aadhaarNumber,
    String? eventType,
    String? eventDate,
    double? totalAmount,
    double? advanceAmount,
    double? balanceAmount,
    double? totalPaidAmount,
    String? notes,
    double? securityAmount,
    String? securityStatus,
    String? securityRefundDate,
    double? damageAmount,
    String? damageStatus,
    String? damageDate,
    String? damageNote,
  }) {
    return Booking(
      receiptNo: receiptNo ?? this.receiptNo,
      customerName: customerName ?? this.customerName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      address: address ?? this.address,
      aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
      eventType: eventType ?? this.eventType,
      eventDate: eventDate ?? this.eventDate,
      totalAmount: totalAmount ?? this.totalAmount,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      balanceAmount: balanceAmount ?? this.balanceAmount,
      totalPaidAmount: totalPaidAmount ?? this.totalPaidAmount,
      notes: notes ?? this.notes,
      securityAmount: securityAmount ?? this.securityAmount,
      securityStatus: securityStatus ?? this.securityStatus,
      securityRefundDate: securityRefundDate ?? this.securityRefundDate,
      damageAmount: damageAmount ?? this.damageAmount,
      damageStatus: damageStatus ?? this.damageStatus,
      damageDate: damageDate ?? this.damageDate,
      damageNote: damageNote ?? this.damageNote,
    );
  }
}
