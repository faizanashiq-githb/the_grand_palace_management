import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  // ==========================================================
  // DATA
  // ==========================================================

  List<Booking> bookings = [];

  bool isLoading = true;

  bool isSharingReport = false;

  double totalValue = 0;

  double totalAdvance = 0;

  double totalBalance = 0;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadReport();
  }

  // ==========================================================
  // LOAD
  // ==========================================================

  Future<void> loadReport() async {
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

      for (final booking in loadedBookings) {
        value += booking.totalAmount;
        advance += booking.advanceAmount;
        balance += booking.balanceAmount;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        bookings = loadedBookings;
        totalValue = value;
        totalAdvance = advance;
        totalBalance = balance;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Could not load report: $error")));
    }
  }

  // ==========================================================
  // MONEY
  // ==========================================================

  String money(double amount) {
    return "₹${amount.toStringAsFixed(0)}";
  }

  // ==========================================================
  // PAYMENT COUNTS
  // ==========================================================

  int get paidBookings {
    return bookings.where((booking) => booking.balanceAmount <= 0).length;
  }

  int get partialBookings {
    return bookings
        .where(
          (booking) => booking.advanceAmount > 0 && booking.balanceAmount > 0,
        )
        .length;
  }

  int get pendingBookings {
    return bookings
        .where(
          (booking) => booking.advanceAmount <= 0 && booking.balanceAmount > 0,
        )
        .length;
  }

  double get collectionPercentage {
    if (totalValue <= 0) {
      return 0;
    }

    return totalAdvance / totalValue * 100;
  }

  // ==========================================================
  // OUTSTANDING BOOKINGS
  // ==========================================================

  List<Booking> get outstandingBookings {
    final result = bookings
        .where((booking) => booking.balanceAmount > 0)
        .toList();

    result.sort((a, b) => b.balanceAmount.compareTo(a.balanceAmount));

    return result.take(5).toList();
  }

  // ==========================================================
  // SUMMARY CARD
  // ==========================================================

  Widget summaryCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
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
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 3,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 4),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PAYMENT SUMMARY
  // ==========================================================

  Widget paymentSummary() {
    final percentage = (collectionPercentage / 100).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Payment Summary",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 18),

          LayoutBuilder(
            builder: (context, constraints) {
              final largeText =
                  MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

              final compact = constraints.maxWidth < 450 || largeText;

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    statusItem(
                      "Collection",
                      "${collectionPercentage.toStringAsFixed(0)}%",
                      Colors.indigo,
                    ),
                    const SizedBox(height: 10),
                    statusItem("Paid", paidBookings.toString(), Colors.green),
                    const SizedBox(height: 10),
                    statusItem(
                      "Partial",
                      partialBookings.toString(),
                      Colors.orange,
                    ),
                    const SizedBox(height: 10),
                    statusItem(
                      "Pending",
                      pendingBookings.toString(),
                      Colors.red,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: statusItem(
                      "Collection",
                      "${collectionPercentage.toStringAsFixed(0)}%",
                      Colors.indigo,
                    ),
                  ),
                  Expanded(
                    child: statusItem(
                      "Paid",
                      paidBookings.toString(),
                      Colors.green,
                    ),
                  ),
                  Expanded(
                    child: statusItem(
                      "Partial",
                      partialBookings.toString(),
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: statusItem(
                      "Pending",
                      pendingBookings.toString(),
                      Colors.red,
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: percentage, minHeight: 11),
          ),

          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  "${money(totalAdvance)} collected",
                  softWrap: true,
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "${money(totalBalance)} remaining",
                  textAlign: TextAlign.end,
                  softWrap: true,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // STATUS ITEM
  // ==========================================================

  Widget statusItem(String title, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // OUTSTANDING CARD
  // ==========================================================

  Widget outstandingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: Colors.red,
              child: Icon(Icons.account_balance_wallet, color: Colors.white),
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
                  const SizedBox(height: 4),
                  Text(
                    "${booking.eventType} • "
                    "${booking.eventDate}",
                    maxLines: 3,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                money(booking.balanceAmount),
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // BOOKING DETAILS CARD
  // ==========================================================

  Widget bookingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: Colors.indigo.withValues(alpha: 0.10),
                  child: const Icon(Icons.person, color: Colors.indigo),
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
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${booking.eventType} • "
                        "${booking.eventDate}",
                        maxLines: 3,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    booking.receiptNo.isEmpty ? "—" : booking.receiptNo,
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.indigo,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            const Divider(),

            const SizedBox(height: 12),

            LayoutBuilder(
              builder: (context, constraints) {
                final largeText =
                    MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

                final compact = constraints.maxWidth < 450 || largeText;

                if (compact) {
                  return Column(
                    children: [
                      amountItem("Total", booking.totalAmount, Colors.black87),
                      const SizedBox(height: 10),
                      amountItem(
                        "Advance",
                        booking.advanceAmount,
                        Colors.green,
                      ),
                      const SizedBox(height: 10),
                      amountItem(
                        "Balance",
                        booking.balanceAmount,
                        booking.balanceAmount > 0 ? Colors.red : Colors.green,
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(
                      child: amountItem(
                        "Total",
                        booking.totalAmount,
                        Colors.black87,
                      ),
                    ),
                    Expanded(
                      child: amountItem(
                        "Advance",
                        booking.advanceAmount,
                        Colors.green,
                      ),
                    ),
                    Expanded(
                      child: amountItem(
                        "Balance",
                        booking.balanceAmount,
                        booking.balanceAmount > 0 ? Colors.red : Colors.green,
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
  // AMOUNT
  // ==========================================================

  Widget amountItem(String title, double amount, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            money(amount),
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PDF
  // ==========================================================

  Future<pw.Document> createPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return [
            pw.Center(
              child: pw.Text(
                "THE GRAND PALACE",
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),

            pw.SizedBox(height: 5),

            pw.Center(
              child: pw.Text(
                "BOOKING REPORT",
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),

            pw.SizedBox(height: 20),

            pw.Row(
              children: [
                pdfSummary("Bookings", bookings.length.toString()),
                pdfSummary("Total", money(totalValue)),
                pdfSummary("Collected", money(totalAdvance)),
                pdfSummary("Balance", money(totalBalance)),
              ],
            ),

            pw.SizedBox(height: 8),

            pw.Row(
              children: [
                pdfSummary("Paid", paidBookings.toString()),
                pdfSummary("Partial", partialBookings.toString()),
                pdfSummary("Pending", pendingBookings.toString()),
                pdfSummary(
                  "Collection",
                  "${collectionPercentage.toStringAsFixed(1)}%",
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            pw.TableHelper.fromTextArray(
              headers: [
                "Receipt",
                "Customer",
                "Event",
                "Date",
                "Total",
                "Advance",
                "Balance",
              ],
              data: bookings.map((booking) {
                return [
                  booking.receiptNo,
                  booking.customerName,
                  booking.eventType,
                  booking.eventDate,
                  money(booking.totalAmount),
                  money(booking.advanceAmount),
                  money(booking.balanceAmount),
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 7),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey300,
              ),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          ];
        },
      ),
    );

    return pdf;
  }

  // ==========================================================
  // PDF SUMMARY
  // ==========================================================

  pw.Widget pdfSummary(String title, String value) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 5),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400),
        ),
        child: pw.Column(
          children: [
            pw.Text(title, style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // PRINT / SHARE REPORT
  // ==========================================================

  Future<void> printReport() async {
    if (bookings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("There are no bookings to print.")),
      );
      return;
    }

    if (isSharingReport) {
      return;
    }

    setState(() {
      isSharingReport = true;
    });

    try {
      // Generate the exact same report PDF.
      final pdf = await createPdf();

      final pdfBytes = await pdf.save();

      final fileName = 'The_Grand_Palace_Booking_Report.pdf';

      final tempDirectory = await getTemporaryDirectory();

      final pdfFile = File(
        '${tempDirectory.path}'
        '${Platform.pathSeparator}'
        '$fileName',
      );

      await pdfFile.writeAsBytes(pdfBytes, flush: true);

      // IMPORTANT:
      //
      // Do not use Printing.layoutPdf().
      //
      // Printing.layoutPdf() directly opens Android's printer
      // service and can show "No printer" on phones without
      // a configured printer.
      //
      // SharePlus opens the normal Android share/save/open sheet.
      // From there the user can:
      // - Save the PDF
      // - Open it in a PDF viewer
      // - Send it through WhatsApp
      // - Select Print if a printer is available
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(pdfFile.path, mimeType: 'application/pdf', name: fileName),
          ],
          fileNameOverrides: [fileName],
          title: 'The Grand Palace Booking Report',
          subject: 'The Grand Palace Booking Report',
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not create report: $error")),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSharingReport = false;
        });
      }
    }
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
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text("Reports")),
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadReport,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadReport,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Booking Reports",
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
                "Complete booking and payment summary",
                softWrap: true,
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),

              const SizedBox(height: 20),

              if (isLoading) const LinearProgressIndicator(),

              const SizedBox(height: 20),

              // ==================================================
              // TOP SUMMARY
              // ==================================================
              LayoutBuilder(
                builder: (context, constraints) {
                  final largeText =
                      MediaQuery.textScalerOf(context).scale(1.0) > 1.20;

                  final columns = constraints.maxWidth >= 700 && !largeText
                      ? 2
                      : 1;

                  final gap = 12.0;

                  final cardWidth = columns == 1
                      ? constraints.maxWidth
                      : (constraints.maxWidth - gap) / 2;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: summaryCard(
                          icon: Icons.event,
                          title: "Total Bookings",
                          value: bookings.length.toString(),
                          color: Colors.blue,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: summaryCard(
                          icon: Icons.currency_rupee,
                          title: "Total Value",
                          value: money(totalValue),
                          color: Colors.green,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: summaryCard(
                          icon: Icons.payments,
                          title: "Advance Collected",
                          value: money(totalAdvance),
                          color: Colors.orange,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: summaryCard(
                          icon: Icons.account_balance_wallet,
                          title: "Balance Due",
                          value: money(totalBalance),
                          color: Colors.red,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),

              paymentSummary(),

              const SizedBox(height: 24),

              Text(
                "Most Outstanding Balances",
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              if (outstandingBookings.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    "No outstanding balances.",
                    softWrap: true,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),

              if (outstandingBookings.isNotEmpty)
                ...outstandingBookings.map(outstandingCard),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isLoading || isSharingReport ? null : printReport,
                  icon: isSharingReport
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.print),
                  label: Text(
                    isSharingReport ? "CREATING REPORT..." : "PRINT REPORT",
                    textAlign: TextAlign.center,
                    softWrap: true,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 26),

              Text(
                "Booking Details",
                maxLines: 3,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              if (!isLoading && bookings.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    "No bookings found.",
                    softWrap: true,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),

              if (bookings.isNotEmpty) ...bookings.reversed.map(bookingCard),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
