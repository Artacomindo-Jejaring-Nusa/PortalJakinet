import '../widgets/portal_panel.dart';
import '../widgets/portal_filter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/technician_ticket.dart';
import '../providers/customer_provider.dart';
import 'ticket_detail_screen.dart';

class TicketTab extends StatefulWidget {
  final VoidCallback? onGoToChat;

  final VoidCallback? onReport, onHome;
  const TicketTab({super.key, this.onGoToChat, this.onReport, this.onHome});

  @override
  State<TicketTab> createState() => _TicketTabState();
}

class _TicketTabState extends State<TicketTab> {
  String _filter = 'all'; // 'all', 'active', 'closed'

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

  _StatusBadgeInfo _getStatusBadge(String status) {
    if (_isClosed(status)) {
      return const _StatusBadgeInfo(
        label: 'Selesai',
        bgColor: Color(0xFFDCFCE7),
        textColor: Color(0xFF15803D),
      );
    }
    if (_isInProgress(status)) {
      return const _StatusBadgeInfo(
        label: 'Dalam Penanganan',
        bgColor: Color(0xFFFEF3C7),
        textColor: Color(0xFFB45309),
      );
    }
    return const _StatusBadgeInfo(
      label: 'Diproses Admin',
      bgColor: Color(0xFFDBEAFE),
      textColor: Color(0xFF1D4ED8),
    );
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr).toLocal();
      return DateFormat('d MMM yyyy', 'id_ID').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerProvider>();
    final tickets = provider.tickets;

    final primaryColor = Theme.of(context).colorScheme.primary;

    final filtered = tickets.where((t) {
      if (_filter == 'active') return !_isClosed(t.status);
      if (_filter == 'closed') return _isClosed(t.status);
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 19, 20, 8),
            children: [
              PortalFilter(
                options: const {
                  'all': 'Semua',
                  'active': 'Aktif',
                  'closed': 'Selesai',
                },
                value: _filter,
                onChanged: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: 20),
              if (filtered.isEmpty)
                _buildEmptyState(
                  primaryColor,
                  hasAnyTickets: tickets.isNotEmpty,
                )
              else
                for (final ticket in filtered)
                  _buildTicketListItem(ticket, primaryColor),
              const SizedBox(height: 12),
            ],
          ),
        ),
        if (widget.onGoToChat != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(
              onPressed: widget.onReport ?? widget.onGoToChat,
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Laporkan gangguan'),
            ),
          ),
      ],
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
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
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
          onHome: widget.onHome,
          onGoToChat: widget.onGoToChat,
        ),
      ),
    );
  }

  Widget _buildTicketListItem(TechnicianTicket ticket, Color primary) {
    final badge = _getStatusBadge(ticket.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PortalPanel(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
        onTap: () => _openTicketDetail(ticket),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    ticket.title,
                    style: portalHeading.copyWith(fontSize: 16),
                  ),
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .34,
                  ),
                  child: PortalBadge(
                    badge.label,
                    background: badge.bgColor,
                    foreground: badge.textColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${ticket.ticketNumber}   \u2022   ${_formatDate(ticket.createdAt)}',
                    style: const TextStyle(color: portalMuted, fontSize: 14),
                  ),
                ),
                Icon(Icons.chevron_right, color: primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadgeInfo {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusBadgeInfo({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });
}
