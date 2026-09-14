import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/payment.dart';

class PaymentService {
  // ============================================================
  // GOOGLE APPS SCRIPT WEB APP
  // ============================================================

  static const String googleScriptUrl =
      'https://script.google.com/macros/s/AKfycbxz-wGeZRJV6vGwjr9GOk6w52nx7dzvhmSPE_ernViNi5ZMXriq6kpqSdw9SmHrIwyJ/exec';

  // ============================================================
  // SEND POST REQUEST
  // ============================================================

  static Future<http.Response?> _sendPost(Map<String, dynamic> data) async {
    try {
      print('========================================');
      print('PAYMENT GOOGLE SCRIPT REQUEST');
      print(jsonEncode(data));
      print('========================================');

      final client = http.Client();

      try {
        final request = http.Request('POST', Uri.parse(googleScriptUrl));

        request.followRedirects = false;

        request.headers['Content-Type'] = 'application/json';

        request.body = jsonEncode(data);

        final response = await client.send(request);

        final responseBody = await response.stream.bytesToString();

        print(
          'PAYMENT FIRST RESPONSE STATUS: '
          '${response.statusCode}',
        );

        print(
          'PAYMENT FIRST RESPONSE BODY: '
          '$responseBody',
        );

        // ======================================================
        // NORMAL RESPONSE
        // ======================================================

        if (response.statusCode == 200) {
          return http.Response(
            responseBody,
            response.statusCode,
            headers: response.headers,
          );
        }

        // ======================================================
        // GOOGLE APPS SCRIPT REDIRECT
        // ======================================================

        if (response.statusCode == 301 ||
            response.statusCode == 302 ||
            response.statusCode == 303) {
          final redirectUrl = response.headers['location'];

          print(
            'PAYMENT REDIRECT LOCATION: '
            '$redirectUrl',
          );

          if (redirectUrl == null || redirectUrl.isEmpty) {
            print(
              'PAYMENT ERROR: '
              'Redirect URL missing.',
            );

            return null;
          }

          final redirectResponse = await client.get(Uri.parse(redirectUrl));

          print(
            'PAYMENT REDIRECT RESPONSE STATUS: '
            '${redirectResponse.statusCode}',
          );

          print(
            'PAYMENT REDIRECT RESPONSE BODY: '
            '${redirectResponse.body}',
          );

          if (redirectResponse.statusCode == 200) {
            return redirectResponse;
          }

          print(
            'PAYMENT ERROR: '
            'Redirect response failed.',
          );

          return null;
        }

        print(
          'PAYMENT ERROR: '
          'Unexpected HTTP status '
          '${response.statusCode}',
        );

        return null;
      } finally {
        client.close();
      }
    } catch (error) {
      print(
        'PAYMENT GOOGLE SCRIPT REQUEST ERROR: '
        '$error',
      );

      return null;
    }
  }

  // ============================================================
  // GET PAYMENT HISTORY
  // ============================================================

  static Future<PaymentHistory?> getPaymentHistory(String receiptNo) async {
    try {
      final cleanReceiptNo = receiptNo.trim();

      if (cleanReceiptNo.isEmpty) {
        print(
          'GET PAYMENT HISTORY FAILED: '
          'Receipt number missing.',
        );

        return null;
      }

      final uri = Uri.parse(
        '$googleScriptUrl?action=get_payment_history'
        '&receiptNo=${Uri.encodeComponent(cleanReceiptNo)}',
      );

      print(
        'PAYMENT HISTORY GET URL: '
        '$uri',
      );

      final response = await http.get(uri);

      print(
        'PAYMENT HISTORY GET STATUS: '
        '${response.statusCode}',
      );

      print(
        'PAYMENT HISTORY GET RESPONSE: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      if (data['success'] != true) {
        print(
          'GET PAYMENT HISTORY FAILED: '
          '${data['message'] ?? 'Unknown error'}',
        );

        return null;
      }

      final historyData = data['paymentHistory'];

      if (historyData == null) {
        return null;
      }

      final List<Payment> payments = [];

      final dynamic paymentList = data['payments'];

      if (paymentList is List) {
        for (final item in paymentList) {
          if (item is Map) {
            payments.add(Payment.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      final history = PaymentHistory.fromJson(
        Map<String, dynamic>.from(historyData),
        payments: payments,
      );

      print(
        'PAYMENT HISTORY LOADED: '
        '${history.payments.length} payments',
      );

      return history;
    } catch (error) {
      print(
        'GET PAYMENT HISTORY ERROR: '
        '$error',
      );

      return null;
    }
  }

  // ============================================================
  // ADD PAYMENT
  // ============================================================

  static Future<PaymentHistory?> addPayment({
    required String receiptNo,
    required double amount,
    String method = '',
    String note = '',
    String? paymentDate,
  }) async {
    try {
      final cleanReceiptNo = receiptNo.trim();

      if (cleanReceiptNo.isEmpty) {
        print(
          'ADD PAYMENT FAILED: '
          'Receipt number missing.',
        );

        return null;
      }

      if (amount <= 0) {
        print(
          'ADD PAYMENT FAILED: '
          'Amount must be greater than zero.',
        );

        return null;
      }

      final Map<String, dynamic> body = {
        'action': 'add_payment',
        'receiptNo': cleanReceiptNo,
        'amount': amount,
        'method': method.trim(),
        'note': note.trim(),
      };

      if (paymentDate != null && paymentDate.trim().isNotEmpty) {
        body['paymentDate'] = paymentDate.trim();
      }

      final response = await _sendPost(body);

      if (response == null) {
        print(
          'ADD PAYMENT FAILED: '
          'No response.',
        );

        return null;
      }

      print(
        'ADD PAYMENT FINAL RESPONSE: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      print(
        'ADD PAYMENT PARSED DATA: '
        '$data',
      );

      if (data['success'] != true) {
        print(
          'ADD PAYMENT FAILED: '
          '${data['message'] ?? 'Unknown error'}',
        );

        return null;
      }

      final historyData = data['paymentHistory'];

      if (historyData == null) {
        return getPaymentHistory(cleanReceiptNo);
      }

      final List<Payment> payments = [];

      final dynamic paymentList = data['payments'];

      if (paymentList is List) {
        for (final item in paymentList) {
          if (item is Map) {
            payments.add(Payment.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      return PaymentHistory.fromJson(
        Map<String, dynamic>.from(historyData),
        payments: payments,
      );
    } catch (error) {
      print(
        'ADD PAYMENT ERROR: '
        '$error',
      );

      return null;
    }
  }

  // ============================================================
  // UPDATE PAYMENT
  // ============================================================

  static Future<PaymentHistory?> updatePayment({
    required String receiptNo,
    required int paymentNumber,
    required double amount,
    String method = '',
    String note = '',
    String? paymentDate,
  }) async {
    try {
      final cleanReceiptNo = receiptNo.trim();

      if (cleanReceiptNo.isEmpty) {
        print(
          'UPDATE PAYMENT FAILED: '
          'Receipt number missing.',
        );

        return null;
      }

      if (paymentNumber <= 0) {
        print(
          'UPDATE PAYMENT FAILED: '
          'Payment number is invalid.',
        );

        return null;
      }

      if (amount <= 0) {
        print(
          'UPDATE PAYMENT FAILED: '
          'Amount must be greater than zero.',
        );

        return null;
      }

      final Map<String, dynamic> body = {
        'action': 'update_payment',
        'receiptNo': cleanReceiptNo,
        'paymentNumber': paymentNumber,
        'amount': amount,
        'method': method.trim(),
        'note': note.trim(),
      };

      if (paymentDate != null && paymentDate.trim().isNotEmpty) {
        body['paymentDate'] = paymentDate.trim();
      }

      final response = await _sendPost(body);

      if (response == null) {
        print(
          'UPDATE PAYMENT FAILED: '
          'No response.',
        );

        return null;
      }

      print(
        'UPDATE PAYMENT FINAL RESPONSE: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      print(
        'UPDATE PAYMENT PARSED DATA: '
        '$data',
      );

      if (data['success'] != true) {
        print(
          'UPDATE PAYMENT FAILED: '
          '${data['message'] ?? 'Unknown error'}',
        );

        return null;
      }

      final historyData = data['paymentHistory'];

      if (historyData == null) {
        return getPaymentHistory(cleanReceiptNo);
      }

      final List<Payment> payments = [];

      final dynamic paymentList = data['payments'];

      if (paymentList is List) {
        for (final item in paymentList) {
          if (item is Map) {
            payments.add(Payment.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      return PaymentHistory.fromJson(
        Map<String, dynamic>.from(historyData),
        payments: payments,
      );
    } catch (error) {
      print(
        'UPDATE PAYMENT ERROR: '
        '$error',
      );

      return null;
    }
  }

  // ============================================================
  // DELETE PAYMENT
  // ============================================================

  static Future<PaymentHistory?> deletePayment({
    required String receiptNo,
    required int paymentNumber,
  }) async {
    try {
      final cleanReceiptNo = receiptNo.trim();

      if (cleanReceiptNo.isEmpty) {
        print(
          'DELETE PAYMENT FAILED: '
          'Receipt number missing.',
        );

        return null;
      }

      if (paymentNumber <= 0) {
        print(
          'DELETE PAYMENT FAILED: '
          'Payment number is invalid.',
        );

        return null;
      }

      final response = await _sendPost({
        'action': 'delete_payment',
        'receiptNo': cleanReceiptNo,
        'paymentNumber': paymentNumber,
      });

      if (response == null) {
        print(
          'DELETE PAYMENT FAILED: '
          'No response.',
        );

        return null;
      }

      print(
        'DELETE PAYMENT FINAL RESPONSE: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      print(
        'DELETE PAYMENT PARSED DATA: '
        '$data',
      );

      if (data['success'] != true) {
        print(
          'DELETE PAYMENT FAILED: '
          '${data['message'] ?? 'Unknown error'}',
        );

        return null;
      }

      final historyData = data['paymentHistory'];

      if (historyData == null) {
        return getPaymentHistory(cleanReceiptNo);
      }

      final List<Payment> payments = [];

      final dynamic paymentList = data['payments'];

      if (paymentList is List) {
        for (final item in paymentList) {
          if (item is Map) {
            payments.add(Payment.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      return PaymentHistory.fromJson(
        Map<String, dynamic>.from(historyData),
        payments: payments,
      );
    } catch (error) {
      print(
        'DELETE PAYMENT ERROR: '
        '$error',
      );

      return null;
    }
  }

  // ============================================================
  // SYNC PAYMENT HISTORY FROM BOOKING
  // ============================================================

  static Future<PaymentHistory?> syncPaymentHistory({
    required String receiptNo,
    required String customerName,
    required String eventDate,
    required double totalAmount,
    required double advancePaid,
  }) async {
    try {
      final cleanReceiptNo = receiptNo.trim();

      if (cleanReceiptNo.isEmpty) {
        print(
          'SYNC PAYMENT HISTORY FAILED: '
          'Receipt number missing.',
        );

        return null;
      }

      final response = await _sendPost({
        'action': 'sync_payment_history',

        'receiptNo': cleanReceiptNo,

        'customerName': customerName,

        'eventDate': eventDate,

        'totalAmount': totalAmount,

        'advancePaid': advancePaid,
      });

      if (response == null) {
        print(
          'SYNC PAYMENT HISTORY FAILED: '
          'No response.',
        );

        return null;
      }

      print(
        'SYNC PAYMENT HISTORY RESPONSE: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      if (data['success'] != true) {
        print(
          'SYNC PAYMENT HISTORY FAILED: '
          '${data['message'] ?? 'Unknown error'}',
        );

        return null;
      }

      final historyData = data['paymentHistory'];

      if (historyData == null) {
        return getPaymentHistory(cleanReceiptNo);
      }

      final List<Payment> payments = [];

      final dynamic paymentList = data['payments'];

      if (paymentList is List) {
        for (final item in paymentList) {
          if (item is Map) {
            payments.add(Payment.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      return PaymentHistory.fromJson(
        Map<String, dynamic>.from(historyData),
        payments: payments,
      );
    } catch (error) {
      print(
        'SYNC PAYMENT HISTORY ERROR: '
        '$error',
      );

      return null;
    }
  }
}
