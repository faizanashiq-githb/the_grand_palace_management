import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/booking.dart';

class BookingService {
  // ============================================================
  // GOOGLE APPS SCRIPT WEB APP
  // ============================================================

  static const String googleScriptUrl =
      'https://script.google.com/macros/s/AKfycbxz-wGeZRJV6vGwjr9GOk6w52nx7dzvhmSPE_ernViNi5ZMXriq6kpqSdw9SmHrIwyJ/exec';

  // ============================================================
  // LOCAL CACHE
  // ============================================================

  static const String _cacheKey = 'grand_palace_bookings_cache';

  static final List<Booking> bookings = [];

  static bool _cacheLoaded = false;

  static Future<void>? _refreshInProgress;

  // ============================================================
  // LOAD BOOKINGS
  //
  // FAST BEHAVIOUR:
  //
  // If local data exists:
  //   return it immediately
  //   refresh Google Sheets in background
  //
  // If local data does not exist:
  //   get data from server once
  // ============================================================

  static Future<List<Booking>> loadBookings({bool forceRefresh = false}) async {
    // ----------------------------------------------------------
    // FIRST LOAD LOCAL CACHE
    // ----------------------------------------------------------

    if (!_cacheLoaded) {
      await _loadLocalCache();
    }

    // ----------------------------------------------------------
    // CACHE AVAILABLE
    // ----------------------------------------------------------

    if (!forceRefresh && bookings.isNotEmpty) {
      // Start background refresh.
      //
      // IMPORTANT:
      // Do NOT await this.
      //
      // The screen gets the cached data immediately.
      _startBackgroundRefresh();

      return List<Booking>.from(bookings);
    }

    // ----------------------------------------------------------
    // NO CACHE / FORCE REFRESH
    // ----------------------------------------------------------

    return _refreshFromServer();
  }

  // ============================================================
  // LOCAL CACHE LOAD
  // ============================================================

  static Future<void> _loadLocalCache() async {
    if (_cacheLoaded) {
      return;
    }

    _cacheLoaded = true;

    try {
      final prefs = await SharedPreferences.getInstance();

      final raw = prefs.getString(_cacheKey);

      if (raw == null || raw.trim().isEmpty) {
        return;
      }

      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        return;
      }

      final List<Booking> cachedBookings = [];

      for (final item in decoded) {
        if (item is Map) {
          final booking = _bookingFromCacheMap(Map<String, dynamic>.from(item));

          if (booking != null) {
            cachedBookings.add(booking);
          }
        }
      }

      bookings
        ..clear()
        ..addAll(cachedBookings);

      print('LOCAL CACHE LOADED: ${bookings.length} bookings');
    } catch (error) {
      print('LOCAL CACHE LOAD ERROR: $error');
    }
  }

  // ============================================================
  // SAVE LOCAL CACHE
  // ============================================================

  static Future<void> _saveLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final data = bookings.map(_bookingToCacheMap).toList();

      await prefs.setString(_cacheKey, jsonEncode(data));

      print('LOCAL CACHE SAVED: ${bookings.length} bookings');
    } catch (error) {
      print('LOCAL CACHE SAVE ERROR: $error');
    }
  }

  // ============================================================
  // START BACKGROUND REFRESH
  // ============================================================

  static void _startBackgroundRefresh() {
    if (_refreshInProgress != null) {
      return;
    }

    _refreshInProgress = _refreshFromServer().then((_) {}).whenComplete(() {
      _refreshInProgress = null;
    });
  }

  // ============================================================
  // REFRESH FROM GOOGLE SHEETS
  // ============================================================

  static Future<List<Booking>> _refreshFromServer() async {
    if (_refreshInProgress != null) {
      await _refreshInProgress;

      return List<Booking>.from(bookings);
    }

    final future = _performServerRefresh();

    _refreshInProgress = future.then((_) {}).whenComplete(() {
      _refreshInProgress = null;
    });

    try {
      return await future;
    } catch (error) {
      print('SERVER REFRESH ERROR: $error');

      // Never destroy usable cached data because the network failed.
      return List<Booking>.from(bookings);
    }
  }

  // ============================================================
  // ACTUAL SERVER LOAD
  // ============================================================

  static Future<List<Booking>> _performServerRefresh() async {
    try {
      print('========================================');
      print('REFRESHING BOOKINGS FROM GOOGLE SHEETS');
      print('========================================');

      final uri = Uri.parse(googleScriptUrl).replace(
        queryParameters: {
          'action': 'get_bookings',
          '_t': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      print('LOAD STATUS: ${response.statusCode}');

      if (response.statusCode != 200) {
        print('LOAD FAILED: HTTP ${response.statusCode}');

        return List<Booking>.from(bookings);
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        print('LOAD FAILED: Invalid JSON response.');

        return List<Booking>.from(bookings);
      }

      if (decoded['success'] != true) {
        print('LOAD FAILED: ${decoded['message'] ?? 'Unknown server error'}');

        return List<Booking>.from(bookings);
      }

      final rawBookings = decoded['bookings'];

      if (rawBookings is! List) {
        print('LOAD FAILED: bookings list missing.');

        return List<Booking>.from(bookings);
      }

      final List<Booking> freshBookings = [];

      for (final item in rawBookings) {
        if (item is! Map) {
          continue;
        }

        final booking = _bookingFromServerMap(Map<String, dynamic>.from(item));

        freshBookings.add(booking);
      }

      // ----------------------------------------------------------
      // UPDATE MEMORY
      // ----------------------------------------------------------

      bookings
        ..clear()
        ..addAll(freshBookings);

      // ----------------------------------------------------------
      // SAVE LOCAL CACHE
      // ----------------------------------------------------------

      await _saveLocalCache();

      print('GOOGLE SHEETS REFRESH COMPLETE: ${bookings.length} bookings');

      return List<Booking>.from(bookings);
    } catch (error) {
      print('SERVER LOAD ERROR: $error');

      // Keep cached data.
      return List<Booking>.from(bookings);
    }
  }

  // ============================================================
  // SERVER BOOKING -> MODEL
  // ============================================================

  static Booking _bookingFromServerMap(Map<String, dynamic> item) {
    final securityAmount = _toDouble(item['securityAmount']);

    final securityStatus = item['securityStatus']?.toString() ?? '';

    final securityRefundDate = item['securityRefundDate']?.toString() ?? '';

    final damageAmount = _toDouble(item['damageAmount']);

    final damageStatus = item['damageStatus']?.toString() ?? '';

    final damageDate = item['damageDate']?.toString() ?? '';

    final damageNote = item['damageNote']?.toString() ?? '';

    return Booking(
      receiptNo: item['receiptNo']?.toString() ?? '',
      customerName: item['clientName']?.toString() ?? '',
      mobileNumber: item['phone']?.toString() ?? '',
      address: item['address']?.toString() ?? '',
      aadhaarNumber: item['aadhaarNo']?.toString() ?? '',
      eventType: item['eventType']?.toString() ?? '',
      eventDate: item['eventDate']?.toString() ?? '',
      totalAmount: _toDouble(item['totalAmount']),
      advanceAmount: _toDouble(item['advancePaid']),
      balanceAmount: _toDouble(item['balanceAmount']),
      totalPaidAmount: item['totalPaidAmount'] != null
          ? _toDouble(item['totalPaidAmount'])
          : _toDouble(item['advancePaid']),
      notes: item['notes']?.toString() ?? '',

      // SECURITY
      securityAmount: securityAmount > 0 ? securityAmount : 5000,

      securityStatus: securityStatus.isNotEmpty ? securityStatus : 'Deposited',

      securityRefundDate: securityRefundDate,

      // DAMAGE
      damageAmount: damageAmount > 0 ? damageAmount : 0,

      damageStatus: damageStatus.isNotEmpty ? damageStatus : 'No Damage',

      damageDate: damageDate,

      damageNote: damageNote,
    );
  }

  // ============================================================
  // BOOKING -> CACHE MAP
  // ============================================================

  static Map<String, dynamic> _bookingToCacheMap(Booking booking) {
    return {
      'receiptNo': booking.receiptNo,
      'customerName': booking.customerName,
      'mobileNumber': booking.mobileNumber,
      'address': booking.address,
      'aadhaarNumber': booking.aadhaarNumber,
      'eventType': booking.eventType,
      'eventDate': booking.eventDate,
      'totalAmount': booking.totalAmount,
      'advanceAmount': booking.advanceAmount,
      'balanceAmount': booking.balanceAmount,
      'totalPaidAmount': booking.totalPaidAmount,
      'notes': booking.notes,

      'securityAmount': booking.securityAmount,
      'securityStatus': booking.securityStatus,
      'securityRefundDate': booking.securityRefundDate,

      'damageAmount': booking.damageAmount,
      'damageStatus': booking.damageStatus,
      'damageDate': booking.damageDate,
      'damageNote': booking.damageNote,
    };
  }

  // ============================================================
  // CACHE MAP -> BOOKING
  // ============================================================

  static Booking? _bookingFromCacheMap(Map<String, dynamic> item) {
    try {
      return Booking(
        receiptNo: item['receiptNo']?.toString() ?? '',

        customerName: item['customerName']?.toString() ?? '',

        mobileNumber: item['mobileNumber']?.toString() ?? '',

        address: item['address']?.toString() ?? '',

        aadhaarNumber: item['aadhaarNumber']?.toString() ?? '',

        eventType: item['eventType']?.toString() ?? '',

        eventDate: item['eventDate']?.toString() ?? '',

        totalAmount: _toDouble(item['totalAmount']),

        advanceAmount: _toDouble(item['advanceAmount']),

        balanceAmount: _toDouble(item['balanceAmount']),

        totalPaidAmount: item['totalPaidAmount'] != null
            ? _toDouble(item['totalPaidAmount'])
            : _toDouble(item['advanceAmount']),

        notes: item['notes']?.toString() ?? '',

        securityAmount: _toDouble(item['securityAmount']) > 0
            ? _toDouble(item['securityAmount'])
            : 5000,

        securityStatus: item['securityStatus']?.toString() ?? 'Deposited',

        securityRefundDate: item['securityRefundDate']?.toString() ?? '',

        damageAmount: _toDouble(item['damageAmount']),

        damageStatus: item['damageStatus']?.toString() ?? 'No Damage',

        damageDate: item['damageDate']?.toString() ?? '',

        damageNote: item['damageNote']?.toString() ?? '',
      );
    } catch (error) {
      print('CACHE BOOKING PARSE ERROR: $error');

      return null;
    }
  }

  // ============================================================
  // POST REQUEST
  // ============================================================

  static Future<http.Response?> _sendPost(Map<String, dynamic> data) async {
    try {
      final client = http.Client();

      try {
        final request = http.Request('POST', Uri.parse(googleScriptUrl));

        request.followRedirects = false;

        request.headers['Content-Type'] = 'application/json';

        request.headers['Accept'] = 'application/json';

        request.body = jsonEncode(data);

        final response = await client
            .send(request)
            .timeout(const Duration(seconds: 20));

        final responseBody = await response.stream.bytesToString();

        print('POST STATUS: ${response.statusCode}');

        // --------------------------------------------------------
        // NORMAL RESPONSE
        // --------------------------------------------------------

        if (response.statusCode == 200) {
          return http.Response(
            responseBody,
            response.statusCode,
            headers: response.headers,
          );
        }

        // --------------------------------------------------------
        // GOOGLE REDIRECT
        // --------------------------------------------------------

        if (response.statusCode == 301 ||
            response.statusCode == 302 ||
            response.statusCode == 303 ||
            response.statusCode == 307 ||
            response.statusCode == 308) {
          final redirectUrl = response.headers['location'];

          if (redirectUrl == null || redirectUrl.isEmpty) {
            return null;
          }

          final redirectResponse = await client
              .get(
                Uri.parse(redirectUrl),
                headers: const {'Accept': 'application/json'},
              )
              .timeout(const Duration(seconds: 15));

          if (redirectResponse.statusCode == 200) {
            return redirectResponse;
          }

          return null;
        }

        return null;
      } finally {
        client.close();
      }
    } catch (error) {
      print('POST REQUEST ERROR: $error');

      return null;
    }
  }

  // ============================================================
  // GET REQUEST
  // ============================================================

  static Future<http.Response?> _sendGet(Map<String, dynamic> data) async {
    try {
      final queryParameters = <String, String>{};

      data.forEach((key, value) {
        queryParameters[key] = value?.toString() ?? '';
      });

      queryParameters['_t'] = DateTime.now().millisecondsSinceEpoch.toString();

      final uri = Uri.parse(
        googleScriptUrl,
      ).replace(queryParameters: queryParameters);

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        return null;
      }

      return response;
    } catch (error) {
      print('GET REQUEST ERROR: $error');

      return null;
    }
  }

  // ============================================================
  // ADD BOOKING
  // ============================================================

  static Future<bool> addBooking(Booking booking) async {
    try {
      booking.securityAmount = 5000;
      booking.securityStatus = 'Deposited';
      booking.securityRefundDate = '';

      booking.damageAmount = 0;
      booking.damageStatus = 'No Damage';
      booking.damageDate = '';
      booking.damageNote = '';

      final requestId =
          '${DateTime.now().microsecondsSinceEpoch}_${booking.customerName.hashCode}';

      final requestData = {
        'action': 'add_booking',
        'requestId': requestId,
        'clientName': booking.customerName,
        'address': booking.address,
        'phone': booking.mobileNumber,
        'aadhaarNo': booking.aadhaarNumber,
        'eventDate': booking.eventDate,
        'eventType': booking.eventType,
        'totalAmount': booking.totalAmount,
        'advancePaid': booking.advanceAmount,
        'balanceAmount': booking.balanceAmount,
        'status': booking.balanceAmount <= 0 ? 'Paid' : 'Confirmed',
        'notes': booking.notes,

        'securityAmount': booking.securityAmount,

        'securityStatus': booking.securityStatus,

        'securityRefundDate': booking.securityRefundDate,

        'damageAmount': booking.damageAmount,

        'damageStatus': booking.damageStatus,

        'damageDate': booking.damageDate,

        'damageNote': booking.damageNote,
      };

      final response = await _sendGet(requestData);

      // --------------------------------------------------------
      // RESPONSE LOST
      // --------------------------------------------------------

      if (response == null) {
        return await _recoverAddedBooking(booking);
      }

      if (response.statusCode != 200) {
        return await _recoverAddedBooking(booking);
      }

      try {
        final decoded = jsonDecode(response.body);

        if (decoded is Map && decoded['success'] == true) {
          _applyAddedBookingResponse(booking, decoded);

          // ----------------------------------------------------
          // UPDATE LOCAL CACHE IMMEDIATELY
          // ----------------------------------------------------

          bookings.removeWhere((item) => item.receiptNo == booking.receiptNo);

          bookings.add(booking);

          await _saveLocalCache();

          return true;
        }

        return await _recoverAddedBooking(booking);
      } catch (_) {
        return await _recoverAddedBooking(booking);
      }
    } catch (error) {
      print('ADD BOOKING ERROR: $error');

      return await _recoverAddedBooking(booking);
    }
  }

  // ============================================================
  // RECOVER ADD BOOKING
  // ============================================================

  static Future<bool> _recoverAddedBooking(Booking booking) async {
    try {
      final serverBookings = await _refreshFromServer();

      final matches = serverBookings.where((item) {
        final sameDate = item.eventDate.trim() == booking.eventDate.trim();

        final samePhone =
            item.mobileNumber.trim() == booking.mobileNumber.trim();

        final sameCustomer =
            item.customerName.trim().toLowerCase() ==
            booking.customerName.trim().toLowerCase();

        final sameTotal = (item.totalAmount - booking.totalAmount).abs() < 0.01;

        final sameAdvance =
            (item.advanceAmount - booking.advanceAmount).abs() < 0.01;

        return sameDate &&
            samePhone &&
            sameCustomer &&
            sameTotal &&
            sameAdvance &&
            item.receiptNo.trim().isNotEmpty;
      }).toList();

      if (matches.isEmpty) {
        return false;
      }

      final recovered = matches.last;

      booking.receiptNo = recovered.receiptNo;

      booking.securityAmount = recovered.securityAmount;

      booking.securityStatus = recovered.securityStatus;

      booking.securityRefundDate = recovered.securityRefundDate;

      booking.damageAmount = recovered.damageAmount;

      booking.damageStatus = recovered.damageStatus;

      booking.damageDate = recovered.damageDate;

      booking.damageNote = recovered.damageNote;

      booking.totalPaidAmount = recovered.totalPaidAmount;

      bookings.removeWhere((item) => item.receiptNo == booking.receiptNo);

      bookings.add(booking);

      await _saveLocalCache();

      return true;
    } catch (error) {
      print('BOOKING RECOVERY ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // APPLY ADD RESPONSE
  // ============================================================

  static void _applyAddedBookingResponse(
    Booking booking,
    Map<dynamic, dynamic> data,
  ) {
    booking.receiptNo = data['receiptNo']?.toString() ?? '';

    booking.securityAmount = _toDouble(data['securityAmount']);

    if (booking.securityAmount <= 0) {
      booking.securityAmount = 5000;
    }

    booking.securityStatus = data['securityStatus']?.toString() ?? 'Deposited';

    booking.securityRefundDate = data['securityRefundDate']?.toString() ?? '';

    booking.damageAmount = _toDouble(data['damageAmount']);

    booking.damageStatus = data['damageStatus']?.toString() ?? 'No Damage';

    booking.damageDate = data['damageDate']?.toString() ?? '';

    booking.damageNote = data['damageNote']?.toString() ?? '';
  }

  // ============================================================
  // UPDATE BOOKING
  // ============================================================

  static Future<bool> updateBooking(Booking booking) async {
    try {
      final response = await _sendGet({
        'action': 'update_booking',

        'sessionToken': await _getAuthToken(),

        'receiptNo': booking.receiptNo,

        'clientName': booking.customerName,

        'address': booking.address,

        'phone': booking.mobileNumber,

        'aadhaarNo': booking.aadhaarNumber,

        'eventDate': booking.eventDate,

        'eventType': booking.eventType,

        'totalAmount': booking.totalAmount,

        'advancePaid': booking.advanceAmount,

        'balanceAmount': booking.balanceAmount,

        'totalPaidAmount': booking.totalPaidAmount,

        'status': booking.totalPaidAmount >= booking.totalAmount
            ? 'Paid'
            : booking.totalPaidAmount > 0
            ? 'Partially Paid'
            : 'Confirmed',

        'notes': booking.notes,

        'securityAmount': booking.securityAmount,

        'securityStatus': booking.securityStatus,

        'securityRefundDate': booking.securityRefundDate,

        'damageAmount': booking.damageAmount,

        'damageStatus': booking.damageStatus,

        'damageDate': booking.damageDate,

        'damageNote': booking.damageNote,
      });

      if (response == null) {
        return false;
      }

      if (response.statusCode != 200) {
        return false;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map || decoded['success'] != true) {
        return false;
      }

      final data = Map<String, dynamic>.from(decoded);

      // ------------------------------------------------------
      // USE THE VALUES CONFIRMED BY GOOGLE SHEETS.
      //
      // This is important because PaymentHistory is the source
      // of truth for Total Paid / Balance after an amount edit.
      // ------------------------------------------------------

      if (data['totalAmount'] != null) {
        booking.totalAmount = _toDouble(data['totalAmount']);
      }

      if (data['advancePaid'] != null) {
        booking.advanceAmount = _toDouble(data['advancePaid']);
      }

      if (data['totalPaidAmount'] != null) {
        booking.totalPaidAmount = _toDouble(data['totalPaidAmount']);
      } else if (data['advancePaid'] != null) {
        booking.totalPaidAmount = _toDouble(data['advancePaid']);
      }

      if (data['balanceAmount'] != null) {
        booking.balanceAmount = _toDouble(data['balanceAmount']);
      } else {
        booking.balanceAmount = booking.totalAmount - booking.totalPaidAmount;

        if (booking.balanceAmount < 0) {
          booking.balanceAmount = 0;
        }
      }

      final returnedSecurityAmount = _toDouble(data['securityAmount']);

      if (returnedSecurityAmount > 0) {
        booking.securityAmount = returnedSecurityAmount;
      }

      final returnedSecurityStatus = data['securityStatus']?.toString() ?? '';

      if (returnedSecurityStatus.isNotEmpty) {
        booking.securityStatus = returnedSecurityStatus;
      }

      booking.securityRefundDate = data['securityRefundDate']?.toString() ?? '';

      booking.damageAmount = _toDouble(data['damageAmount']);

      booking.damageStatus =
          data['damageStatus']?.toString() ??
          (booking.damageAmount > 0 ? 'Recorded' : 'No Damage');

      booking.damageDate = data['damageDate']?.toString() ?? '';

      booking.damageNote = data['damageNote']?.toString() ?? '';

      if (data['totalPaidAmount'] != null) {
        booking.totalPaidAmount = _toDouble(data['totalPaidAmount']);
      }

      final index = bookings.indexWhere(
        (item) => item.receiptNo == booking.receiptNo,
      );

      if (index != -1) {
        bookings[index] = booking;
      } else {
        bookings.add(booking);
      }

      await _saveLocalCache();

      // ------------------------------------------------------
      // ONE SERVER REFRESH.
      //
      // The new Apps Script keeps PaymentHistory synchronized,
      // so this refresh is now safe and confirms persistence.
      // ------------------------------------------------------

      try {
        final refreshed = await _performServerRefresh();

        Booking? refreshedBooking;

        for (final item in refreshed) {
          if (item.receiptNo == booking.receiptNo) {
            refreshedBooking = item;
            break;
          }
        }

        if (refreshedBooking != null) {
          booking.totalAmount = refreshedBooking.totalAmount;

          booking.advanceAmount = refreshedBooking.advanceAmount;

          booking.balanceAmount = refreshedBooking.balanceAmount;

          booking.totalPaidAmount = refreshedBooking.totalPaidAmount;

          final refreshedIndex = bookings.indexWhere(
            (item) => item.receiptNo == booking.receiptNo,
          );

          if (refreshedIndex != -1) {
            bookings[refreshedIndex] = booking;
          }

          await _saveLocalCache();
        }
      } catch (_) {
        // The values returned by updateBooking are already
        // confirmed by Google Sheets, so a failed follow-up
        // refresh must not make a successful edit look failed.
      }

      return true;
    } catch (error) {
      print('UPDATE BOOKING ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // REFUND SECURITY
  // ============================================================

  static Future<bool> refundSecurity(Booking booking) async {
    try {
      if (booking.receiptNo.isEmpty) {
        return false;
      }

      if (booking.securityStatus.toLowerCase() == 'returned') {
        return false;
      }

      final response = await _sendPost({
        'action': 'refund_security',
        'receiptNo': booking.receiptNo,
      });

      if (response == null) {
        return false;
      }

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is Map && data['success'] == true) {
        booking.securityAmount = _toDouble(data['securityAmount']);

        if (booking.securityAmount <= 0) {
          booking.securityAmount = 5000;
        }

        booking.securityStatus =
            data['securityStatus']?.toString() ?? 'Returned';

        booking.securityRefundDate =
            data['securityRefundDate']?.toString() ?? '';

        final index = bookings.indexWhere(
          (item) => item.receiptNo == booking.receiptNo,
        );

        if (index != -1) {
          bookings[index] = booking;
        }

        await _saveLocalCache();

        return true;
      }

      return false;
    } catch (error) {
      print('REFUND SECURITY ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // LOAD SECURITY / DAMAGE
  // ============================================================

  static Future<bool> loadSecurityDamage(Booking booking) async {
    try {
      if (booking.receiptNo.trim().isEmpty) {
        return false;
      }

      final uri = Uri.parse(googleScriptUrl).replace(
        queryParameters: {
          'action': 'get_security_damage',
          'receiptNo': booking.receiptNo.trim(),
          '_t': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map || data['success'] != true) {
        return false;
      }

      booking.securityAmount = _toDouble(data['securityAmount']);

      if (booking.securityAmount <= 0) {
        booking.securityAmount = 5000;
      }

      booking.securityStatus =
          data['securityStatus']?.toString() ?? 'Deposited';

      booking.securityRefundDate = data['securityRefundDate']?.toString() ?? '';

      booking.damageAmount = _toDouble(data['damageAmount']);

      if (booking.damageAmount < 0) {
        booking.damageAmount = 0;
      }

      booking.damageStatus =
          data['damageStatus']?.toString() ??
          (booking.damageAmount > 0 ? 'Recorded' : 'No Damage');

      booking.damageDate = data['damageDate']?.toString() ?? '';

      booking.damageNote = data['damageNote']?.toString() ?? '';

      if (data['totalPaidAmount'] != null) {
        booking.totalPaidAmount = _toDouble(data['totalPaidAmount']);
      }

      final index = bookings.indexWhere(
        (item) => item.receiptNo == booking.receiptNo,
      );

      if (index != -1) {
        bookings[index] = booking;
      }

      await _saveLocalCache();

      return true;
    } catch (error) {
      print('LOAD SECURITY/DAMAGE ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // UPDATE SECURITY / DAMAGE
  // ============================================================

  static Future<bool> updateSecurityDamage({
    required Booking booking,
    required double securityAmount,
    required String securityStatus,
    required String securityRefundDate,
    required double damageAmount,
    required String damageStatus,
    required String damageDate,
    required String damageNote,
  }) async {
    try {
      if (booking.receiptNo.trim().isEmpty) {
        return false;
      }

      if (securityAmount < 0 || damageAmount < 0) {
        return false;
      }

      String finalSecurityStatus = securityStatus.trim();

      if (finalSecurityStatus != 'Deposited' &&
          finalSecurityStatus != 'Returned' &&
          finalSecurityStatus != 'Not Returned') {
        finalSecurityStatus = 'Deposited';
      }

      String finalDamageStatus = damageStatus.trim();

      if (damageAmount > 0) {
        if (finalDamageStatus.isEmpty || finalDamageStatus == 'No Damage') {
          finalDamageStatus = 'Recorded';
        }

        finalSecurityStatus = 'Not Returned';
      } else {
        finalDamageStatus = 'No Damage';
      }

      final finalRefundDate = finalSecurityStatus == 'Returned'
          ? securityRefundDate.trim()
          : '';

      final finalDamageDate = damageAmount > 0 ? damageDate.trim() : '';

      final response = await _sendGet({
        'action': 'update_security_damage',

        'receiptNo': booking.receiptNo.trim(),

        'securityAmount': securityAmount,

        'securityStatus': finalSecurityStatus,

        'securityRefundDate': finalRefundDate,

        'damageAmount': damageAmount,

        'damageStatus': finalDamageStatus,

        'damageDate': finalDamageDate,

        'damageNote': damageNote.trim(),
      });

      if (response == null || response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map || data['success'] != true) {
        return false;
      }

      final returnedSecurityAmount = _toDouble(data['securityAmount']);

      booking.securityAmount = returnedSecurityAmount > 0
          ? returnedSecurityAmount
          : securityAmount;

      booking.securityStatus =
          data['securityStatus']?.toString() ?? finalSecurityStatus;

      booking.securityRefundDate =
          data['securityRefundDate']?.toString() ?? finalRefundDate;

      booking.damageAmount = _toDouble(data['damageAmount']);

      booking.damageStatus =
          data['damageStatus']?.toString() ?? finalDamageStatus;

      booking.damageDate = data['damageDate']?.toString() ?? finalDamageDate;

      booking.damageNote = data['damageNote']?.toString() ?? damageNote.trim();

      final index = bookings.indexWhere(
        (item) => item.receiptNo == booking.receiptNo,
      );

      if (index != -1) {
        bookings[index] = booking;
      }

      await _saveLocalCache();

      return true;
    } catch (error) {
      print('UPDATE SECURITY/DAMAGE ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // DELETE BOOKING
  // ============================================================

  static Future<bool> deleteBooking(String receiptNo) async {
    try {
      final response = await _sendPost({
        'action': 'delete_booking',

        'sessionToken': await _getAuthToken(),

        'receiptNo': receiptNo,
      });

      if (response == null || response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is Map && data['success'] == true) {
        bookings.removeWhere((booking) => booking.receiptNo == receiptNo);

        await _saveLocalCache();

        return true;
      }

      return false;
    } catch (error) {
      print('DELETE BOOKING ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // AUTH TOKEN
  // ============================================================

  static Future<String> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString('session_token') ?? '';
  }

  // ============================================================
  // UPLOAD AADHAAR PHOTO
  // ============================================================

  static Future<bool> uploadAadhaarPhoto({
    required String receiptNo,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      final token = await _getAuthToken();

      if (token.isEmpty || receiptNo.trim().isEmpty || bytes.isEmpty) {
        return false;
      }

      final requestData = {
        'action': 'upload_aadhaar_photo',

        'receiptNo': receiptNo.trim(),

        'fileName': fileName,

        'mimeType': mimeType,

        'base64': base64Encode(bytes),

        'sessionToken': token,
      };

      var response = await _sendPost(requestData);

      if (response == null || response.statusCode != 200) {
        await Future<void>.delayed(const Duration(milliseconds: 500));

        response = await _sendPost(requestData);
      }

      if (response == null || response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      return data is Map && data['success'] == true;
    } catch (error) {
      print('UPLOAD AADHAAR PHOTO ERROR: $error');

      return false;
    }
  }

  // ============================================================
  // LOAD AADHAAR PHOTO
  // ============================================================

  static Future<Uint8List?> loadAadhaarPhoto(String receiptNo) async {
    try {
      final token = await _getAuthToken();

      if (token.isEmpty || receiptNo.trim().isEmpty) {
        return null;
      }

      final response = await _sendPost({
        'action': 'get_aadhaar_photo',

        'receiptNo': receiptNo.trim(),

        'sessionToken': token,
      });

      if (response == null || response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      if (data is! Map || data['success'] != true) {
        return null;
      }

      final encoded = data['base64']?.toString() ?? '';

      if (encoded.isEmpty) {
        return null;
      }

      return base64Decode(encoded);
    } catch (error) {
      print('LOAD AADHAAR PHOTO ERROR: $error');

      return null;
    }
  }

  // ============================================================
  // GET BOOKINGS
  // ============================================================

  static List<Booking> getBookings() {
    return List<Booking>.from(bookings);
  }

  // ============================================================
  // FORCE REFRESH
  //
  // Use this for a manual refresh button.
  // ============================================================

  static Future<List<Booking>> refreshBookings() async {
    return _refreshFromServer();
  }

  // ============================================================
  // CLEAR BOOKINGS
  // ============================================================

  static Future<void> clearAllBookings() async {
    bookings.clear();

    _cacheLoaded = true;

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_cacheKey);
    } catch (error) {
      print('CLEAR CACHE ERROR: $error');
    }
  }

  // ============================================================
  // DOUBLE CONVERSION
  // ============================================================

  static double _toDouble(dynamic value) {
    if (value == null) {
      return 0;
    }

    String text = value.toString();

    text = text.replaceAll(',', '').replaceAll('₹', '').trim();

    return double.tryParse(text) ?? 0;
  }
}
