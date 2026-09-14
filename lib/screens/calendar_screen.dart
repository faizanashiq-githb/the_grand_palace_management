import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../services/booking_service.dart' as booking_service;
import 'booking_details_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  // ==========================================================
  // GRAND PALACE THEME COLORS
  // ==========================================================

  static const Color darkPink = Color(0xffB83B72);
  static const Color mainPink = Color(0xffD96A98);
  static const Color lightPink = Color(0xffF8DCE8);
  static const Color veryLightPink = Color(0xffFDF1F6);

  static const Color cream = Color(0xffFFF9F2);
  static const Color pageBackground = Color(0xffFCF8F5);

  static const Color darkText = Color(0xff2D2528);
  static const Color greyText = Color(0xff81777B);

  // ==========================================================
  // DATA
  // ==========================================================

  List<Booking> bookings = [];

  DateTime selectedDate = DateTime.now();

  DateTime displayedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );

  bool isLoading = true;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadBookings();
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
      final loadedBookings =
          await booking_service.BookingService.loadBookings();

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
          content: Text("Could not load bookings: $error"),
          backgroundColor: darkPink,
        ),
      );
    }
  }

  // ==========================================================
  // PARSE DATE
  // ==========================================================

  DateTime? parseBookingDate(String value) {
    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    try {
      final parts = text.split('/');

      if (parts.length == 3) {
        final day = int.tryParse(parts[0].trim());
        final month = int.tryParse(parts[1].trim());
        final year = int.tryParse(parts[2].trim());

        if (day != null && month != null && year != null) {
          return DateTime(year, month, day);
        }
      }

      return DateTime.tryParse(text);
    } catch (_) {
      return null;
    }
  }

  // ==========================================================
  // SAME DATE
  // ==========================================================

  bool isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  // ==========================================================
  // SELECTED DATE BOOKINGS
  // ==========================================================

  List<Booking> get selectedDateBookings {
    return bookings.where((booking) {
      final date = parseBookingDate(booking.eventDate);

      if (date == null) {
        return false;
      }

      return isSameDate(date, selectedDate);
    }).toList();
  }

  // ==========================================================
  // BOOKING EXISTS ON DATE
  // ==========================================================

  bool hasBookingOnDate(DateTime date) {
    return bookings.any((booking) {
      final bookingDate = parseBookingDate(booking.eventDate);

      if (bookingDate == null) {
        return false;
      }

      return isSameDate(bookingDate, date);
    });
  }

  // ==========================================================
  // FORMAT MONEY
  // ==========================================================

  String formatAmount(double amount) {
    return "₹${amount.toStringAsFixed(0)}";
  }

  // ==========================================================
  // MONTH NAME
  // ==========================================================

  String monthName(int month) {
    const months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December",
    ];

    return months[month - 1];
  }

  // ==========================================================
  // MONTH NAVIGATION
  // ==========================================================

  void previousMonth() {
    setState(() {
      displayedMonth = DateTime(
        displayedMonth.year,
        displayedMonth.month - 1,
        1,
      );
    });
  }

  void nextMonth() {
    setState(() {
      displayedMonth = DateTime(
        displayedMonth.year,
        displayedMonth.month + 1,
        1,
      );
    });
  }

  void goToToday() {
    final today = DateTime.now();

    setState(() {
      selectedDate = today;
      displayedMonth = DateTime(today.year, today.month, 1);
    });
  }

  // ==========================================================
  // CALENDAR DAY
  // ==========================================================

  Widget calendarDay({
    required DateTime date,
    required bool selected,
    required bool today,
    required bool hasBooking,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedDate = date;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        decoration: BoxDecoration(
          color: selected
              ? darkPink
              : today
              ? lightPink
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: today && !selected
              ? Border.all(color: mainPink, width: 1.2)
              : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: darkPink.withValues(alpha: 0.20),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                date.day.toString(),
                style: TextStyle(
                  fontWeight: selected || today
                      ? FontWeight.bold
                      : FontWeight.w600,
                  color: selected ? Colors.white : darkText,
                ),
              ),
            ),
            const SizedBox(height: 3),
            if (hasBooking)
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : darkPink,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(height: 7),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // CALENDAR
  // ==========================================================

  Widget buildCalendar() {
    final firstDay = DateTime(displayedMonth.year, displayedMonth.month, 1);

    final daysInMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month + 1,
      0,
    ).day;

    final startingWeekday = firstDay.weekday;

    final cells = <Widget>[];

    for (int i = 1; i < startingWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(displayedMonth.year, displayedMonth.month, day);

      cells.add(
        calendarDay(
          date: date,
          selected: isSameDate(date, selectedDate),
          today: isSameDate(date, DateTime.now()),
          hasBooking: hasBookingOnDate(date),
        ),
      );
    }

    return Column(
      children: [
        // ======================================================
        // MONTH NAVIGATION
        // ======================================================
        Row(
          children: [
            Material(
              color: veryLightPink,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: previousMonth,
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.chevron_left, color: darkPink),
                ),
              ),
            ),

            Expanded(
              child: Column(
                children: [
                  Text(
                    monthName(displayedMonth.month),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    displayedMonth.year.toString(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: greyText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            Material(
              color: veryLightPink,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: nextMonth,
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.chevron_right, color: darkPink),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // ======================================================
        // WEEK DAYS
        // ======================================================
        Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
          decoration: BoxDecoration(
            color: veryLightPink,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: const ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                .map((day) {
                  return Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          day,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: darkPink,
                          ),
                        ),
                      ),
                    ),
                  );
                })
                .toList(),
          ),
        ),

        const SizedBox(height: 9),

        // ======================================================
        // DAYS GRID
        // ======================================================
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);

            final cellHeight = textScale > 1.20 ? 56.0 : 48.0;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 1,
                mainAxisSpacing: 1,
                mainAxisExtent: cellHeight,
              ),
              itemCount: cells.length,
              itemBuilder: (context, index) {
                return cells[index];
              },
            );
          },
        ),

        const SizedBox(height: 10),

        // ======================================================
        // CALENDAR LEGEND
        // ======================================================
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: darkPink,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              "Booking",
              style: TextStyle(color: greyText, fontSize: 12),
            ),
            const SizedBox(width: 18),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: lightPink,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: mainPink),
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              "Today",
              style: TextStyle(color: greyText, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================================
  // BOOKING CARD
  // ==========================================================

  Widget bookingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: darkPink.withValues(alpha: 0.10),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: lightPink.withValues(alpha: 0.75)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookingDetailsScreen(booking: booking),
            ),
          );

          if (!mounted) {
            return;
          }

          await loadBookings();
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final largeText =
                  MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

              final compact = constraints.maxWidth < 400 || largeText;

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: lightPink,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.event, color: darkPink),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            booking.customerName.trim().isEmpty
                                ? "Unknown Customer"
                                : booking.customerName,
                            maxLines: 3,
                            softWrap: true,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: darkText,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        "${booking.eventType} • ${booking.eventDate}",
                        maxLines: 3,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: darkText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      booking.receiptNo.isEmpty
                          ? "Receipt: —"
                          : "Receipt: ${booking.receiptNo}",
                      maxLines: 2,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: darkPink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      formatAmount(booking.totalAmount),
                      maxLines: 2,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: darkText,
                      ),
                    ),

                    const Align(
                      alignment: Alignment.centerRight,
                      child: Icon(Icons.chevron_right, color: mainPink),
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: lightPink,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.event, color: darkPink),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.customerName.trim().isEmpty
                              ? "Unknown Customer"
                              : booking.customerName,
                          maxLines: 3,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: darkText,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          "${booking.eventType} • ${booking.eventDate}",
                          maxLines: 3,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: greyText),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          booking.receiptNo.isEmpty
                              ? "Receipt: —"
                              : "Receipt: ${booking.receiptNo}",
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: darkPink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatAmount(booking.totalAmount),
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: darkText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Icon(Icons.chevron_right, color: mainPink),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final selectedBookings = selectedDateBookings;

    return Scaffold(
      backgroundColor: pageBackground,

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: cream,
        foregroundColor: darkText,
        elevation: 0,
        surfaceTintColor: Colors.transparent,

        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            "Calendar",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),

        actions: [
          IconButton(
            onPressed: isLoading ? null : loadBookings,
            icon: const Icon(Icons.refresh, color: darkPink),
            tooltip: "Refresh",
          ),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: RefreshIndicator(
        color: darkPink,
        backgroundColor: Colors.white,
        onRefresh: loadBookings,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // ==================================================
              // HEADER
              // ==================================================
              LayoutBuilder(
                builder: (context, constraints) {
                  final largeText =
                      MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

                  if (constraints.maxWidth < 390 || largeText) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Booking Calendar",
                          maxLines: 3,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: darkText,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          "View your bookings by date",
                          style: TextStyle(color: greyText, fontSize: 14),
                        ),

                        const SizedBox(height: 12),

                        todayButton(),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Booking Calendar",
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: darkText,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              "View your bookings by date",
                              style: TextStyle(color: greyText, fontSize: 14),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 12),

                      todayButton(),
                    ],
                  );
                },
              ),

              const SizedBox(height: 18),

              // ==================================================
              // CALENDAR CARD
              // ==================================================
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: lightPink.withValues(alpha: 0.8)),
                  boxShadow: [
                    BoxShadow(
                      color: darkPink.withValues(alpha: 0.07),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: buildCalendar(),
                ),
              ),

              const SizedBox(height: 25),

              // ==================================================
              // SELECTED DATE TITLE
              // ==================================================
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: lightPink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.event_note, color: darkPink),
                  ),

                  const SizedBox(width: 11),

                  Expanded(
                    child: Text(
                      "Bookings on "
                      "${selectedDate.day.toString().padLeft(2, '0')}/"
                      "${selectedDate.month.toString().padLeft(2, '0')}/"
                      "${selectedDate.year}",
                      maxLines: 3,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ==================================================
              // LOADING
              // ==================================================
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(color: darkPink),
                  ),
                ),

              // ==================================================
              // NO BOOKINGS
              // ==================================================
              if (!isLoading && selectedBookings.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: lightPink.withValues(alpha: 0.8)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.event_busy, color: greyText),
                      ),

                      const SizedBox(width: 12),

                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "No bookings on this date",
                              softWrap: true,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: darkText,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Select another date to view its bookings.",
                              softWrap: true,
                              style: TextStyle(color: greyText),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              // ==================================================
              // SELECTED BOOKINGS
              // ==================================================
              if (selectedBookings.isNotEmpty)
                ...selectedBookings.map(bookingCard),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // TODAY BUTTON
  // ==========================================================

  Widget todayButton() {
    return ElevatedButton.icon(
      onPressed: goToToday,
      icon: const Icon(Icons.today, size: 18),
      label: const Text("Today", style: TextStyle(fontWeight: FontWeight.w600)),
      style: ElevatedButton.styleFrom(
        backgroundColor: darkPink,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
