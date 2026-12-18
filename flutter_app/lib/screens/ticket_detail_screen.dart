import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/technician_ticket.dart';

class TicketDetailScreen extends StatelessWidget {
  final TechnicianTicket ticket;
  final VoidCallback? onGoToChat;

  const TicketDetailScreen({
    super.key,
    required this.ticket,
    this.onGoToChat,
  });

  bool _isClosed(String status) {
    final s = status.toLowerCase();
    return s.contains('closed') || s.contains('selesai') || s.contains('resolved');
  }

  bool _isInProgress(String status) {
    final s = status.toLowerCase();
    return s.contains('progress') ||
        s.contains('maintenance') ||
        s.contains('proses') ||
        s.contains('teknisi');
  }

  ({String label, Color bgColor, Color textColor}) _getStatusBadge(String status) {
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
    final primaryColor = Theme.of(context).primaryColor;
    final badge = _getStatusBadge(ticket.status);
    final closed = _isClosed(ticket.status);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Detail Tiket ${ticket.ticketNumber}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.confirmation_number_outlined,
                        size: 22,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.ticketNumber,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ticket.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: badge.bgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: badge.textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    if (ticket.category.isNotEmpty)
                      _buildMetaChip(Icons.category_outlined, 'Kategori', ticket.category),
                    if (ticket.priority.isNotEmpty)
                      _buildMetaChip(Icons.flag_outlined, 'Prioritas', ticket.priority),
                    _buildMetaChip(Icons.calendar_today_outlined, 'Dibuat', _formatDate(ticket.createdAt)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Deskripsi & Solusi Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail Keluhan / Laporan',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    ticket.description.isNotEmpty ? ticket.description : '-',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF334155),
                      height: 1.45,
                    ),
                  ),
                ),
                if (ticket.solution.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle_outline_rounded, size: 15, color: Color(0xFF15803D)),
                            SizedBox(width: 6),
                            Text(
                              'Solusi / Penanganan Tim Admin',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ticket.solution,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF166534),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Follow Up & Timeline Penanganan Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history_edu_rounded, size: 18, color: primaryColor),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Riwayat Follow Up & Penanganan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${ticket.actions.length} Update',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Step 1: Open
                _buildTimelineItem(
                  badgeLabel: 'OPEN',
                  badgeBg: const Color(0xFFDBEAFE),
                  badgeText: const Color(0xFF1D4ED8),
                  dotColor: const Color(0xFF3B82F6),
                  time: _formatDate(ticket.createdAt),
                  actor: 'System / Admin JPO',
                  notes: 'Laporan gangguan tercatat & masuk antrean penanganan Tim JPO.',
                  isLast: false,
                ),

                // Step 2: Under Maintenance / First Action
                _buildTimelineItem(
                  badgeLabel: ticket.actions.isNotEmpty
                      ? ticket.actions.first.actionType.toUpperCase()
                      : 'UNDER MAINTENANCE',
                  badgeBg: const Color(0xFFFEF3C7),
                  badgeText: const Color(0xFFB45309),
                  dotColor: const Color(0xFFF59E0B),
                  time: ticket.actions.isNotEmpty
                      ? _formatDate(ticket.actions.first.createdAt)
                      : 'Perbaikan & Pemeliharaan',
                  actor: ticket.actions.isNotEmpty
                      ? ticket.actions.first.userName
                      : 'Tim Support & Teknisi Lapangan',
                  notes: ticket.actions.isNotEmpty && ticket.actions.first.note.isNotEmpty
                      ? ticket.actions.first.note
                      : (ticket.solution.isNotEmpty
                          ? ticket.solution
                          : 'Pengecekan jaringan & perbaikan fisik/ODP sedang/telah dilakukan oleh teknisi.'),
                  isLast: ticket.actions.length <= 1 && !closed,
                ),

                // Additional Follow Ups from Admin/Teknisi
                if (ticket.actions.length > 1)
                  ...ticket.actions.skip(1).toList().asMap().entries.map((entry) {
                    final idx = entry.key;
                    final act = entry.value;
                    final isLastAction = !closed && idx == ticket.actions.length - 2;
                    return _buildTimelineItem(
                      badgeLabel: act.actionType.toUpperCase(),
                      badgeBg: const Color(0xFFFEF3C7),
                      badgeText: const Color(0xFFB45309),
                      dotColor: const Color(0xFFF59E0B),
                      time: _formatDate(act.createdAt),
                      actor: act.userName,
                      notes: act.note.isNotEmpty ? act.note : '-',
                      isLast: isLastAction,
                    );
                  }),

                // Step 3: Closed
                if (closed)
                  _buildTimelineItem(
                    badgeLabel: 'CLOSED',
                    badgeBg: const Color(0xFFDCFCE7),
                    badgeText: const Color(0xFF15803D),
                    dotColor: const Color(0xFF22C55E),
                    time: 'Selesai',
                    actor: 'Admin / Teknisi',
                    notes: 'Laporan gangguan telah diselesaikan dan tiket ditutup.',
                    isLast: true,
                  ),
              ],
            ),
          ),

          if (onGoToChat != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onGoToChat?.call();
              },
              icon: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 18),
              label: const Text(
                'Follow Up via Live Chat CS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF64748B)),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineItem({
    required String badgeLabel,
    required Color badgeBg,
    required Color badgeText,
    required Color dotColor,
    required String time,
    required String actor,
    required String notes,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badgeLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: badgeText,
                          ),
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    actor,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF475569),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
