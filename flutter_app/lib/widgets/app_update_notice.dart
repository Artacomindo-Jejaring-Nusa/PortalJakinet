import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_update_service.dart';
import 'portal_panel.dart';

class UpdateHost extends StatefulWidget {
  static void check(BuildContext context) {
    final host = context.findAncestorStateOfType<_UpdateHostState>();
    if (host != null && host.widget.signedIn) host.refresh();
  }

  final Widget child;
  final bool signedIn;
  final Stream<void> announcements;
  final Future<AppUpdate?> Function() load;
  const UpdateHost({
    super.key,
    required this.child,
    required this.signedIn,
    required this.announcements,
    this.load = AppUpdateService.load,
  });
  @override
  State<UpdateHost> createState() => _UpdateHostState();
}

class _UpdateHostState extends State<UpdateHost> with WidgetsBindingObserver {
  StreamSubscription<void>? subscription;
  Timer? timer;
  AppUpdate? update;
  int request = 0;
  bool foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.signedIn) start();
  }

  @override
  void didUpdateWidget(UpdateHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.signedIn != oldWidget.signedIn ||
        widget.announcements != oldWidget.announcements) {
      stop();
      if (widget.signedIn) start();
    }
  }

  void start() {
    subscription = widget.announcements.listen((_) => refresh());
    timer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (foreground) refresh();
    });
    refresh();
  }

  void stop() {
    request++;
    subscription?.cancel();
    timer?.cancel();
    update = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground && widget.signedIn) refresh();
  }

  Future<void> refresh() async {
    final check = ++request;
    try {
      final result = await widget.load();
      if (!mounted || check != request) return;
      if (result?.blocking == true) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
      setState(() => update = result);
    } on Exception {
      // Keep the last confirmed settings when the server is unreachable.
    }
  }

  @override
  void dispose() {
    stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = update;
    final blocked = info?.blocking == true;
    return Provider<AppUpdate?>.value(
      value: info,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: blocked,
            child: ExcludeSemantics(excluding: blocked, child: widget.child),
          ),
          if (info != null && blocked) ...[
            const ModalBarrier(dismissible: false, color: Color(0xaa13213d)),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _UpdateCard(info: info, onRefresh: refresh),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AppUpdateNotice extends StatelessWidget {
  const AppUpdateNotice({super.key});
  @override
  Widget build(BuildContext context) {
    final info = context.watch<AppUpdate?>();
    if (info == null || info.blocking) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _UpdateCard(info: info),
    );
  }
}

class _UpdateCard extends StatefulWidget {
  final AppUpdate info;
  final Future<void> Function()? onRefresh;
  const _UpdateCard({required this.info, this.onRefresh});
  @override
  State<_UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<_UpdateCard> {
  bool failed = false, busy = false;
  @override
  void didUpdateWidget(_UpdateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.info.store != widget.info.store) failed = false;
  }

  Future<void> open() async {
    setState(() => busy = true);
    var opened = false;
    try {
      opened = await launchUrl(
        widget.info.store!,
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      opened = false;
    }
    if (mounted) {
      setState(() {
        failed = !opened;
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final primary = Theme.of(context).colorScheme.primary;
    return PortalPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: primary.withValues(alpha: .09),
                child: Icon(Icons.system_update_rounded, color: primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.blocking
                          ? 'Pembaruan wajib'
                          : 'Versi ${info.latest} tersedia',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      info.title,
                      style: portalHeading.copyWith(fontSize: 17),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            info.message,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: portalInk,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Terpasang ${info.installed}  \u2192  Terbaru ${info.latest}',
            style: const TextStyle(color: portalMuted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          if (info.store != null)
            FilledButton.icon(
              style: portalButton(context),
              onPressed: busy ? null : open,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(
                'Perbarui di ${info.storeName}',
                textAlign: TextAlign.center,
              ),
            ),
          if (failed || info.store == null)
            Text(
              'Buka ${info.storeName} dan cari Portal Ajnusa untuk memperbarui aplikasi.',
              style: const TextStyle(color: portalMuted, height: 1.4),
            ),
          if (widget.onRefresh != null)
            TextButton(
              onPressed: widget.onRefresh,
              child: const Text('Periksa kembali'),
            ),
        ],
      ),
    );
  }
}
