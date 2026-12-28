import '../widgets/portal_panel.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';

class ReportScreen extends StatefulWidget {
  final String address;
  const ReportScreen({super.key, required this.address});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final form = GlobalKey<FormState>();
  final description = TextEditingController();
  String issue = 'Internet terputus';
  bool sending = false;
  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  void send() {
    if (sending || !form.currentState!.validate()) return;
    final chat = context.read<ChatProvider>();
    if (!chat.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chat belum tersambung. Coba lagi setelah koneksi pulih.',
          ),
        ),
      );
      return;
    }
    sending = true;
    chat.sendMessage(
      'Laporan gangguan: $issue\nLokasi pemasangan: ${widget.address}\nKeluhan: ${description.text.trim()}',
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fb),
      appBar: AppBar(
        toolbarHeight: 68,
        centerTitle: false,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        title: Text(
          'Lapor gangguan',
          style: portalHeading.copyWith(fontSize: 22),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                margin: EdgeInsets.zero,
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: issue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Jenis gangguan',
                        ),
                        items: [
                          for (final title in [
                            'Internet terputus',
                            'Koneksi lambat',
                            'Wi-Fi tidak stabil',
                            'Tidak ada sinyal',
                            'Lainnya',
                          ])
                            DropdownMenuItem(value: title, child: Text(title)),
                        ],
                        onChanged: (value) =>
                            setState(() => issue = value ?? issue),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Lokasi pemasangan',
                        style: TextStyle(color: Color(0xff566782)),
                      ),
                      Text(
                        widget.address,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: description,
                        minLines: 4,
                        maxLines: 8,
                        decoration: const InputDecoration(
                          labelText: 'Keluhan',
                          alignLabelWithHint: true,
                          hintText:
                              'Ceritakan kendala dan kapan mulai terjadi.',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Isi keluhan terlebih dahulu'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Laporan dikirim melalui chat CS. Tiket akan muncul di menu Tiket setelah dibuat oleh petugas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xff566782)),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: portalButton(context),
                onPressed: send,
                child: const Text('Kirim laporan ke CS'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
