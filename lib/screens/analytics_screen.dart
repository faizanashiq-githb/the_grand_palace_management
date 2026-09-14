import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<Booking> bookings = [];

  bool isLoading = true;

  double totalValue = 0;

  double totalAdvance = 0;

  double totalBalance = 0;

  Map<String, int> eventCounts = {};

  @override
  void initState() {
    super.initState();
    loadAnalytics();
  }

  // ==========================================================
  // LOAD
  // ==========================================================

  Future<void> loadAnalytics() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final loadedBookings = await BookingService.loadBookings();

      double value = 0;
      double advance = 0;
      double balance = 0;

      final Map<String, int> counts = {};

      for (final booking in loadedBookings) {
        value += booking.totalAmount;
        advance += booking.advanceAmount;
        balance += booking.balanceAmount;

        final event = booking.eventType.trim().isEmpty
            ? "Other"
            : booking.eventType.trim();

        counts[event] = (counts[event] ?? 0) + 1;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        bookings = loadedBookings;
        totalValue = value;
        totalAdvance = advance;
        totalBalance = balance;
        eventCounts = counts;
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
        SnackBar(content: Text("Could not load analytics: $error")),
      );
    }
  }

  // ==========================================================
  // MONEY
  // ==========================================================

  String money(double amount) {
    return "₹${amount.toStringAsFixed(0)}";
  }

  // ==========================================================
  // STAT CARD
  // ==========================================================

  Widget statCard(IconData icon, String title, String value, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 3,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 3,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PAYMENT
  // ==========================================================

  Widget paymentBar() {
    double paidPercent = 0;

    if (totalValue > 0) {
      paidPercent = totalAdvance / totalValue;
    }

    paidPercent = paidPercent.clamp(0.0, 1.0);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Payment Overview",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 18),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Text("Advance Collected", softWrap: true),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    money(totalAdvance),
                    textAlign: TextAlign.end,
                    softWrap: true,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(value: paidPercent, minHeight: 12),
            ),

            const SizedBox(height: 10),

            LayoutBuilder(
              builder: (context, constraints) {
                final largeText =
                    MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

                if (constraints.maxWidth < 400 || largeText) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${(paidPercent * 100).toStringAsFixed(0)}% collected",
                        softWrap: true,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Balance: ${money(totalBalance)}",
                        softWrap: true,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        "${(paidPercent * 100).toStringAsFixed(0)}% collected",
                        softWrap: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        "Balance: ${money(totalBalance)}",
                        textAlign: TextAlign.end,
                        softWrap: true,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // EVENT TYPES
  // ==========================================================

  Widget eventTypeCard() {
    final entries = eventCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Events by Type",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            if (entries.isEmpty)
              const Text(
                "No event data available.",
                softWrap: true,
                style: TextStyle(color: Colors.grey),
              ),

            ...entries.map((entry) {
              final percentage = bookings.isEmpty
                  ? 0.0
                  : entry.value / bookings.length;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final largeText =
                            MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

                        if (constraints.maxWidth < 360 || largeText) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                maxLines: 3,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                "${entry.value} booking"
                                "${entry.value == 1 ? '' : 's'}",
                                softWrap: true,
                              ),
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                maxLines: 3,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                "${entry.value} booking"
                                "${entry.value == 1 ? '' : 's'}",
                                textAlign: TextAlign.end,
                                softWrap: true,
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 6),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: percentage,
                        minHeight: 9,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // UPCOMING BOOKINGS
  // ==========================================================

  Widget upcomingBookings() {
    final upcoming = List<Booking>.from(bookings);

    upcoming.sort((a, b) => a.eventDate.compareTo(b.eventDate));

    final list = upcoming.take(5).toList();

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Upcoming Bookings",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            if (list.isEmpty)
              const Text(
                "No bookings available.",
                softWrap: true,
                style: TextStyle(color: Colors.grey),
              ),
            ...list.map((booking) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.indigo,
                      child: Icon(Icons.event, color: Colors.white),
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
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            "${booking.eventType} • "
                            "${booking.eventDate}",
                            maxLines: 3,
                            softWrap: true,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        money(booking.totalAmount),
                        maxLines: 3,
                        softWrap: true,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),

      appBar: AppBar(
        backgroundColor: const Color(0xffF9F7FF),
        foregroundColor: Colors.black87,
        elevation: 0,
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text("Analytics")),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: isLoading ? null : loadAnalytics,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadAnalytics,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Business Analytics",
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              const Text(
                "Live analysis of your booking data",
                softWrap: true,
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),

              const SizedBox(height: 20),

              if (isLoading) const LinearProgressIndicator(),

              const SizedBox(height: 20),

              LayoutBuilder(
                builder: (context, constraints) {
                  final largeText =
                      MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

                  final columns = constraints.maxWidth >= 700 && !largeText
                      ? 2
                      : 1;

                  final gap = 15.0;

                  final width = columns == 1
                      ? constraints.maxWidth
                      : (constraints.maxWidth - gap) / 2;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: width,
                        child: statCard(
                          Icons.event,
                          "Bookings",
                          bookings.length.toString(),
                          Colors.blue,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: statCard(
                          Icons.currency_rupee,
                          "Booking Value",
                          money(totalValue),
                          Colors.green,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: statCard(
                          Icons.payments,
                          "Advance",
                          money(totalAdvance),
                          Colors.orange,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: statCard(
                          Icons.account_balance_wallet,
                          "Balance",
                          money(totalBalance),
                          Colors.red,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 25),

              paymentBar(),

              const SizedBox(height: 20),

              eventTypeCard(),

              const SizedBox(height: 20),

              upcomingBookings(),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
