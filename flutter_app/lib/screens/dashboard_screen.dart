import '../widgets/app_update_notice.dart';
import 'report_screen.dart';
import '../models/invoice.dart';
import 'payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/customer_provider.dart';
import '../providers/chat_provider.dart';
import 'home_tab.dart';
import 'history_tab.dart';
import 'ticket_tab.dart';
import 'pesan_tab.dart';
import 'settings_tab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final GlobalKey<HomeTabState> _homeKey = GlobalKey<HomeTabState>();

  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabs = [
      HomeTab(key: _homeKey, onTab: _switchTab, onPay: _pay, onReport: _report),
      HistoryTab(
        onPay: _pay,
        onTab: _switchTab,
        onGuide: () => _homeKey.currentState?.paymentGuide(),
      ),
      TicketTab(
        onReport: _report,
        onHome: () => _switchTab(0),
        onGoToChat: () => _switchTab(3),
      ),
      const PesanTab(),
      SettingsTab(onGuide: _guide),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initChatIfPossible();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Saat aplikasi dibuka kembali dari background/keluar, otomatis sinkronkan ulang pesan & reconnect socket
      _initChatIfPossible(forceRefresh: true);
      _checkPayment();
    }
  }

  void _initChatIfPossible({bool forceRefresh = false}) {
    final custProvider = context.read<CustomerProvider>();
    final chatProvider = context.read<ChatProvider>();
    if (custProvider.customerData != null) {
      final p = custProvider.customerData!.pelanggan;
      if (forceRefresh) {
        chatProvider.fetchHistory(silent: true);
      }
      chatProvider.initChat(
        pelangganId: p.id,
        brand: custProvider.isJelantik ? 'Jelantik' : 'Jakinet',
        name: p.nama.isNotEmpty ? p.nama : 'Pelanggan',
      );
    }
  }

  Future<void> _report() async {
    final customer = context.read<CustomerProvider>().customerData?.pelanggan;
    if (customer == null) return;
    final address = customer.alamat2.isNotEmpty
        ? customer.alamat2
        : customer.alamat;
    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReportScreen(address: address.isEmpty ? '-' : address),
      ),
    );
    if (mounted && sent == true) _switchTab(3);
  }

  Invoice? _pending;
  bool _launching = false;
  Future<void> _pay(Invoice invoice) async {
    if (_launching || invoice.checkout == null) return;
    _launching = true;
    _pending = invoice;
    final opened = await openExternal(context, invoice.checkout!);
    if (!opened) _pending = null;
    _launching = false;
  }

  Future<void> _checkPayment() async {
    final previous = _pending;
    if (previous == null) return;
    _pending = null;
    final provider = context.read<CustomerProvider>();
    await provider.refresh(showLoading: false);
    if (!mounted || _pending != null) return;
    for (final invoice in provider.activeInvoices) {
      if (invoice.id == previous.id &&
          invoice.invoiceNumber == previous.invoiceNumber &&
          invoice.isPaid) {
        await showReceipt(
          context,
          provider,
          invoice,
          _switchTab,
          success: true,
        );
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Pembayaran belum terkonfirmasi. Periksa kembali di Riwayat.',
        ),
      ),
    );
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
    context.read<ChatProvider>().setChatTabActive(index == 3);
  }

  void _guide() {
    _switchTab(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _homeKey.currentState?.showTutorial();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerProvider>();
    final themeColor = Theme.of(context).colorScheme.primary;
    const titles = [
      'Portal Ajnusa',
      'Riwayat transaksi',
      'Tiket gangguan',
      'Pesan',
      'Akun saya',
    ];
    return Scaffold(
      backgroundColor: _currentIndex == 3
          ? Colors.white
          : const Color(0xfff5f7fb),
      appBar: _currentIndex == 3
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              scrolledUnderElevation: 0,
              centerTitle: false,
              toolbarHeight: 68,
              titleSpacing: 20,
              title: Row(
                children: [
                  if (_currentIndex == 0) ...[
                    Image.asset(
                      provider.brandLogo,
                      height: 42,
                      width: provider.isJelantik ? 48 : 86,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      titles[_currentIndex],
                      style: TextStyle(
                        fontSize: _currentIndex == 0 ? 16 : 22,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xff142445),
                      ),
                    ),
                  ),
                ],
              ),
              actions: _currentIndex == 0
                  ? [
                      IconButton.filledTonal(
                        tooltip: 'Hubungi CS',
                        style: IconButton.styleFrom(
                          backgroundColor: themeColor.withValues(alpha: .09),
                          foregroundColor: themeColor,
                        ),
                        onPressed: () => _switchTab(3),
                        icon: const Icon(Icons.headset_mic_outlined),
                      ),
                      const SizedBox(width: 12),
                    ]
                  : null,
            ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            RefreshIndicator(
              onRefresh: () {
                UpdateHost.check(context);
                return provider.refresh();
              },
              child: _tabs[0],
            ),
            RefreshIndicator(onRefresh: provider.refresh, child: _tabs[1]),
            RefreshIndicator(onRefresh: provider.refresh, child: _tabs[2]),
            _tabs[3], // PesanTab: state chat, input, scroll selalu terjaga
            RefreshIndicator(onRefresh: provider.refresh, child: _tabs[4]),
          ],
        ),
      ),
      bottomNavigationBar: PortalNavigation(
        index: _currentIndex,
        onTab: _switchTab,
        hasTickets: provider.activeTickets.isNotEmpty,
      ),
    );
  }
}

class PortalNavigation extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTab;
  final bool hasTickets;
  const PortalNavigation({
    super.key,
    required this.index,
    required this.onTab,
    required this.hasTickets,
  });
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    const labels = ['Beranda', 'Riwayat', 'Tiket', 'Pesan', 'Akun'];
    const icons = [
      Icons.home_outlined,
      Icons.history,
      Icons.confirmation_number_outlined,
      Icons.chat_bubble_outline,
      Icons.person_outline,
    ];
    return Material(
      color: Colors.white,
      shape: const Border(top: BorderSide(color: Color(0xffe3e9f2))),
      borderOnForeground: false,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final i in [1, 2, 0, 3, 4])
              Expanded(
                child: Semantics(
                  selected: index == i,
                  button: true,
                  child: InkWell(
                    onTap: () => onTab(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 42,
                            child: OverflowBox(
                              maxHeight: 58,
                              child: Transform.translate(
                                offset: Offset(0, i == 0 ? -8 : 0),
                                child: Container(
                                  width: i == 0 ? 58 : 46,
                                  height: i == 0 ? 58 : 34,
                                  decoration: BoxDecoration(
                                    color: i == 0
                                        ? color
                                        : index == i
                                        ? color.withValues(alpha: .09)
                                        : null,
                                    border: i == 0
                                        ? Border.all(
                                            color: Colors.white,
                                            width: 4,
                                          )
                                        : null,
                                    borderRadius: BorderRadius.circular(29),
                                  ),
                                  child: Center(
                                    child: Badge(
                                      isLabelVisible: i == 2 && hasTickets,
                                      backgroundColor: Colors.orange,
                                      child: Icon(
                                        icons[i],
                                        color: i == 0
                                            ? Colors.white
                                            : index == i
                                            ? color
                                            : const Color(0xff526686),
                                        size: i == 0 ? 27 : 22,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: i == index
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: index == i
                                  ? color
                                  : const Color(0xff526686),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
