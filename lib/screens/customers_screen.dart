import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';

import 'booking_details_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  // ==========================================================
  // GRAND PALACE THEME
  // ==========================================================

  static const Color darkPink = Color(0xffC2185B);
  static const Color mainPink = Color(0xffD81B60);
  static const Color lightPink = Color(0xffFCE4EC);
  static const Color veryLightPink = Color(0xfffff4f7);

  static const Color cream = Color(0xfffffaf5);

  static const Color darkText = Color(0xff242124);
  static const Color greyText = Color(0xff777277);

  static const Color lightOrange = Color(0xfffff0dc);
  static const Color orange = Color(0xffE58A2B);

  List<Booking> bookings = [];

  bool isLoading = true;

  String searchText = '';

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadCustomers();
  }

  // ==========================================================
  // LOAD CUSTOMERS
  // ==========================================================

  Future<void> loadCustomers() async {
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

      setState(() {
        bookings = loadedBookings;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: darkPink,
          content: Text(
            "Could not load customers: $error",
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  // ==========================================================
  // UNIQUE CUSTOMERS
  // ==========================================================

  List<Map<String, dynamic>> get customers {
    final Map<String, Map<String, dynamic>> customerMap = {};

    for (final booking in bookings) {
      final name = booking.customerName.trim();
      final mobile = booking.mobileNumber.trim();

      final key = mobile.isNotEmpty ? mobile : name.toLowerCase();

      if (key.isEmpty) {
        continue;
      }

      if (!customerMap.containsKey(key)) {
        customerMap[key] = {
          'name': name.isEmpty ? 'Unknown Customer' : name,
          'mobile': mobile,
          'address': booking.address,
          'bookingCount': 0,
          'totalAmount': 0.0,
          'advanceAmount': 0.0,
          'balanceAmount': 0.0,
          'bookings': <Booking>[],
        };
      }

      final customer = customerMap[key]!;

      customer['bookingCount'] = (customer['bookingCount'] as int) + 1;

      customer['totalAmount'] =
          (customer['totalAmount'] as double) + booking.totalAmount;

      customer['advanceAmount'] =
          (customer['advanceAmount'] as double) + booking.advanceAmount;

      customer['balanceAmount'] =
          (customer['balanceAmount'] as double) + booking.balanceAmount;

      if ((customer['address'] as String).isEmpty) {
        customer['address'] = booking.address;
      }

      final customerBookings = customer['bookings'] as List<Booking>;
      customerBookings.add(booking);
    }

    final result = customerMap.values.toList();

    result.sort(
      (a, b) => (a['name'] as String).toLowerCase().compareTo(
        (b['name'] as String).toLowerCase(),
      ),
    );

    return result;
  }

  // ==========================================================
  // FILTER CUSTOMERS
  // ==========================================================

  List<Map<String, dynamic>> get filteredCustomers {
    final query = searchText.trim().toLowerCase();

    if (query.isEmpty) {
      return customers;
    }

    return customers.where((customer) {
      final name = (customer['name'] as String).toLowerCase();
      final mobile = (customer['mobile'] as String).toLowerCase();
      final address = (customer['address'] as String).toLowerCase();

      return name.contains(query) ||
          mobile.contains(query) ||
          address.contains(query);
    }).toList();
  }

  // ==========================================================
  // MONEY
  // ==========================================================

  String money(double amount) {
    return "₹${amount.toStringAsFixed(0)}";
  }

  // ==========================================================
  // DATE PARSING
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
        try {
          return DateTime(year, month, day);
        } catch (_) {
          return null;
        }
      }
    }

    return DateTime.tryParse(text);
  }

  // ==========================================================
  // UPCOMING BOOKINGS
  // ==========================================================

  List<Booking> getUpcomingBookings(Map<String, dynamic> customer) {
    final today = DateTime.now();

    final list = (customer['bookings'] as List<Booking>).where((booking) {
      final date = parseDate(booking.eventDate);

      if (date == null) {
        return false;
      }

      final normalized = DateTime(date.year, date.month, date.day);
      final todayNormalized = DateTime(today.year, today.month, today.day);

      return !normalized.isBefore(todayNormalized);
    }).toList();

    list.sort((a, b) {
      final aDate = parseDate(a.eventDate);
      final bDate = parseDate(b.eventDate);

      if (aDate == null && bDate == null) {
        return 0;
      }

      if (aDate == null) {
        return 1;
      }

      if (bDate == null) {
        return -1;
      }

      return aDate.compareTo(bDate);
    });

    return list.take(3).toList();
  }

  // ==========================================================
  // REPEAT CUSTOMER
  // ==========================================================

  bool isRepeatCustomer(Map<String, dynamic> customer) {
    return (customer['bookingCount'] as int) >= 2;
  }

  // ==========================================================
  // CALL CUSTOMER
  // ==========================================================

  Future<void> callCustomer(String mobile) async {
    final cleaned = mobile.replaceAll(RegExp(r'[^0-9+]'), '');

    if (cleaned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No mobile number is available for this customer."),
        ),
      );
      return;
    }

    final uri = Uri.parse("tel:$cleaned");

    try {
      final launched = await launchUrl(uri);

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open the phone dialer.")),
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not call customer: $error")),
      );
    }
  }

  // ==========================================================
  // OPEN BOOKING DETAILS
  // ==========================================================

  Future<void> openBooking(Booking booking) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BookingDetailsScreen(booking: booking)),
    );

    await loadCustomers();
  }

  // ==========================================================
  // SUMMARY CARD
  // ==========================================================

  Widget summaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lightPink, width: 1),
        boxShadow: [
          BoxShadow(
            color: darkPink.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: greyText, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CUSTOMER CARD
  // ==========================================================

  Widget customerCard(Map<String, dynamic> customer) {
    final name = customer['name'] as String;
    final mobile = customer['mobile'] as String;
    final address = customer['address'] as String;
    final bookingCount = customer['bookingCount'] as int;
    final totalAmount = customer['totalAmount'] as double;
    final advanceAmount = customer['advanceAmount'] as double;
    final balanceAmount = customer['balanceAmount'] as double;

    final customerBookings = customer['bookings'] as List<Booking>;

    final upcoming = getUpcomingBookings(customer);

    final repeat = isRepeatCustomer(customer);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: repeat ? Color(0xffffdfb4) : lightPink,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.055),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: lightPink.withValues(alpha: 0.45),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          iconColor: darkPink,
          collapsedIconColor: Colors.grey.shade600,

          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: repeat ? lightOrange : lightPink,
              shape: BoxShape.circle,
            ),
            child: Icon(
              repeat ? Icons.star : Icons.person,
              color: repeat ? orange : darkPink,
              size: 22,
            ),
          ),

          title: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: darkText,
                  ),
                ),
              ),

              if (repeat)
                Container(
                  margin: const EdgeInsets.only(left: 7),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: lightOrange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "REPEAT",
                    style: TextStyle(
                      color: orange,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              mobile.isEmpty
                  ? "$bookingCount booking(s)"
                  : "$mobile • $bookingCount booking(s)",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: greyText, fontSize: 13),
            ),
          ),

          children: [
            const Divider(height: 1, color: lightPink),

            const SizedBox(height: 14),

            if (address.isNotEmpty)
              informationRow(Icons.location_on_outlined, "Address", address),

            if (mobile.isNotEmpty)
              informationRow(Icons.phone_outlined, "Mobile", mobile),

            if (mobile.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => callCustomer(mobile),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: darkPink,
                    side: const BorderSide(color: darkPink),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 19),
                  label: const Text(
                    "CALL CUSTOMER",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),

            const SizedBox(height: 14),

            // ==================================================
            // AMOUNTS
            // ==================================================
            Row(
              children: [
                Expanded(child: amountBox("Total", totalAmount, darkPink)),
                const SizedBox(width: 8),
                Expanded(
                  child: amountBox(
                    "Advance",
                    advanceAmount,
                    const Color(0xff8B4963),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: amountBox(
                    "Balance",
                    balanceAmount,
                    balanceAmount > 0 ? orange : darkPink,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ==================================================
            // UPCOMING EVENTS
            // ==================================================
            if (upcoming.isNotEmpty) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Upcoming Events",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
              ),

              const SizedBox(height: 9),

              ...upcoming.map(
                (booking) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: veryLightPink,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: lightPink),
                  ),
                  child: ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: lightPink,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.event_outlined,
                        color: darkPink,
                        size: 19,
                      ),
                    ),
                    title: Text(
                      booking.eventType,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    subtitle: Text(
                      "${booking.eventDate}"
                      "${booking.receiptNo.isEmpty ? '' : ' • ${booking.receiptNo}'}",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: booking.balanceAmount > 0
                        ? Text(
                            money(booking.balanceAmount),
                            style: const TextStyle(
                              color: orange,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : const Text(
                            "PAID",
                            style: TextStyle(
                              color: darkPink,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                    onTap: () => openBooking(booking),
                  ),
                ),
              ),

              const SizedBox(height: 12),
            ],

            // ==================================================
            // BOOKING HISTORY
            // ==================================================
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Booking History",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ),

            const SizedBox(height: 8),

            ...customerBookings.map((booking) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: lightPink,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.event_outlined,
                    color: darkPink,
                    size: 18,
                  ),
                ),
                title: Text(
                  booking.receiptNo.isEmpty ? "Booking" : booking.receiptNo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                ),
                subtitle: Text(
                  "${booking.eventType} • ${booking.eventDate}",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  money(booking.totalAmount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkPink,
                  ),
                ),
                onTap: () => openBooking(booking),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // INFORMATION ROW
  // ==========================================================

  Widget informationRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: darkPink),
          const SizedBox(width: 8),
          Text(
            "$title: ",
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: greyText)),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // AMOUNT BOX
  // ==========================================================

  Widget amountBox(String title, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11, color: greyText)),
          const SizedBox(height: 3),
          Text(
            money(amount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final customerList = filteredCustomers;

    final repeatCount = customers.where(isRepeatCustomer).length;

    final outstandingTotal = customers.fold<double>(
      0,
      (sum, customer) => sum + (customer['balanceAmount'] as double),
    );

    return Scaffold(
      backgroundColor: cream,

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkText,
        elevation: 0,
        surfaceTintColor: Colors.white,

        title: const Text(
          "Customers",
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),

        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: isLoading ? null : loadCustomers,
            icon: const Icon(Icons.refresh_rounded, color: darkPink),
          ),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: RefreshIndicator(
        color: darkPink,
        backgroundColor: Colors.white,
        onRefresh: loadCustomers,

        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // =================================================
              // HEADER
              // =================================================
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: lightPink,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.people_alt_outlined,
                      color: darkPink,
                      size: 25,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Customer Management",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          "${customers.length} unique customer"
                          "${customers.length == 1 ? '' : 's'}",
                          style: const TextStyle(color: greyText, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // =================================================
              // CUSTOMER SUMMARY
              // =================================================
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 750;

                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: wide ? 3 : 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: wide ? 2.8 : 1.9,
                    children: [
                      summaryCard(
                        "Total Customers",
                        customers.length.toString(),
                        Icons.people_outline,
                        darkPink,
                      ),

                      summaryCard(
                        "Repeat Customers",
                        repeatCount.toString(),
                        Icons.star_outline,
                        orange,
                      ),

                      summaryCard(
                        "Outstanding",
                        money(outstandingTotal),
                        Icons.account_balance_wallet_outlined,
                        mainPink,
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 20),

              // =================================================
              // SEARCH
              // =================================================
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: darkPink.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: TextField(
                  onChanged: (value) {
                    setState(() {
                      searchText = value;
                    });
                  },

                  decoration: InputDecoration(
                    hintText: "Search by name, mobile or address",

                    hintStyle: const TextStyle(color: Colors.grey),

                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: darkPink,
                    ),

                    suffixIcon: searchText.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              setState(() {
                                searchText = '';
                              });
                            },
                            icon: const Icon(
                              Icons.clear_rounded,
                              color: greyText,
                            ),
                          )
                        : null,

                    filled: true,
                    fillColor: Colors.white,

                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 5,
                    ),

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),

                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: lightPink),
                    ),

                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(color: darkPink, width: 1.3),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              if (isLoading)
                const LinearProgressIndicator(
                  color: darkPink,
                  backgroundColor: lightPink,
                  minHeight: 3,
                ),

              const SizedBox(height: 15),

              // =================================================
              // EMPTY STATE
              // =================================================
              if (!isLoading && customerList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: lightPink),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: const BoxDecoration(
                          color: lightPink,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.people_outline,
                          size: 34,
                          color: darkPink,
                        ),
                      ),

                      const SizedBox(height: 15),

                      const Text(
                        "No customers found",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: darkText,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        searchText.isNotEmpty
                            ? "Try another search."
                            : "Customers will appear here after bookings are added.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: greyText),
                      ),
                    ],
                  ),
                ),

              // =================================================
              // CUSTOMER LIST
              // =================================================
              ...customerList.map(customerCard),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
