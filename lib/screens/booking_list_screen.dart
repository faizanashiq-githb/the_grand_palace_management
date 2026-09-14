import 'package:flutter/material.dart';

import '../app_language.dart';
import '../models/booking.dart';
import '../services/booking_service.dart';
import 'booking_details_screen.dart';

class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  // ==========================================================
  // GRAND PALACE THEME COLORS
  // ==========================================================

  static const Color darkPink = Color(0xffA83F68);
  static const Color deepPink = Color(0xff8F3157);
  static const Color lightPink = Color(0xffE9A8BC);
  static const Color softPink = Color(0xffF8DCE6);
  static const Color palePink = Color(0xffFDF1F5);

  static const Color cream = Color(0xffFFFDF8);
  static const Color pageBackground = Color(0xffFBF7F8);

  static const Color darkText = Color(0xff292326);
  static const Color greyText = Color(0xff7A7075);

  // ==========================================================
  // DATA
  // ==========================================================

  List<Booking> bookings = [];

  bool isLoading = true;

  String searchText = '';

  String selectedFilter = "All";

  String selectedSort = "Event Date";

  final TextEditingController searchController = TextEditingController();

  final List<String> filters = [
    "All",
    "Upcoming",
    "Balance Due",
    "Paid",
    "Past",
  ];

  // ==========================================================
  // LANGUAGE
  // ==========================================================

  String tr(String english, String hindi) {
    return AppLanguage.text(english, hindi);
  }

  String filterLabel(String value) {
    switch (value) {
      case "Upcoming":
        return tr("Upcoming", "आगामी");
      case "Balance Due":
        return tr("Balance Due", "बाकी राशि");
      case "Paid":
        return tr("Paid", "भुगतान पूर्ण");
      case "Past":
        return tr("Past", "पिछली");
      case "All":
      default:
        return tr("All", "सभी");
    }
  }

  String sortLabel(String value) {
    switch (value) {
      case "Customer Name":
        return tr("Customer Name", "ग्राहक का नाम");
      case "Balance Due":
        return tr("Balance Due", "बाकी राशि");
      case "Total Amount":
        return tr("Total Amount", "कुल राशि");
      case "Event Date":
      default:
        return tr("Event Date", "इवेंट की तारीख");
    }
  }

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ==========================================================
  // LOAD BOOKINGS
  // ==========================================================

  Future<void> loadBookings() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final result = await BookingService.loadBookings();

      if (!mounted) {
        return;
      }

      setState(() {
        bookings = result;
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
          backgroundColor: deepPink,
          content: Text(
            tr(
              "Could not load bookings: $error",
              "बुकिंग लोड नहीं हो सकीं: $error",
            ),
          ),
        ),
      );
    }
  }

  // ==========================================================
  // MONEY
  // ==========================================================

  String formatAmount(double amount) {
    return "₹${amount.toStringAsFixed(2)}";
  }

  // ==========================================================
  // DATE
  // ==========================================================

  DateTime? parseDate(String value) {
    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    final parts = text.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);

      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }

    return DateTime.tryParse(text);
  }

  DateTime? normalizedDate(String value) {
    final date = parseDate(value);

    if (date == null) {
      return null;
    }

    return DateTime(date.year, date.month, date.day);
  }

  // ==========================================================
  // STATUS
  // ==========================================================

  Color getStatusColor(Booking booking) {
    if (booking.balanceAmount <= 0) {
      return const Color(0xff4F8A63);
    }

    return const Color(0xffC47A3C);
  }

  String getStatus(Booking booking) {
    if (booking.balanceAmount <= 0) {
      return tr("Paid", "भुगतान पूर्ण");
    }

    return tr("Balance Due", "बाकी राशि");
  }

  // ==========================================================
  // SORT
  // ==========================================================

  void applySort(List<Booking> result) {
    switch (selectedSort) {
      case "Customer Name":
        result.sort(
          (a, b) => a.customerName.toLowerCase().compareTo(
            b.customerName.toLowerCase(),
          ),
        );
        break;

      case "Balance Due":
        result.sort((a, b) => b.balanceAmount.compareTo(a.balanceAmount));
        break;

      case "Total Amount":
        result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
        break;

      case "Event Date":
      default:
        result.sort((a, b) {
          final dateA = normalizedDate(a.eventDate);
          final dateB = normalizedDate(b.eventDate);

          if (dateA != null && dateB != null) {
            return dateA.compareTo(dateB);
          }

          if (dateA != null) return -1;
          if (dateB != null) return 1;

          return 0;
        });
    }
  }

  // ==========================================================
  // FILTER
  // ==========================================================

  List<Booking> get filteredBookings {
    final query = searchText.trim().toLowerCase();

    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    final result = bookings.where((booking) {
      if (query.isNotEmpty) {
        final customerName = booking.customerName.toLowerCase();
        final mobile = booking.mobileNumber.toLowerCase();
        final receipt = booking.receiptNo.toLowerCase();
        final eventType = booking.eventType.toLowerCase();
        final eventDate = booking.eventDate.toLowerCase();
        final address = booking.address.toLowerCase();

        final matchesSearch =
            customerName.contains(query) ||
            mobile.contains(query) ||
            receipt.contains(query) ||
            eventType.contains(query) ||
            eventDate.contains(query) ||
            address.contains(query);

        if (!matchesSearch) {
          return false;
        }
      }

      final eventDate = normalizedDate(booking.eventDate);

      switch (selectedFilter) {
        case "Upcoming":
          if (eventDate == null) {
            return false;
          }
          return !eventDate.isBefore(today);

        case "Balance Due":
          return booking.balanceAmount > 0;

        case "Paid":
          return booking.balanceAmount <= 0;

        case "Past":
          if (eventDate == null) {
            return false;
          }
          return eventDate.isBefore(today);

        case "All":
        default:
          return true;
      }
    }).toList();

    applySort(result);

    return result;
  }

  // ==========================================================
  // OPEN DETAILS
  // ==========================================================

  Future<void> openBookingDetails(Booking booking) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingDetailsScreen(booking: booking),
      ),
    );

    await loadBookings();
  }

  // ==========================================================
  // FILTER CHIP
  // ==========================================================

  Widget filterChip(String filter) {
    final bool selected = selectedFilter == filter;

    return ChoiceChip(
      label: Text(
        filterLabel(filter),
        style: TextStyle(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedColor: darkPink,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? darkPink : lightPink.withValues(alpha: 0.55),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      labelStyle: TextStyle(color: selected ? Colors.white : darkText),
      onSelected: (_) {
        setState(() {
          selectedFilter = filter;
        });
      },
    );
  }

  // ==========================================================
  // BOOKING CARD
  // ==========================================================

  Widget bookingCard(Booking booking) {
    final statusColor = getStatusColor(booking);

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 1.5,
      color: Colors.white,
      shadowColor: darkPink.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: lightPink.withValues(alpha: 0.28)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          openBookingDetails(booking);
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==================================================
              // RECEIPT + STATUS
              // ==================================================
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: softPink,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        booking.receiptNo.isEmpty
                            ? tr("Receipt No: —", "रसीद नंबर: —")
                            : "${tr("Receipt No:", "रसीद नंबर:")} ${booking.receiptNo}",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: deepPink,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Text(
                      getStatus(booking),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ==================================================
              // CUSTOMER
              // ==================================================
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: softPink,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: lightPink.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: darkPink,
                      size: 27,
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.customerName.trim().isEmpty
                              ? tr("Unknown Customer", "अज्ञात ग्राहक")
                              : booking.customerName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: darkText,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: palePink,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            booking.eventType,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: darkPink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cream,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: lightPink.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: darkPink,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Divider(height: 1, color: lightPink.withValues(alpha: 0.28)),

              const SizedBox(height: 14),

              // ==================================================
              // PHONE
              // ==================================================
              detailRow(
                icon: Icons.phone_outlined,
                text: booking.mobileNumber.isEmpty
                    ? tr("Mobile not provided", "मोबाइल नंबर उपलब्ध नहीं")
                    : booking.mobileNumber,
              ),

              const SizedBox(height: 11),

              // ==================================================
              // DATE
              // ==================================================
              detailRow(
                icon: Icons.calendar_month_outlined,
                iconColor: darkPink,
                text: booking.eventDate.isEmpty
                    ? tr("Date not selected", "तारीख नहीं चुनी गई")
                    : booking.eventDate,
              ),

              const SizedBox(height: 11),

              // ==================================================
              // ADDRESS
              // ==================================================
              detailRow(
                icon: Icons.location_on_outlined,
                text: booking.address.isEmpty
                    ? tr("Address not provided", "पता उपलब्ध नहीं")
                    : booking.address,
              ),

              const SizedBox(height: 18),

              // ==================================================
              // PAYMENT BOX
              // ==================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: cream,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: lightPink.withValues(alpha: 0.30)),
                ),
                child: Column(
                  children: [
                    paymentRow(
                      tr("Total Amount", "कुल राशि"),
                      formatAmount(booking.totalAmount),
                    ),

                    const SizedBox(height: 9),

                    paymentRow(
                      tr("Advance Paid", "एडवांस भुगतान"),
                      formatAmount(booking.advanceAmount),
                      color: const Color(0xff4F8A63),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Divider(
                        height: 1,
                        color: lightPink.withValues(alpha: 0.22),
                      ),
                    ),

                    paymentRow(
                      tr("Balance", "बाकी राशि"),
                      formatAmount(booking.balanceAmount),
                      color: booking.balanceAmount > 0
                          ? const Color(0xffB84D4D)
                          : const Color(0xff4F8A63),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 13),

              // ==================================================
              // VIEW DETAILS
              // ==================================================
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr("Tap to view details", "विवरण देखने के लिए टैप करें"),
                      style: const TextStyle(
                        color: darkPink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: darkPink,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // DETAIL ROW
  // ==========================================================

  Widget detailRow({
    required IconData icon,
    required String text,
    Color iconColor = greyText,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: palePink,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              text,
              softWrap: true,
              style: const TextStyle(color: darkText, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // PAYMENT ROW
  // ==========================================================

  Widget paymentRow(String title, String value, {Color? color}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: greyText,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: color ?? darkText,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final visibleBookings = filteredBookings;

    return ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.notifier,
      builder: (context, locale, child) {
        return Scaffold(
          backgroundColor: pageBackground,

          // ==================================================
          // APP BAR
          // ==================================================
          appBar: AppBar(
            backgroundColor: cream,
            foregroundColor: darkText,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
            titleSpacing: 18,
            title: Text(
              tr("Bookings", "बुकिंग"),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: darkText,
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: softPink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: isLoading ? null : loadBookings,
                  icon: const Icon(Icons.refresh_rounded, color: darkPink),
                  tooltip: tr("Refresh", "रिफ्रेश"),
                ),
              ),
            ],
          ),

          // ==================================================
          // BODY
          // ==================================================
          body: isLoading
              ? const Center(child: CircularProgressIndicator(color: darkPink))
              : RefreshIndicator(
                  color: darkPink,
                  backgroundColor: Colors.white,
                  onRefresh: loadBookings,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      // ==================================================
                      // PAGE HEADER
                      // ==================================================
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Colors.white, palePink],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: lightPink.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: softPink,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.event_note_rounded,
                                color: darkPink,
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr("Booking Management", "बुकिंग प्रबंधन"),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: darkText,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    tr(
                                      "View and manage all bookings",
                                      "सभी बुकिंग देखें और प्रबंधित करें",
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: greyText,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 15),

                      // ==================================================
                      // SEARCH
                      // ==================================================
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: darkPink.withValues(alpha: 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: searchController,
                          onChanged: (value) {
                            setState(() {
                              searchText = value;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: tr(
                              "Search customer, mobile, receipt, event...",
                              "ग्राहक, मोबाइल, रसीद, इवेंट खोजें...",
                            ),
                            hintStyle: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: darkPink,
                            ),
                            suffixIcon: searchText.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      searchController.clear();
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
                              horizontal: 16,
                              vertical: 15,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(
                                color: lightPink.withValues(alpha: 0.20),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(
                                color: lightPink.withValues(alpha: 0.20),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(
                                color: darkPink,
                                width: 1.3,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 13),

                      // ==================================================
                      // FILTERS
                      // ==================================================
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: filters.map((filter) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: filterChip(filter),
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 13),

                      // ==================================================
                      // SORT
                      // ==================================================
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr(
                                "${visibleBookings.length} ${visibleBookings.length == 1 ? "booking" : "bookings"}",
                                "${visibleBookings.length} बुकिंग",
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: darkText,
                                fontSize: 14,
                              ),
                            ),
                          ),

                          PopupMenuButton<String>(
                            tooltip: tr(
                              "Sort bookings",
                              "बुकिंग क्रमबद्ध करें",
                            ),
                            color: Colors.white,
                            onSelected: (value) {
                              setState(() {
                                selectedSort = value;
                              });
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: "Event Date",
                                child: Text(
                                  tr(
                                    "Sort by Event Date",
                                    "इवेंट की तारीख के अनुसार",
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: "Customer Name",
                                child: Text(
                                  tr(
                                    "Sort by Customer Name",
                                    "ग्राहक के नाम के अनुसार",
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: "Balance Due",
                                child: Text(
                                  tr(
                                    "Highest Balance Due",
                                    "सबसे अधिक बाकी राशि",
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: "Total Amount",
                                child: Text(
                                  tr(
                                    "Highest Total Amount",
                                    "सबसे अधिक कुल राशि",
                                  ),
                                ),
                              ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: lightPink.withValues(alpha: 0.40),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sort_rounded,
                                    size: 18,
                                    color: darkPink,
                                  ),
                                  const SizedBox(width: 6),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 125,
                                    ),
                                    child: Text(
                                      sortLabel(selectedSort),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: darkText,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // ==================================================
                      // CLEAR FILTERS
                      // ==================================================
                      if (selectedFilter != "All" || searchText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              searchController.clear();

                              setState(() {
                                searchText = '';
                                selectedFilter = "All";
                              });
                            },
                            icon: const Icon(
                              Icons.filter_alt_off_outlined,
                              size: 17,
                              color: darkPink,
                            ),
                            label: Text(
                              tr("Clear Filters", "फ़िल्टर हटाएँ"),
                              style: const TextStyle(
                                color: darkPink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 5),

                      // ==================================================
                      // EMPTY STATE
                      // ==================================================
                      if (visibleBookings.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 25,
                            vertical: 36,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: lightPink.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  color: softPink,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.event_busy_rounded,
                                  size: 38,
                                  color: darkPink,
                                ),
                              ),

                              const SizedBox(height: 17),

                              Text(
                                tr("No bookings found", "कोई बुकिंग नहीं मिली"),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: darkText,
                                ),
                              ),

                              const SizedBox(height: 7),

                              Text(
                                tr(
                                  "Try another search or filter.",
                                  "कोई दूसरा खोज शब्द या फ़िल्टर आज़माएँ।",
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: greyText,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // ==================================================
                      // BOOKING LIST
                      // ==================================================
                      ...visibleBookings.map(bookingCard),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
