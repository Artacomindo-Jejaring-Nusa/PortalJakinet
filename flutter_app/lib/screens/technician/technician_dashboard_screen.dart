import '../../widgets/app_update_notice.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/technician_provider.dart';
import '../../widgets/portal_panel.dart';
import 'installation_tab.dart';
import 'tickets_tab.dart';
import 'technician_profile_tab.dart';

const _red = Color(0xffce303b);
const _navy = Color(0xff192940);

class TechnicianDashboardScreen extends StatefulWidget {
  const TechnicianDashboardScreen({super.key});
  @override
  State<TechnicianDashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends State<TechnicianDashboardScreen> {
  int tab = 1;
  bool searching = false;
  void select(int index, [String filter = 'Semua']) {
    if (!mounted) return;
    if (index == 2) context.read<TechnicianProvider>().setStatusFilter(filter);
    setState(() {
      tab = index;
      searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TechnicianProvider>();
    final name = provider.technicianUser?.name.trim() ?? '';
    final initials = name
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s.characters.first)
        .join()
        .toUpperCase();
    final theme = Theme.of(context);
    const labels = ['Instalasi', 'Beranda', 'Tiket'];
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(primary: _red),
        scaffoldBackgroundColor: portalBackground,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: portalInk,
          centerTitle: false,
          toolbarHeight: 66,
          scrolledUnderElevation: 0,
          titleTextStyle: theme.textTheme.titleLarge?.copyWith(
            color: portalInk,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _red,
            side: const BorderSide(color: _red),
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            actions: tab == 2
                ? [
                    IconButton(
                      tooltip: searching ? 'Tutup pencarian' : 'Cari tiket',
                      icon: Icon(searching ? Icons.close : Icons.search),
                      onPressed: () => setState(() => searching = !searching),
                    ),
                  ]
                : null,
            titleSpacing: 20,
            title: tab == 1
                ? Row(
                    children: [
                      Image.asset(
                        'assets/images/icons/artacom.png',
                        width: 86,
                        height: 44,
                        fit: BoxFit.contain,
                      ),
                      const Spacer(),
                      const Flexible(
                        flex: 4,
                        child: Text(
                          'Teknisi lapangan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                        ),
                      ),
                      const SizedBox(width: 14),
                      IconButton(
                        tooltip: 'Profil teknisi',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              appBar: AppBar(
                                title: const Text('Profil teknisi'),
                              ),
                              body: const SafeArea(
                                child: TechnicianProfileTab(),
                              ),
                            ),
                          ),
                        ),
                        icon: CircleAvatar(
                          radius: 23,
                          backgroundColor: _navy,
                          child: Text(
                            initials.isEmpty ? 'T' : initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(tab == 0 ? 'Jadwal instalasi' : 'Tiket gangguan'),
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (tab != 0 && provider.isLoading)
                  const LinearProgressIndicator(minHeight: 2),
                if (tab != 0 && provider.error != null)
                  TextButton.icon(
                    onPressed: () => provider.refreshData(),
                    icon: const Icon(Icons.refresh),
                    label: Text(provider.error!),
                  ),
                Expanded(
                  child: IndexedStack(
                    index: tab,
                    children: [
                      const InstallationTab(),
                      _Home(name: name, select: select),
                      TicketsTab(onSelect: select, searching: searching),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Material(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  for (int i = 0; i < 3; i++)
                    Expanded(
                      child: Semantics(
                        selected: tab == i,
                        button: true,
                        child: InkWell(
                          onTap: () => select(i),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: 43,
                                child: OverflowBox(
                                  maxHeight: 58,
                                  child: Transform.translate(
                                    offset: Offset(0, i == 1 ? -8 : 0),
                                    child: Container(
                                      width: i == 1 ? 58 : 46,
                                      height: i == 1 ? 58 : 32,
                                      decoration: BoxDecoration(
                                        color: i == 1
                                            ? _red
                                            : tab == i
                                            ? const Color(0xffffeaea)
                                            : null,
                                        borderRadius: BorderRadius.circular(30),
                                        border: i == 1
                                            ? Border.all(
                                                color: Colors.white,
                                                width: 4,
                                              )
                                            : null,
                                      ),
                                      child: Icon(
                                        [
                                          Icons.wifi,
                                          Icons.home_outlined,
                                          Icons.confirmation_number_outlined,
                                        ][i],
                                        color: i == 1
                                            ? Colors.white
                                            : tab == i
                                            ? _red
                                            : portalMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                labels[i],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tab == i ? _red : portalMuted,
                                  fontWeight: tab == i
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  final String name;
  final void Function(int, [String]) select;
  const _Home({required this.name, required this.select});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TechnicianProvider>();
    final now = DateTime.now();
    final active = provider.tickets.where((t) => !t.finished).toList();
    final done = provider.tickets
        .where(
          (t) =>
              t.completed &&
              DateUtils.isSameDay(
                DateTime.tryParse(t.resolvedAt ?? '')?.toLocal(),
                now,
              ),
        )
        .length;
    final count = active.length + done;
    Widget stat(String label, String number, VoidCallback tap) => Expanded(
      child: InkWell(
        onTap: tap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              number,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 25,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
    return RefreshIndicator(
      onRefresh: () {
        UpdateHost.check(context);
        return provider.refreshData();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Halo, ${name.isEmpty ? "Teknisi" : name.split(" ").first}!',
            style: portalHeading.copyWith(fontSize: 26),
          ),
          const SizedBox(height: 5),
          Text(
            DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now),
            style: const TextStyle(color: portalMuted),
          ),
          const SizedBox(height: 20),
          const AppUpdateNotice(),
          Material(
            color: _navy,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tugas hari ini',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '$done dari $count selesai',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: count == 0 ? 0 : done / count,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    backgroundColor: const Color(0xff40516a),
                    color: const Color(0xffff635e),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      stat('Instalasi', '-', () => select(0)),
                      stat(
                        'Tiket aktif',
                        active.length.toString().padLeft(2, '0'),
                        () => select(2),
                      ),
                      stat(
                        'Selesai',
                        done.toString().padLeft(2, '0'),
                        () => select(2, 'Selesai'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          const Text('Perlu ditangani', style: portalHeading),
          const SizedBox(height: 16),
          if (active.isEmpty && !provider.isLoading && provider.error == null)
            const PortalPanel(
              child: Text('Tidak ada tiket yang perlu ditangani.'),
            ),
          for (final ticket in active.take(4))
            TechTicketCard(ticket: ticket, expanded: true, onSelect: select),
          if (active.length > 4)
            TextButton(
              onPressed: () => select(2),
              child: const Text('Semua tiket'),
            ),
        ],
      ),
    );
  }
}
