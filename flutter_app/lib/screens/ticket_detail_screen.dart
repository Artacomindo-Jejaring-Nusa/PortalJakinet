import '../widgets/portal_panel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/technician_ticket.dart';

class TicketDetailScreen extends StatelessWidget {
  final TechnicianTicket ticket;
  final VoidCallback? onGoToChat, onHome;

  const TicketDetailScreen({
    super.key,
    required this.ticket,
    this.onGoToChat,
    this.onHome,
  });

  bool _isClosed(String status) {
    final s = status.toLowerCase();
    return s.contains('closed') ||
        s.contains('selesai') ||
        s.contains('resolved');
  }

  bool _isInProgress(String status) {
    final s = status.toLowerCase();
    return s.contains('progress') ||
        s.contains('maintenance') ||
        s.contains('proses') ||
        s.contains('teknisi');
  }

  ({String label, Color bgColor, Color textColor}) _getStatusBadge(
    String status,
  ) {
    if (_isClosed(status)) {
      return (
        label: 'Selesai',
        bgColor: const Color(0xFFDCFCE7),
        textColor: const Color(0xFF15803D),
      );
    }
    if (_isInProgress(status)) {
      return (
        label: 'Dalam Penanganan',
        bgColor: const Color(0xFFFEF3C7),
        textColor: const Color(0xFFB45309),
      );
    }
    return (
      label: 'Diproses Admin',
      bgColor: const Color(0xFFDBEAFE),
      textColor: const Color(0xFF1D4ED8),
    );
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr).toLocal();
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final badge = _getStatusBadge(ticket.status);
    final closed = _isClosed(ticket.status);

    final events = [
      (
        'Laporan diterima',
        'Masuk antrean tim teknis.',
        _formatDate(ticket.createdAt),
      ),
      for (final action in ticket.actions)
        (
          action.actionType,
          action.note,
          [
            if (action.createdAt.isNotEmpty) _formatDate(action.createdAt),
            if (action.userName.isNotEmpty) action.userName,
          ].join('  \u2022  '),
        ),
      if (closed || ticket.solution.isNotEmpty)
        (closed ? 'Tiket selesai' : 'Solusi', ticket.solution, ''),
    ];
    return Scaffold(
      backgroundColor: portalBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        centerTitle: false,
        titleSpacing: 0,
        toolbarHeight: 68,
        scrolledUnderElevation: 0,
        title: Text(
          closed ? 'Detail tiket' : 'Tiket aktif',
          style: portalHeading.copyWith(fontSize: 22),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          children: [
            PortalPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ticket.ticketNumber,
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .34,
                        ),
                        child: PortalBadge(
                          badge.label,
                          foreground: badge.textColor,
                          background: badge.bgColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ticket.title,
                    style: portalHeading.copyWith(fontSize: 21),
                  ),
                  if (!closed && ticket.address.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Lokasi pemasangan',
                      style: TextStyle(color: portalMuted),
                    ),
                    Text(
                      ticket.address,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (!closed)
                    const Text('Keluhan', style: TextStyle(color: portalMuted)),
                  Text(
                    ticket.description.isEmpty ? '-' : ticket.description,
                    style: const TextStyle(color: portalMuted, height: 1.5),
                  ),
                  if (ticket.category.isNotEmpty || ticket.priority.isNotEmpty)
                    Text(
                      [
                        if (ticket.category.isNotEmpty) ticket.category,
                        if (ticket.priority.isNotEmpty)
                          'Prioritas ${ticket.priority}',
                      ].join('  \u2022  '),
                      style: const TextStyle(
                        color: portalMuted,
                        fontSize: 12,
                        height: 2,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            const Text('Riwayat penanganan', style: portalHeading),
            const SizedBox(height: 18),
            PortalPanel(
              child: Column(
                children: [
                  for (final (index, event) in events.indexed)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor:
                                    closed && index == events.length - 1
                                    ? const Color(0xff087559)
                                    : primaryColor,
                                child: const Icon(
                                  Icons.check,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                              if (index < events.length - 1)
                                Expanded(
                                  child: Container(width: 2, color: portalLine),
                                ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: index == events.length - 1 ? 0 : 26,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event.$1,
                                    style: portalHeading.copyWith(fontSize: 15),
                                  ),
                                  if (event.$2.isNotEmpty)
                                    Text(
                                      event.$2,
                                      style: const TextStyle(
                                        color: portalMuted,
                                        height: 1.55,
                                      ),
                                    ),
                                  if (event.$3.isNotEmpty)
                                    Text(
                                      event.$3,
                                      style: const TextStyle(
                                        color: portalMuted,
                                        fontSize: 12,
                                        height: 1.6,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (onGoToChat != null)
                FilledButton(
                  style: portalButton(context),
                  onPressed: () {
                    Navigator.pop(context);
                    onGoToChat!();
                  },
                  child: Text(
                    closed ? 'Hubungi CS tentang tiket ini' : 'Chat CS',
                    textAlign: TextAlign.center,
                  ),
                ),
              if (!closed && onHome != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onHome!();
                  },
                  child: const Text('Kembali ke beranda'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
