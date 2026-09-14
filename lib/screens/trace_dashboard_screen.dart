import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';

import 'booking_list_screen.dart';
import 'booking_details_screen.dart';
import 'calendar_screen.dart';
import 'reports_screen.dart';
import 'analytics_screen.dart';
import 'customers_screen.dart';
import 'vendors_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';

class TraceDashboardScreen extends StatefulWidget {
  const TraceDashboardScreen({super.key});

  @override
  State<TraceDashboardScreen> createState() => _TraceDashboardScreenState();
}

class _TraceDashboardScreenState extends State<TraceDashboardScreen> {
  List<Booking> bookings = [];

  bool isLoading = true;

  double revenue = 0;
  double advance = 0;
  double balance = 0;
  double security = 0;
  double damage = 0;

  int upcoming = 0;
  int paid = 0;
  int due = 0;
  int customers = 0;

  // ==========================================================
  // COLORS
  // ==========================================================

  static const Color blue = Color(0xff1A73E8);

  static const Color background = Color(0xffF8F9FA);
  static const Color card = Colors.white;

  static const Color textDark = Color(0xff202124);
  static const Color textGrey = Color(0xff5F6368);

  static const Color green = Color(0xff188038);
  static const Color red = Color(0xffD93025);
  static const Color orange = Color(0xffE37400);

  // ==========================================================
  // LOAD TRACE DATA
  // ==========================================================

  Future<void> loadData() async {
    if (!mounted) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      final userId = prefs.getString('logged_in_user_id') ?? '';

      // ======================================================
      // TRACE ONLY
      // ======================================================

      if (userId != 'GrandPalace_Trace') {
        if (!mounted) {
          return;
        }

        Navigator.pop(context);
        return;
      }

      final data = await BookingService.loadBookings();

      final today = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );

      final customerSet = <String>{};

      double r = 0;
      double a = 0;
      double b = 0;
      double s = 0;
      double d = 0;

      int u = 0;
      int p = 0;
      int dueCount = 0;

      for (final booking in data) {
        r += booking.totalAmount;
        a += booking.advanceAmount;
        b += booking.balanceAmount;
        s += booking.securityAmount;
        d += booking.damageAmount;

        if (booking.mobileNumber.trim().isNotEmpty) {
          customerSet.add(booking.mobileNumber.trim());
        } else if (booking.customerName.trim().isNotEmpty) {
          customerSet.add(booking.customerName.trim());
        }

        if (booking.balanceAmount <= 0) {
          p++;
        } else {
          dueCount++;
        }

        final eventDate = _parseDate(booking.eventDate);

        if (eventDate != null && !eventDate.isBefore(today)) {
          u++;
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        bookings = data;

        revenue = r;
        advance = a;
        balance = b;
        security = s;
        damage = d;

        upcoming = u;
        paid = p;
        due = dueCount;
        customers = customerSet.length;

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
        SnackBar(content: Text('Trace data could not be loaded: $error')),
      );
    }
  }

  // ==========================================================
  // DATE PARSER
  // ==========================================================

  DateTime? _parseDate(String value) {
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
        return DateTime(year, month, day);
      }
    }

    return DateTime.tryParse(text);
  }

  // ==========================================================
  // MONEY
  // ==========================================================

  String money(double value) {
    return '₹${value.toStringAsFixed(0)}';
  }

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadData();
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  Future<void> logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout from Trace ID?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('LOGOUT'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('logged_in_user_id');
    await prefs.remove('logged_in_user_name');
    await prefs.remove('session_token');

    await prefs.remove('remembered_user_id');

    await prefs.setBool('remember_me', false);

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ==========================================================
  // PAGE SECTION TITLE
  // ==========================================================

  Widget sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: textDark,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: textGrey, fontSize: 13)),
        ],
      ],
    );
  }

  // ==========================================================
  // SIMPLE METRIC CARD
  // ==========================================================

  Widget metricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffDADCE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: textDark,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: textGrey,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ANALYTICS SUMMARY CARD
  // ==========================================================

  Widget analyticsCard({
    required String title,
    required String value,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffDADCE0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: textGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: textGrey,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // MODULE TILE
  // ==========================================================

  Widget moduleTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xffDADCE0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: blue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: blue, size: 21),
        ),
        title: Text(
          title,
          style: const TextStyle(color: textDark, fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            subtitle,
            style: const TextStyle(color: textGrey, fontSize: 12),
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: textGrey),
        onTap: onTap,
      ),
    );
  }

  // ==========================================================
  // RECENT BOOKING
  // ==========================================================

  Widget recentBookingCard(Booking booking) {
    final isPaid = booking.balanceAmount <= 0;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingDetailsScreen(booking: booking),
          ),
        );

        await loadData();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xffE1E3E6)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: blue.withValues(alpha: 0.10),
              child: const Icon(Icons.event, color: blue, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.customerName.trim().isEmpty
                        ? 'Unknown Customer'
                        : booking.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${booking.eventDate} • ${booking.eventType}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: textGrey, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  booking.receiptNo.isEmpty ? '—' : booking.receiptNo,
                  style: const TextStyle(
                    color: blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isPaid ? 'PAID' : money(booking.balanceAmount),
                  style: TextStyle(
                    color: isPaid ? green : red,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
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
    final width = MediaQuery.sizeOf(context).width;

    final metricColumns = width >= 1000
        ? 4
        : width >= 650
        ? 3
        : 2;

    final analyticsColumns = width >= 850 ? 2 : 1;

    return Scaffold(
      backgroundColor: background,

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        elevation: 0,
        scrolledUnderElevation: 0,

        titleSpacing: 18,

        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: blue.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.analytics_outlined,
                color: blue,
                size: 22,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The Grand Palace',
                  style: TextStyle(
                    color: textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Trace Analytics',
                  style: TextStyle(
                    color: textGrey,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: isLoading ? null : loadData,
            icon: const Icon(Icons.refresh, color: textGrey),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: isLoading ? null : logout,
            icon: const Icon(Icons.logout, color: textGrey),
          ),
          const SizedBox(width: 6),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: blue))
          : RefreshIndicator(
              color: blue,
              backgroundColor: Colors.white,
              onRefresh: loadData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 35),
                children: [
                  // =================================================
                  // PAGE HEADER
                  // =================================================
                  const Text(
                    'Analytics overview',
                    style: TextStyle(
                      color: textDark,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Read-only overview of The Grand Palace management data.',
                    style: TextStyle(color: textGrey, fontSize: 13),
                  ),

                  const SizedBox(height: 18),

                  // =================================================
                  // TRACE NOTICE
                  // =================================================
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: blue.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: blue.withValues(alpha: 0.16)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.visibility_outlined, color: blue, size: 19),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Trace ID has read-only access to management data.',
                            style: TextStyle(
                              color: textDark,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // =================================================
                  // KEY METRICS
                  // =================================================
                  sectionTitle(
                    'Key metrics',
                    subtitle: 'Current booking and financial totals',
                  ),

                  const SizedBox(height: 12),

                  GridView.count(
                    crossAxisCount: metricColumns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: width >= 650 ? 1.45 : 1.15,
                    children: [
                      metricCard(
                        title: 'Total bookings',
                        value: '${bookings.length}',
                        icon: Icons.receipt_long_outlined,
                        iconColor: blue,
                      ),
                      metricCard(
                        title: 'Upcoming events',
                        value: '$upcoming',
                        icon: Icons.event_available_outlined,
                        iconColor: blue,
                      ),
                      metricCard(
                        title: 'Total revenue',
                        value: money(revenue),
                        icon: Icons.account_balance_outlined,
                        iconColor: green,
                      ),
                      metricCard(
                        title: 'Advance collected',
                        value: money(advance),
                        icon: Icons.payments_outlined,
                        iconColor: green,
                      ),
                      metricCard(
                        title: 'Balance outstanding',
                        value: money(balance),
                        icon: Icons.account_balance_wallet_outlined,
                        iconColor: red,
                      ),
                      metricCard(
                        title: 'Customers',
                        value: '$customers',
                        icon: Icons.people_outline,
                        iconColor: blue,
                      ),
                      metricCard(
                        title: 'Paid bookings',
                        value: '$paid',
                        icon: Icons.check_circle_outline,
                        iconColor: green,
                      ),
                      metricCard(
                        title: 'Balance bookings',
                        value: '$due',
                        icon: Icons.pending_actions_outlined,
                        iconColor: orange,
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // =================================================
                  // FINANCIAL OVERVIEW
                  // =================================================
                  sectionTitle(
                    'Financial overview',
                    subtitle: 'Simple view of the main financial figures',
                  ),

                  const SizedBox(height: 12),

                  GridView.count(
                    crossAxisCount: analyticsColumns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: width >= 850 ? 2.7 : 2.2,
                    children: [
                      analyticsCard(
                        title: 'Advance / revenue',
                        value: revenue <= 0
                            ? '0%'
                            : '${((advance / revenue) * 100).toStringAsFixed(1)}%',
                        description:
                            '${money(advance)} collected against ${money(revenue)} total revenue',
                        icon: Icons.trending_up,
                        color: green,
                      ),
                      analyticsCard(
                        title: 'Balance outstanding',
                        value: money(balance),
                        description: 'Amount still outstanding across bookings',
                        icon: Icons.account_balance_wallet_outlined,
                        color: red,
                      ),
                      analyticsCard(
                        title: 'Security amount',
                        value: money(security),
                        description: 'Security amount recorded across bookings',
                        icon: Icons.shield_outlined,
                        color: blue,
                      ),
                      analyticsCard(
                        title: 'Damage amount',
                        value: money(damage),
                        description: 'Recorded damage amount across bookings',
                        icon: Icons.warning_amber_outlined,
                        color: orange,
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // =================================================
                  // RECENT BOOKINGS
                  // =================================================
                  sectionTitle(
                    'Recent bookings',
                    subtitle: 'Latest booking activity',
                  ),

                  const SizedBox(height: 12),

                  if (bookings.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xffDADCE0)),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.event_busy_outlined,
                            color: textGrey,
                            size: 40,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No booking data',
                            style: TextStyle(
                              color: textDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...bookings.reversed
                        .take(5)
                        .map(
                          (booking) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: recentBookingCard(booking),
                          ),
                        ),

                  const SizedBox(height: 28),

                  // =================================================
                  // VIEW-ONLY MODULES
                  // =================================================
                  sectionTitle(
                    'Management sections',
                    subtitle: 'Open sections in read-only mode',
                  ),

                  const SizedBox(height: 12),

                  moduleTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Booking Registry',
                    subtitle: 'View every booking',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BookingListScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  moduleTile(
                    icon: Icons.calendar_month_outlined,
                    title: 'Event Calendar',
                    subtitle: 'Inspect scheduled events',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CalendarScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  moduleTile(
                    icon: Icons.analytics_outlined,
                    title: 'Analytics',
                    subtitle: 'Open analytical reports',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AnalyticsScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  moduleTile(
                    icon: Icons.bar_chart_outlined,
                    title: 'Reports',
                    subtitle: 'View management reports',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReportsScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  moduleTile(
                    icon: Icons.people_outline,
                    title: 'Customers',
                    subtitle: 'View customer information',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CustomersScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  moduleTile(
                    icon: Icons.storefront_outlined,
                    title: 'Vendors',
                    subtitle: 'View vendor information',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const VendorsScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  moduleTile(
                    icon: Icons.settings_outlined,
                    title: 'Trace Settings',
                    subtitle: 'Trace account and password',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );

                      await loadData();
                    },
                  ),

                  const SizedBox(height: 22),

                  // =================================================
                  // ACCESS INFORMATION
                  // =================================================
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xffDADCE0)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lock_outline, color: textGrey, size: 19),
                        SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'TRACE ACCESS\n'
                            'This account is intended for monitoring and analysis. '
                            'Booking data shown here is read-only.',
                            style: TextStyle(
                              color: textGrey,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Center(
                    child: Text(
                      'The Grand Palace • Trace Analytics',
                      style: TextStyle(color: Color(0xff9AA0A6), fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
