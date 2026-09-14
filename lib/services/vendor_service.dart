import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/vendor.dart';

class VendorService {
  // ============================================================
  // GOOGLE APPS SCRIPT WEB APP
  // ============================================================

  static const String googleScriptUrl =
      'https://script.google.com/macros/s/AKfycbxz-wGeZRJV6vGwjr9GOk6w52nx7dzvhmSPE_ernViNi5ZMXriq6kpqSdw9SmHrIwyJ/exec';

  // ============================================================
  // LOAD VENDORS
  // ============================================================

  static Future<List<Vendor>> getVendors() async {
    try {
      final uri = Uri.parse(googleScriptUrl).replace(
        queryParameters: {
          'action': 'get_vendors',
          '_t': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 30));

      print('VENDOR GET STATUS: ${response.statusCode}');
      print('VENDOR GET RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        return [];
      }

      final data = jsonDecode(response.body);

      if (data is! Map || data['success'] != true) {
        return [];
      }

      final List<dynamic> list = data['vendors'] ?? [];

      return list
          .map((item) => Vendor.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (error) {
      print('GET VENDORS ERROR: $error');
      return [];
    }
  }

  // ============================================================
  // ADD VENDOR
  // ============================================================

  static Future<Vendor?> addVendor({
    required String name,
    required String category,
    required String mobileNumber,
    String whatsappNumber = '',
    String address = '',
    String notes = '',
  }) async {
    try {
      final response = await _post({
        'action': 'add_vendor',
        'name': name.trim(),
        'category': category.trim(),
        'mobileNumber': mobileNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        'address': address.trim(),
        'notes': notes.trim(),
      });

      if (response == null) {
        print('ADD VENDOR: No response received.');
        return null;
      }

      print('ADD VENDOR FINAL STATUS: ${response.statusCode}');
      print('ADD VENDOR FINAL RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        print('ADD VENDOR FAILED: Server returned ${response.statusCode}');
        return null;
      }

      final data = jsonDecode(response.body);

      if (data is! Map) {
        print('ADD VENDOR FAILED: Invalid server response.');
        return null;
      }

      if (data['success'] != true) {
        print(
          'ADD VENDOR SERVER FAILURE: '
          '${data['message'] ?? 'Unknown error'}',
        );
        return null;
      }

      final vendorData = data['vendor'];

      if (vendorData == null) {
        print('ADD VENDOR FAILED: Vendor data missing.');
        return null;
      }

      return Vendor.fromJson(Map<String, dynamic>.from(vendorData));
    } catch (error) {
      print('ADD VENDOR ERROR: $error');
      return null;
    }
  }

  // ============================================================
  // UPDATE VENDOR
  // ============================================================

  static Future<bool> updateVendor(Vendor vendor) async {
    try {
      final response = await _post({
        'action': 'update_vendor',
        'id': vendor.id,
        'name': vendor.name.trim(),
        'category': vendor.category.trim(),
        'mobileNumber': vendor.mobileNumber.trim(),
        'whatsappNumber': vendor.whatsappNumber.trim(),
        'address': vendor.address.trim(),
        'notes': vendor.notes.trim(),
      });

      if (response == null) {
        print('UPDATE VENDOR: No response received.');
        return false;
      }

      print('UPDATE VENDOR FINAL STATUS: ${response.statusCode}');
      print('UPDATE VENDOR FINAL RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map) {
        return false;
      }

      return data['success'] == true;
    } catch (error) {
      print('UPDATE VENDOR ERROR: $error');
      return false;
    }
  }

  // ============================================================
  // DELETE VENDOR
  // ============================================================

  static Future<bool> deleteVendor(String id) async {
    try {
      final response = await _post({'action': 'delete_vendor', 'id': id});

      if (response == null) {
        print('DELETE VENDOR: No response received.');
        return false;
      }

      print('DELETE VENDOR FINAL STATUS: ${response.statusCode}');
      print('DELETE VENDOR FINAL RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map) {
        return false;
      }

      return data['success'] == true;
    } catch (error) {
      print('DELETE VENDOR ERROR: $error');
      return false;
    }
  }

  // ============================================================
  // ADD VENDOR HISTORY
  // ============================================================

  static Future<bool> addVendorHistory({
    required String vendorId,
    required String vendorName,
    required String receiptNo,
    required String eventDate,
    required String eventType,
    required String pdfLanguage,
  }) async {
    try {
      final response = await _post({
        'action': 'add_vendor_history',
        'vendorId': vendorId,
        'vendorName': vendorName,
        'receiptNo': receiptNo,
        'eventDate': eventDate,
        'eventType': eventType,
        'pdfLanguage': pdfLanguage,
      });

      if (response == null) {
        print('VENDOR HISTORY: No response received.');
        return false;
      }

      print(
        'VENDOR HISTORY FINAL STATUS: '
        '${response.statusCode}',
      );

      print(
        'VENDOR HISTORY FINAL RESPONSE: '
        '${response.body}',
      );

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map) {
        return false;
      }

      return data['success'] == true;
    } catch (error) {
      print('ADD VENDOR HISTORY ERROR: $error');
      return false;
    }
  }

  // ============================================================
  // POST REQUEST
  //
  // IMPORTANT:
  //
  // Google Apps Script Web Apps can return:
  //
  // 301
  // 302
  // 303
  // 307
  // 308
  //
  // before finally returning the actual JSON response.
  //
  // We manually follow the redirect because the POST request uses
  // followRedirects = false.
  //
  // After the POST has executed on Apps Script, the redirect
  // endpoint is requested with GET.
  // ============================================================

  static Future<http.Response?> _post(Map<String, dynamic> body) async {
    final client = http.Client();

    try {
      print('========================================');
      print('VENDOR POST REQUEST');
      print(jsonEncode(body));
      print('========================================');

      final request = http.Request('POST', Uri.parse(googleScriptUrl));

      request.followRedirects = false;

      request.headers['Content-Type'] = 'application/json';
      request.headers['Accept'] = 'application/json';

      request.body = jsonEncode(body);

      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 30));

      var statusCode = streamed.statusCode;

      var responseHeaders = streamed.headers;

      var responseBody = await streamed.stream.bytesToString();

      print(
        'VENDOR FIRST RESPONSE STATUS: '
        '$statusCode',
      );

      print(
        'VENDOR FIRST RESPONSE BODY: '
        '$responseBody',
      );

      // ========================================================
      // FOLLOW GOOGLE REDIRECTS
      // ========================================================

      int redirectCount = 0;

      while (_isRedirect(statusCode) && redirectCount < 8) {
        redirectCount++;

        String? location = responseHeaders['location'];

        if (location == null || location.trim().isEmpty) {
          print(
            'VENDOR POST ERROR: '
            'Redirect location missing.',
          );

          return null;
        }

        // Some servers can return a relative redirect.
        Uri redirectUri;

        try {
          redirectUri = Uri.parse(location);

          if (!redirectUri.hasScheme) {
            redirectUri = Uri.parse(googleScriptUrl).resolve(location);
          }
        } catch (error) {
          print(
            'VENDOR POST ERROR: '
            'Invalid redirect URL: $error',
          );

          return null;
        }

        print(
          'VENDOR REDIRECT #$redirectCount: '
          '$redirectUri',
        );

        // ======================================================
        // IMPORTANT
        //
        // Once Apps Script has executed the original POST,
        // retrieve its result using GET.
        // ======================================================

        final redirectedResponse = await client
            .get(redirectUri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 30));

        statusCode = redirectedResponse.statusCode;

        responseHeaders = redirectedResponse.headers;

        responseBody = redirectedResponse.body;

        print(
          'VENDOR REDIRECT #$redirectCount STATUS: '
          '$statusCode',
        );

        print(
          'VENDOR REDIRECT #$redirectCount BODY: '
          '$responseBody',
        );

        // ======================================================
        // SUCCESS
        // ======================================================

        if (statusCode == 200) {
          return redirectedResponse;
        }
      }

      // ========================================================
      // TOO MANY REDIRECTS
      // ========================================================

      if (_isRedirect(statusCode)) {
        print(
          'VENDOR POST ERROR: '
          'Too many redirects.',
        );

        return null;
      }

      // ========================================================
      // NORMAL 200 RESPONSE
      // ========================================================

      if (statusCode == 200) {
        return http.Response(
          responseBody,
          statusCode,
          headers: responseHeaders,
        );
      }

      // ========================================================
      // SERVER ERROR
      // ========================================================

      print(
        'VENDOR POST ERROR: '
        'Server returned $statusCode',
      );

      return http.Response(responseBody, statusCode, headers: responseHeaders);
    } catch (error) {
      print('VENDOR POST ERROR: $error');
      return null;
    } finally {
      client.close();
    }
  }

  // ============================================================
  // CHECK REDIRECT STATUS
  // ============================================================

  static bool _isRedirect(int statusCode) {
    return statusCode == 301 ||
        statusCode == 302 ||
        statusCode == 303 ||
        statusCode == 307 ||
        statusCode == 308;
  }
}
