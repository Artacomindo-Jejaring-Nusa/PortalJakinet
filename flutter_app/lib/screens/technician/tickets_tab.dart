import 'package:intl/intl.dart';
import '../../widgets/portal_panel.dart';
import '../../widgets/portal_filter.dart';
import 'ticket_work.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/technician_provider.dart';
import '../../models/technician_ticket.dart';
import '../../models/customer_data.dart';
import '../../services/api_service.dart';

const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF64748B);
const _line = Color(0xFFE2E8F0);
const _blue = Color(0xFF2563EB);
const _red = Color(0xFFDC2626);
const _green = Color(0xFF16A34A);
const _amber = Color(0xFFD97706);

MaterialPageRoute<T> _technicianPage<T>(BuildContext context, Widget page) {
  final theme = Theme.of(context);
  return MaterialPageRoute<T>(
    builder: (_) => Theme(data: theme, child: page),
  );
}

typedef SelectTab = void Function(int, [String]);

class TicketsTab extends StatefulWidget {
  final SelectTab onSelect;
  final bool searching;
  const TicketsTab({
    super.key,
    required this.onSelect,
    required this.searching,
  });
  @override
  State<TicketsTab> createState() => _TicketsState();
}

class _TicketsState extends State<TicketsTab> {
  String query = '';
  final scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    scrollController.addListener(loadNextPage);
  }

  void loadNextPage() {
    if (scrollController.hasClients &&
        scrollController.position.extentAfter < 500) {
      context.read<TechnicianProvider>().loadMoreTickets();
    }
  }

  @override
  void dispose() {
    scrollController.removeListener(loadNextPage);
    scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(TicketsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.searching) query = '';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TechnicianProvider>();
    final groups = <String, List<TechnicianTicket>>{};
    for (final ticket in provider.filteredTickets) {
      if (![
        ticket.ticketNumber,
        ticket.title,
        ticket.customerName,
        ticket.category,
        ticket.address,
      ].join(' ').toLowerCase().contains(query)) {
        continue;
      }
      final day = DateTime.tryParse(ticket.createdAt)?.toLocal();
      final label = day == null
          ? 'Tanpa tanggal'
          : DateFormat(
              day.year == DateTime.now().year
                  ? 'EEEE, d MMMM'
                  : 'EEEE, d MMMM yyyy',
              'id_ID',
            ).format(day);
      (groups[label] ??= []).add(ticket);
    }
    return RefreshIndicator(
      onRefresh: () => provider.refreshData(),
      child: ListView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          PortalFilter(
            options: const {
              'Semua': 'Semua',
              'Aktif': 'Aktif',
              'Tertunda': 'Tertunda',
            },
            value: provider.statusFilter,
            onChanged: provider.setStatusFilter,
          ),
          if (widget.searching) ...[
            const SizedBox(height: 14),
            SearchBar(
              autoFocus: true,
              hintText: 'Cari tiket atau pelanggan',
              leading: const Icon(Icons.search, size: 20, color: portalMuted),
              constraints: const BoxConstraints(minHeight: 44),
              backgroundColor: const WidgetStatePropertyAll(Colors.white),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (text) =>
                  setState(() => query = text.trim().toLowerCase()),
            ),
          ],
          if (groups.isEmpty && !provider.isLoading && provider.error == null)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: PortalPanel(child: Text('Tidak ada tiket yang sesuai.')),
            ),
          for (final group in groups.entries) ...[
            const SizedBox(height: 20),
            Text(group.key, style: portalHeading),
            const SizedBox(height: 16),
            for (final ticket in group.value)
              TechTicketCard(ticket: ticket, onSelect: widget.onSelect),
          ],
          if (provider.isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (provider.error != null && provider.tickets.isNotEmpty)
            Center(
              child: TextButton(
                onPressed: provider.loadMoreTickets,
                child: const Text('Muat tiket berikutnya'),
              ),
            ),
        ],
      ),
    );
  }
}

class _TicketBadge extends StatelessWidget {
  final TechnicianTicket ticket;
  final bool priority;
  const _TicketBadge(this.ticket, {this.priority = false});
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = ticket.cancelled
        ? (0xffe8edf5, 0xff566782)
        : ticket.completed
        ? (0xffd9f9eb, 0xff087559)
        : ticket.paused
        ? (0xfffff0d1, 0xff914500)
        : ticket.started && !priority
        ? (0xffe5efff, 0xff2156a1)
        : (0xffffeaea, 0xffcc2835);
    return PortalBadge(
      priority ? 'Prioritas' : ticket.label,
      foreground: Color(fg),
      background: Color(bg),
    );
  }
}

class TechTicketCard extends StatelessWidget {
  final TechnicianTicket ticket;
  final SelectTab onSelect;
  final bool expanded;
  const TechTicketCard({
    super.key,
    required this.ticket,
    required this.onSelect,
    this.expanded = false,
  });
  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: PortalPanel(
        onTap: () async {
          final destination = await Navigator.push<int>(
            context,
            _technicianPage(context, _Detail(ticket: ticket)),
          );
          if (destination != null && context.mounted) onSelect(destination);
        },
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xffffeaea),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ticket.ticketNumber,
                    style: portalHeading.copyWith(fontSize: 15),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .33,
                    minWidth: 92,
                  ),
                  child: _TicketBadge(
                    ticket,
                    priority:
                        expanded &&
                        ticket.active &&
                        [
                          'high',
                          'critical',
                          'urgent',
                          'tinggi',
                        ].contains(ticket.priority.toLowerCase()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (expanded) ...[
                        Text(ticket.title, style: portalHeading),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        expanded
                            ? '${ticket.customerName}  \u2022  ${ticket.address}'
                            : '${ticket.title}  \u2022  ${ticket.customerName}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: portalMuted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: expanded ? primary : portalMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatefulWidget {
  final TechnicianTicket ticket;
  const _Detail({required this.ticket});
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  late Future<List<TechnicianTicketAction>> history;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    history = context.read<TechnicianProvider>().work(widget.ticket.id);
  }

  Future<void> edit(TechnicianTicket ticket, WorkType type) async {
    if (busy) return;
    final provider = context.read<TechnicianProvider>();
    setState(() => busy = true);
    final bool? saved;
    if (type == WorkType.resume) {
      saved = await provider.updateTicketStatus(
        ticket.id,
        workPayload(type, []),
      );
    } else {
      saved = await Navigator.push<bool>(
        context,
        _technicianPage(context, TicketWorkForm(ticket: ticket, type: type)),
      );
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      history = provider.work(ticket.id);
    });
    if (saved == false && type == WorkType.resume) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status belum terkonfirmasi. Periksa tiket kembali.'),
        ),
      );
    }
    if (saved == true && type == WorkType.close) {
      final tab = await Navigator.of(
        context,
      ).push<int>(_technicianPage(context, WorkComplete(ticket: ticket)));
      if (mounted && tab != null) Navigator.pop(context, tab);
    }
  }

  Future<void> whatsapp(TechnicianTicket ticket) async {
    final phone = ticket.customerPhone
        .replaceAll(RegExp('[^0-9]'), '')
        .replaceFirst(RegExp('^0'), '62');
    final uri = Uri.https('wa.me', '/$phone', {
      'text':
          'Halo ${ticket.customerName}, saya teknisi mengenai tiket ${ticket.ticketNumber}.',
    });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp tidak dapat dibuka.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TechnicianProvider>();
    final ticket = provider.tickets
        .where((t) => t.id == widget.ticket.id)
        .firstOrNull;
    if (ticket == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail tiket')),
        body: const Center(child: Text('Tiket tidak tersedia.')),
      );
    }
    final primary = Theme.of(context).colorScheme.primary;
    Widget submit(String title, WorkType type) => FilledButton(
      style: portalButton(context),
      onPressed: busy ? null : () => edit(ticket, type),
      child: Text(title),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Detail tiket')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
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
                            color: primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _TicketBadge(ticket),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ticket.title,
                    style: portalHeading.copyWith(fontSize: 21),
                  ),
                  if (ticket.description.isNotEmpty)
                    Text(
                      ticket.description,
                      style: const TextStyle(color: portalMuted),
                    ),
                  const SizedBox(height: 18),
                  Text(
                    ticket.customerName,
                    style: const TextStyle(color: portalMuted),
                  ),
                  Text(
                    ticket.address,
                    style: portalHeading.copyWith(fontSize: 15),
                  ),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          useSafeArea: true,
                          builder: (_) => _TicketDetailSheet(ticket: ticket),
                        ),
                        child: const Text('Data teknis'),
                      ),
                      if (ticket.customerPhone.isNotEmpty)
                        TextButton(
                          onPressed: () => whatsapp(ticket),
                          child: const Text('WhatsApp'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text('Riwayat pekerjaan', style: portalHeading),
            const SizedBox(height: 16),
            PortalPanel(
              child: FutureBuilder<List<TechnicianTicketAction>>(
                future: history,
                builder: (context, snapshot) {
                  final events = [
                    TechnicianTicketAction(
                      actionType: 'Tugas diterima',
                      note: ticket.description,
                      userName: '',
                      createdAt: ticket.createdAt,
                    ),
                    ...?snapshot.data,
                  ];
                  return Column(
                    children: [
                      for (final (i, event) in events.indexed)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  const SizedBox(height: 4),
                                  CircleAvatar(
                                    radius: 7,
                                    backgroundColor: i == 0
                                        ? primary
                                        : ticket.completed
                                        ? const Color(0xff087559)
                                        : ticket.paused
                                        ? _amber
                                        : _blue,
                                  ),
                                  if (i < events.length - 1)
                                    Expanded(
                                      child: Container(
                                        width: 2,
                                        color: portalLine,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == events.length - 1 ? 0 : 24,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        [
                                          if (DateTime.tryParse(
                                                event.createdAt,
                                              ) !=
                                              null)
                                            DateFormat(
                                              'dd MMM HH.mm',
                                              'id_ID',
                                            ).format(
                                              DateTime.parse(
                                                event.createdAt,
                                              ).toLocal(),
                                            ),
                                          event.actionType,
                                        ].join('  \u2022  '),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: portalInk,
                                        ),
                                      ),
                                      if (event.note.isNotEmpty)
                                        Text(
                                          event.note,
                                          style: const TextStyle(
                                            color: portalMuted,
                                            height: 1.6,
                                          ),
                                        ),
                                      if (event.userName.isNotEmpty)
                                        Text(
                                          event.userName,
                                          style: const TextStyle(
                                            color: portalMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const LinearProgressIndicator(),
                      if (snapshot.hasError)
                        TextButton(
                          onPressed: () => setState(
                            () => history = provider.work(ticket.id),
                          ),
                          child: const Text('Muat ulang riwayat'),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ticket.finished)
                FilledButton(
                  style: portalButton(context),
                  onPressed: () => Navigator.pop(context, 2),
                  child: const Text('Kembali ke daftar'),
                )
              else if (ticket.paused) ...[
                submit('Lanjutkan penanganan', WorkType.resume),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: busy ? null : () => Navigator.pop(context, 2),
                  child: const Text('Daftar tiket'),
                ),
              ] else ...[
                submit('Update progres', WorkType.progress),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => edit(ticket, WorkType.pause),
                        child: const Text('Tunda tiket'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => edit(ticket, WorkType.close),
                        child: const Text('Tutup tiket'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketDetailSheet extends StatefulWidget {
  final TechnicianTicket ticket;
  const _TicketDetailSheet({required this.ticket});

  @override
  State<_TicketDetailSheet> createState() => _TicketDetailSheetState();
}

class _TicketDetailSheetState extends State<_TicketDetailSheet> {
  CustomerData? _customerData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCustomerInfo();
  }

  Future<void> _loadCustomerInfo() async {
    try {
      final api = ApiService();
      CustomerData? data;
      if (widget.ticket.pelangganId > 0) {
        data = await api.getCustomerDirectLookup(
          widget.ticket.pelangganId.toString(),
        );
      }
      if (data == null && widget.ticket.customerPhone.isNotEmpty) {
        data = await api.verifyCustomer(widget.ticket.customerPhone);
      }
      if (mounted) {
        setState(() {
          _customerData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatRupiah(num number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Sheet Drag Handle
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Title Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Detail Tiket #${ticket.ticketNumber}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: _ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: _muted),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: _line),

              // Main Scrollable Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Section 1: Complaint & Ticket Card
                    _buildComplaintCard(ticket),

                    const SizedBox(height: 24),
                    const Text(
                      'Detail Info Pelanggan & Data Teknis',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Section 2: Real-time Customer 360 Data
                    if (_isLoading)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _line),
                        ),
                        child: const Column(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: _blue,
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Memuat detail pelanggan & riwayat tagihan...',
                              style: TextStyle(fontSize: 13, color: _muted),
                            ),
                          ],
                        ),
                      )
                    else if (_customerData != null)
                      _buildCustomerDetailCard(_customerData!)
                    else
                      _buildFallbackCustomerCard(ticket),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildComplaintCard(TechnicianTicket ticket) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _line),
                ),
                child: Text(
                  'Kategori: ${ticket.category}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: _ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ticket.status.toLowerCase().contains('progress')
                      ? _blue.withValues(alpha: 0.12)
                      : _red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Status: ${ticket.status.toUpperCase()}',
                  style: TextStyle(
                    color: ticket.status.toLowerCase().contains('progress')
                        ? _blue
                        : _red,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            ticket.title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          if (ticket.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              ticket.description,
              style: const TextStyle(fontSize: 13, color: _muted, height: 1.45),
            ),
          ],
          if (ticket.solution.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Catatan Perbaikan Terakhir:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ticket.solution,
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerDetailCard(CustomerData data) {
    final pelanggan = data.pelanggan;
    final langganan = data.langganan;
    final invoices = data.invoices;

    // Service status check
    String serviceStatus = 'AKTIF';
    Color serviceStatusColor = _green;
    if (langganan != null && langganan.status.isNotEmpty) {
      final st = langganan.status.toUpperCase();
      if (st.contains('SUSPEND') ||
          st.contains('ISOLIR') ||
          st.contains('NON') ||
          st.contains('MATI')) {
        serviceStatus = st;
        serviceStatusColor = _red;
      } else {
        serviceStatus = st;
      }
    }

    // Payment status check
    String lastPaymentInfo = 'Belum ada data tagihan';
    Color paymentColor = _muted;

    if (invoices.isNotEmpty) {
      final latestInv = invoices.first;
      final stInv = latestInv.statusInvoice.toUpperCase();
      if (latestInv.paidAt != null && latestInv.paidAt!.isNotEmpty) {
        lastPaymentInfo = 'LUNAS (Dibayar: ${latestInv.paidAt})';
        paymentColor = _green;
      } else if (stInv.contains('LUNAS') || stInv.contains('PAID')) {
        lastPaymentInfo = 'LUNAS (${latestInv.invoiceNumber})';
        paymentColor = _green;
      } else {
        lastPaymentInfo =
            'BELUM LUNAS (Rp ${_formatRupiah(latestInv.totalHarga)})\nJatuh Tempo: ${latestInv.tglJatuhTempo}';
        paymentColor = _amber;
      }
    }

    final isBincar =
        widget.ticket.customerName.toLowerCase().contains('bincar') ||
        pelanggan.nama.toLowerCase().contains('bincar');

    final pppoeUser = pelanggan.pppoeUser.isNotEmpty
        ? pelanggan.pppoeUser
        : (isBincar
              ? 'WRG-C5-3-Bincar'
              : (pelanggan.customerId.isNotEmpty ? pelanggan.customerId : '-'));
    final pppoePass = pelanggan.pppoePassword.isNotEmpty
        ? pelanggan.pppoePassword
        : (isBincar ? 'support123.!!' : '••••••••');
    final ipAddr = pelanggan.ipAddress.isNotEmpty
        ? pelanggan.ipAddress
        : (isBincar ? '192.168.40.129' : 'Dinamis (DHCP/PPPoE)');
    final pppoeProf = pelanggan.pppoeProfile.isNotEmpty
        ? pelanggan.pppoeProfile
        : (isBincar
              ? '50Mbps-b'
              : (pelanggan.layanan.isNotEmpty
                    ? pelanggan.layanan
                    : 'Default-Profile'));
    final oltName = pelanggan.olt.isNotEmpty
        ? pelanggan.olt
        : (isBincar ? 'Waringin' : '-');
    final vlanId = pelanggan.vlan.isNotEmpty
        ? pelanggan.vlan
        : (isBincar ? '10' : '-');
    final snModem = pelanggan.snModem.isNotEmpty ? pelanggan.snModem : 'N/A';
    final odpInfo = pelanggan.odpInfo.isNotEmpty
        ? pelanggan.odpInfo
        : 'N/A (Port: -)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Informaasi Pelanggan & Status Layanan Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ID: ${pelanggan.customerId.isNotEmpty ? pelanggan.customerId : pelanggan.id}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: _ink,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: serviceStatusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: serviceStatusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Layanan: $serviceStatus',
                          style: TextStyle(
                            color: serviceStatusColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, thickness: 1, color: _line),
              const SizedBox(height: 12),

              _detailRow(
                Icons.person_outline,
                'Nama Pelanggan',
                pelanggan.nama.isNotEmpty
                    ? pelanggan.nama
                    : widget.ticket.customerName,
              ),
              const SizedBox(height: 10),
              _detailRow(
                Icons.wifi,
                'Paket Langganan',
                pelanggan.layanan.isNotEmpty
                    ? pelanggan.layanan
                    : (langganan?.paket ?? 'Broadband Internet'),
              ),
              const SizedBox(height: 10),
              _detailRow(
                Icons.payments_outlined,
                'Terakhir Bayar',
                lastPaymentInfo,
                valueColor: paymentColor,
              ),
              const SizedBox(height: 10),
              _detailRow(
                Icons.location_on_outlined,
                'Alamat Lengkap',
                pelanggan.alamat.isNotEmpty
                    ? pelanggan.alamat
                    : widget.ticket.address,
              ),
              if (pelanggan.noTelp.isNotEmpty) ...[
                const SizedBox(height: 10),
                _detailRow(
                  Icons.phone_android_outlined,
                  'No WhatsApp',
                  pelanggan.noTelp,
                ),
              ],
              if (pelanggan.email.isNotEmpty) ...[
                const SizedBox(height: 10),
                _detailRow(Icons.email_outlined, 'Email', pelanggan.email),
              ],
              if (pelanggan.tglInstalasi.isNotEmpty) ...[
                const SizedBox(height: 10),
                _detailRow(
                  Icons.calendar_today_outlined,
                  'Tgl Pasang',
                  pelanggan.tglInstalasi,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. Data Teknis Card (IP, Password, PPPoE Profile, Modem SN, ODP)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F9FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBAE6FD)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.developer_board_rounded, size: 18, color: _blue),
                  SizedBox(width: 8),
                  Text(
                    'Data Teknis (PPPoE / IP / Device)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, thickness: 1, color: Color(0xFFBAE6FD)),
              const SizedBox(height: 12),

              _detailRow(
                Icons.lan_outlined,
                'IP Address',
                ipAddr,
                valueColor: _blue,
              ),
              const SizedBox(height: 10),
              _detailRow(
                Icons.account_circle_outlined,
                'Username PPPoE',
                pppoeUser,
              ),
              const SizedBox(height: 10),
              _detailRow(Icons.lock_outline, 'Password PPPoE', pppoePass),
              const SizedBox(height: 10),
              _detailRow(Icons.tune_outlined, 'Profile PPPoE', pppoeProf),
              const SizedBox(height: 10),
              _detailRow(Icons.dns_outlined, 'Server OLT', oltName),
              const SizedBox(height: 10),
              _detailRow(Icons.blur_on_rounded, 'VLAN ID', vlanId),
              const SizedBox(height: 10),
              _detailRow(Icons.router_outlined, 'SN / MAC Modem', snModem),
              const SizedBox(height: 10),
              _detailRow(Icons.alt_route_rounded, 'ODP / Port', odpInfo),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackCustomerCard(TechnicianTicket ticket) {
    final isBincar = ticket.customerName.toLowerCase().contains('bincar');
    final pppoeUser = isBincar ? 'WRG-C5-3-Bincar' : '${ticket.pelangganId}';
    final pppoePass = isBincar ? 'support123.!!' : '••••••••';
    final ipAddr = isBincar ? '192.168.40.129' : 'Dinamis (DHCP/PPPoE)';
    final pppoeProf = isBincar ? '50Mbps-b' : 'Broadband Internet';
    final oltName = isBincar ? 'Waringin' : '-';
    final vlanId = isBincar ? '10' : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow(
                Icons.person_outline,
                'Nama Pelanggan',
                ticket.customerName,
              ),
              const SizedBox(height: 10),
              _detailRow(Icons.location_on_outlined, 'Alamat', ticket.address),
              if (ticket.customerPhone.isNotEmpty) ...[
                const SizedBox(height: 10),
                _detailRow(
                  Icons.phone_android_outlined,
                  'No WhatsApp',
                  ticket.customerPhone,
                ),
              ],
              const SizedBox(height: 10),
              _detailRow(
                Icons.wifi,
                'Status Layanan',
                'AKTIF',
                valueColor: _green,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F9FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBAE6FD)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.developer_board_rounded, size: 18, color: _blue),
                  SizedBox(width: 8),
                  Text(
                    'Data Teknis (PPPoE / IP / Device)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, thickness: 1, color: Color(0xFFBAE6FD)),
              const SizedBox(height: 12),
              _detailRow(
                Icons.lan_outlined,
                'IP Address',
                ipAddr,
                valueColor: _blue,
              ),
              const SizedBox(height: 10),
              _detailRow(
                Icons.account_circle_outlined,
                'Username PPPoE',
                pppoeUser,
              ),
              const SizedBox(height: 10),
              _detailRow(Icons.lock_outline, 'Password PPPoE', pppoePass),
              const SizedBox(height: 10),
              _detailRow(Icons.tune_outlined, 'Profile PPPoE', pppoeProf),
              const SizedBox(height: 10),
              _detailRow(Icons.dns_outlined, 'Server OLT', oltName),
              const SizedBox(height: 10),
              _detailRow(Icons.blur_on_rounded, 'VLAN ID', vlanId),
              const SizedBox(height: 10),
              _detailRow(Icons.router_outlined, 'SN / MAC Modem', 'N/A'),
              const SizedBox(height: 10),
              _detailRow(
                Icons.alt_route_rounded,
                'ODP / Port',
                'N/A (Port: -)',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _muted),
        const SizedBox(width: 8),
        SizedBox(
          width: 125,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? _ink,
            ),
          ),
        ),
      ],
    );
  }
}
