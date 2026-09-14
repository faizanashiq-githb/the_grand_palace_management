class Vendor {
  String id;
  String name;
  String category;
  String mobileNumber;
  String whatsappNumber;
  String address;
  String notes;

  Vendor({
    String? id,
    String? vendorId,
    required this.name,
    String? category,
    String? type,
    String? mobileNumber,
    String? phone,
    String? whatsappNumber,
    String? whatsapp,
    this.address = '',
    this.notes = '',
  }) : id = id ?? vendorId ?? '',
       category = category ?? type ?? '',
       mobileNumber = mobileNumber ?? phone ?? '',
       whatsappNumber = whatsappNumber ?? whatsapp ?? '';

  // ============================================================
  // COMPATIBILITY GETTERS
  // ============================================================

  String get vendorId {
    return id;
  }

  set vendorId(String value) {
    id = value;
  }

  String get type {
    return category;
  }

  set type(String value) {
    category = value;
  }

  String get phone {
    return mobileNumber;
  }

  set phone(String value) {
    mobileNumber = value;
  }

  String get whatsapp {
    return whatsappNumber;
  }

  set whatsapp(String value) {
    whatsappNumber = value;
  }

  // ============================================================
  // FROM JSON
  // ============================================================

  factory Vendor.fromJson(Map<String, dynamic> json) {
    return Vendor(
      id: json['id']?.toString() ?? json['vendorId']?.toString() ?? '',

      name: json['name']?.toString() ?? json['vendorName']?.toString() ?? '',

      category:
          json['category']?.toString() ??
          json['type']?.toString() ??
          json['vendorType']?.toString() ??
          '',

      mobileNumber:
          json['mobileNumber']?.toString() ??
          json['mobile']?.toString() ??
          json['phone']?.toString() ??
          '',

      whatsappNumber:
          json['whatsappNumber']?.toString() ??
          json['whatsapp']?.toString() ??
          '',

      address: json['address']?.toString() ?? '',

      notes: json['notes']?.toString() ?? '',
    );
  }

  // ============================================================
  // TO JSON
  // ============================================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendorId': id,

      'name': name,
      'vendorName': name,

      'category': category,
      'type': category,
      'vendorType': category,

      'mobileNumber': mobileNumber,
      'mobile': mobileNumber,
      'phone': mobileNumber,

      'whatsappNumber': whatsappNumber,
      'whatsapp': whatsappNumber,

      'address': address,
      'notes': notes,
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  Vendor copyWith({
    String? id,
    String? vendorId,
    String? name,
    String? category,
    String? type,
    String? mobileNumber,
    String? phone,
    String? whatsappNumber,
    String? whatsapp,
    String? address,
    String? notes,
  }) {
    return Vendor(
      id: id ?? vendorId ?? this.id,

      name: name ?? this.name,

      category: category ?? type ?? this.category,

      mobileNumber: mobileNumber ?? phone ?? this.mobileNumber,

      whatsappNumber: whatsappNumber ?? whatsapp ?? this.whatsappNumber,

      address: address ?? this.address,

      notes: notes ?? this.notes,
    );
  }
}
