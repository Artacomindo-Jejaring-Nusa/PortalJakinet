import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/technician_ticket.dart';
import '../providers/customer_provider.dart';
import 'ticket_detail_screen.dart';

class TicketTab extends StatefulWidget {
  final VoidCallback? onGoToChat;

  const TicketTab({super.key, this.onGoToChat});

  @override
  State<TicketTab> createState() => _TicketTabState();
}

class _TicketTabState extends State<TicketTab> {
  String _filter = 'all'; // 'all', 'active', 'closed'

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

  _StatusBadgeInfo _getStatusBadge(String status) {
    if (_isClosed(status)) {
      return const _StatusBadgeInfo(
        label: 'Selesai',
        bgColor: Color(0xFFDCFCE7),
        textColor: Color(0xFF15803D),
        dotColor: Color(0xFF22C55E),
      );
    }
    if (_isInProgress(status)) {
      return const _StatusBadgeInfo(
        label: 'Dalam Penanganan',
        bgColor: Color(0xFFFEF3C7),
        textColor: Color(0xFFB45309),
        dotColor: Color(0xFFF59E0B),
      );
    }
    return const _StatusBadgeInfo(
      label: 'Diproses Admin',
      bgColor: Color(0xFFDBEAFE),
      textColor: Color(0xFF1D4ED8),
      dotColor: Color(0xFF3B82F6),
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
    final provider = context.watch<CustomerProvider>();
    final tickets = provider.tickets;
    final activeCount = provider.activeTickets.length;
    final primaryColor = Theme.of(context).primaryColor;

    final filtered = tickets.where((t) {
      if (_filter == 'active') return !_isClosed(t.status);
      if (_filter == 'closed') return _isClosed(t.status);
      return true;
    }).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        // Header Row
        Row(
          children: [
            const Expanded(
              child: Text(
                'Laporan Gangguan',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            if (activeCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Text(
                  '$activeCount Aktif',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Info Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF2563EB)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Status laporan gangguan dikoordinasikan & diproses langsung oleh Tim Technical Support Admin JPO.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1E40AF),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Filter Chips
        Row(
          children: [
            _buildFilterChip('all', 'Semua', primaryColor),
            const SizedBox(width: 8),
            _buildFilterChip('active', 'Aktif', primaryColor),
            const SizedBox(width: 8),
            _buildFilterChip('closed', 'Selesai', primaryColor),
          ],
        ),
        const SizedBox(height: 16),

        // Content: jika > 3 tiket, tampilkan mode List ringkas yang bisa diklik ke Detail Tiket
        if (filtered.isEmpty)
          _buildEmptyState(primaryColor, hasAnyTickets: tickets.isNotEmpty)
        else if (filtered.length > 3)
          ...filtered.map((ticket) => _buildTicketListItem(ticket, primaryColor))
        else
          ...filtered.map((ticket) => _buildTicketCard(ticket, primaryColor)),

        const SizedBox(height: 12),

        // Quick Action to Contact CS
        if (widget.onGoToChat != null)
          OutlinedButton.icon(
            onPressed: widget.onGoToChat,
            icon: Icon(Icons.support_agent_rounded, color: primaryColor, size: 18),
            label: Text(
              'Butuh Bantuan Baru? Hubungi CS',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: BorderSide(color: primaryColor.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              backgroundColor: Colors.white,
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildFilterChip(String value, String label, Color primaryColor) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primaryColor : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color primaryColor, {required bool hasAnyTickets}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Color(0xFF16A34A),
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasAnyTickets
                ? 'Tidak ada tiket pada filter ini'
                : 'Tidak ada gangguan aktif',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasAnyTickets
                ? 'Coba pilih filter lain untuk melihat riwayat laporan Anda.'
                : 'Layanan internet Anda berjalan lancar.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  void _openTicketDetail(TechnicianTicket ticket) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TicketDetailScreen(
          ticket: ticket,
          onGoToChat: widget.onGoToChat,
        ),
      ),
    );
  }

  Widget _buildTicketListItem(TechnicianTicket ticket, Color primaryColor) {
    final badge = _getStatusBadge(ticket.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openTicketDetail(ticket),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    size: 20,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            ticket.ticketNumber,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          if (ticket.category.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                ticket.category,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ticket.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _formatDate(ticket.createdAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: badge.bgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: badge.textColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Detail',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard(TechnicianTicket ticket, Color primaryColor) {
    final badge = _getStatusBadge(ticket.status);
    final closed = _isClosed(ticket.status);

    return GestureDetector(
      onTap: () => _openTicketDetail(ticket),
      child: Container(
      margin: const EdgeInsets.only(bottom: 14),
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
          // Top Header: Ticket Number, Category, Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.confirmation_number_outlined,
                  size: 20,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          ticket.ticketNumber,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        if (ticket.category.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              ticket.category,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ticket.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badge.bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badge.textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.description.isNotEmpty ? ticket.description : '-',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF334155),
                    height: 1.4,
                  ),
                ),
                if (ticket.solution.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle_outline_rounded, size: 14, color: Color(0xFF15803D)),
                            SizedBox(width: 5),
                            Text(
                              'Solusi / Penanganan Tim Admin:',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ticket.solution,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF166534),
                            height: 1.35,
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

          // Timeline Section
          const Row(
            children: [
              Icon(Icons.access_time_rounded, size: 15, color: Color(0xFF475569)),
              SizedBox(width: 6),
              Text(
                'Lacak Penanganan (Track Action History)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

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

          _buildTimelineItem(
            badgeLabel: 'UNDER MAINTENANCE',
            badgeBg: const Color(0xFFFEF3C7),
            badgeText: const Color(0xFFB45309),
            dotColor: const Color(0xFFF59E0B),
            time: 'Perbaikan & Pemeliharaan',
            actor: 'Tim Support & Teknisi Lapangan',
            notes: ticket.actions.isNotEmpty && ticket.actions.first.note.isNotEmpty
                ? ticket.actions.first.note
                : (ticket.solution.isNotEmpty
                    ? ticket.solution
                    : 'Pengecekan jaringan & perbaikan fisik/ODP sedang/telah dilakukan oleh teknisi.'),
            isLast: ticket.actions.length <= 1 && !closed,
          ),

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
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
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
                  const SizedBox(height: 3),
                  Text(
                    actor,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                      height: 1.35,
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

class _StatusBadgeInfo {
  final String label;
  final Color bgColor;
  final Color textColor;
  final Color dotColor;

  const _StatusBadgeInfo({
    required this.label,
    required this.bgColor,
    required this.textColor,
    required this.dotColor,
  });
}
