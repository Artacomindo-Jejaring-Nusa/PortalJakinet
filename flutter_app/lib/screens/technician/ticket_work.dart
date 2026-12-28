import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/technician_provider.dart';
import '../../models/technician_ticket.dart';
import '../../widgets/portal_panel.dart';

enum WorkType { progress, pause, resume, close }

Map<String, String> workPayload(
  WorkType type,
  List<String> values, {
  bool vendor = false,
}) => switch (type) {
  WorkType.progress => {
    'status': 'in_progress',
    'action_description': values[0],
    'notes': '${values[1]}\nLangkah berikutnya: ${values[2]}',
  },
  WorkType.pause => {
    'status': vendor ? 'pending_vendor' : 'pending_customer',
    'action_description': 'Ditunda: ${values[0]}',
    'notes': 'Jadwal tindak lanjut: ${values[1]}\n${values[2]}',
  },
  WorkType.resume => {
    'status': 'in_progress',
    'action_description': 'Penanganan dilanjutkan',
    'notes': 'Dalam penanganan',
  },
  WorkType.close => {
    'status': 'closed',
    'summary_problem': values[0],
    'summary_action': values[1],
    'action_description': 'Tiket ditutup',
    'notes': 'Hasil pengujian: ${values[2]}',
  },
};

class TicketWorkForm extends StatefulWidget {
  final TechnicianTicket ticket;
  final WorkType type;
  const TicketWorkForm({super.key, required this.ticket, required this.type});
  @override
  State<TicketWorkForm> createState() => _FormState();
}

class _FormState extends State<TicketWorkForm> {
  final form = GlobalKey<FormState>();
  final inputs = List.generate(3, (_) => TextEditingController());
  bool vendor = false, saving = false;
  DateTime? followUp;
  static const labels = {
    WorkType.progress: [
      'Update progres',
      'Tahap penanganan',
      'Catatan progres',
      'Langkah berikutnya',
      'Progres akan masuk ke riwayat tiket.',
      'Simpan progres',
    ],
    WorkType.pause: [
      'Tunda tiket',
      'Alasan penundaan',
      'Jadwal tindak lanjut',
      'Catatan teknisi',
      'Tiket tetap terbuka untuk ditindaklanjuti.',
      'Simpan penundaan',
    ],
    WorkType.close: [
      'Tutup tiket',
      'Penyebab gangguan',
      'Tindakan perbaikan',
      'Hasil pengujian',
      'Tiket akan ditandai selesai.',
      'Konfirmasi tutup tiket',
    ],
  };
  @override
  void dispose() {
    for (final input in inputs) {
      input.dispose();
    }
    super.dispose();
  }

  Future<void> schedule() async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final day = await showDatePicker(
      context: context,
      firstDate: tomorrow,
      lastDate: DateTime(now.year + 5),
      initialDate: followUp != null && !followUp!.isBefore(tomorrow)
          ? followUp!
          : tomorrow,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(followUp ?? now),
    );
    if (time == null || !mounted) return;
    followUp = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!followUp!.isAfter(DateTime.now())) {
      followUp = null;
      inputs[1].clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih jam yang masih akan datang.')),
        );
      }
      return;
    }
    inputs[1].text = DateFormat(
      'd MMMM yyyy, HH:mm',
      'id_ID',
    ).format(followUp!);
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    final provider = context.read<TechnicianProvider>();
    final current = provider.tickets
        .where((t) => t.id == widget.ticket.id)
        .firstOrNull;
    if (current == null || current.status != widget.ticket.status) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status tiket berubah. Buka kembali detail tiket.'),
        ),
      );
      return;
    }
    setState(() => saving = true);
    final success = await provider.updateTicketStatus(
      widget.ticket.id,
      workPayload(widget.type, [
        ...inputs.map((c) => c.text.trim()),
      ], vendor: vendor),
    );
    if (!mounted) return;
    setState(() => saving = false);
    if (success) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Penyimpanan belum terkonfirmasi. Periksa riwayat sebelum mencoba lagi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = labels[widget.type]!;
    final pause = widget.type == WorkType.pause;
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(title: Text(fields.first)),
        body: SafeArea(
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                PortalPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.ticket.ticketNumber}  /  ${widget.ticket.customerName}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(widget.ticket.title, style: portalHeading),
                    ],
                  ),
                ),
                if (pause) ...[
                  const SizedBox(height: 18),
                  DropdownButtonFormField<bool>(
                    initialValue: false,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Menunggu'),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Pelanggan')),
                      DropdownMenuItem(value: true, child: Text('Vendor')),
                    ],
                    onChanged: saving
                        ? null
                        : (value) => vendor = value ?? false,
                  ),
                ],
                for (int i = 0; i < 3; i++) ...[
                  const SizedBox(height: 26),
                  Text(
                    fields[i + 1],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: portalInk,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: inputs[i],
                    enabled: !saving,
                    minLines: i == 0 || pause && i == 1 ? 1 : 2,
                    maxLines: 5,
                    readOnly: pause && i == 1,
                    onTap: pause && i == 1 ? schedule : null,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Isi ${fields[i + 1].toLowerCase()}'
                        : pause &&
                              i == 1 &&
                              followUp?.isAfter(DateTime.now()) != true
                        ? 'Pilih tanggal mulai besok dan jam tindak lanjut'
                        : null,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xffcdd9ef)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      suffixIcon: pause && i == 1
                          ? const Icon(Icons.calendar_today_outlined)
                          : null,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                Text(
                  fields[4],
                  style: const TextStyle(color: portalMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: FilledButton(
              style: portalButton(context),
              onPressed: saving ? null : save,
              child: Text(saving ? 'Menyimpan...' : fields.last),
            ),
          ),
        ),
      ),
    );
  }
}

class WorkComplete extends StatelessWidget {
  final TechnicianTicket ticket;
  const WorkComplete({super.key, required this.ticket});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tiket selesai')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 42, 20, 20),
        children: [
          PortalPanel(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 38),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: Color(0xffd9f9eb),
                  child: Icon(Icons.check, color: Color(0xff087559), size: 32),
                ),
                const SizedBox(height: 22),
                const Text('Tiket ditutup', style: portalHeading),
                const SizedBox(height: 12),
                Text(
                  '${ticket.ticketNumber}  /  ${ticket.customerName}',
                  textAlign: TextAlign.center,
                ),
                const Divider(height: 58),
                Text(
                  ticket.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Hasil penanganan tersimpan.',
                  style: TextStyle(color: portalMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              style: portalButton(context),
              onPressed: () => Navigator.pop(context, 1),
              child: const Text('Kembali ke beranda'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, 2),
              child: const Text('Daftar tiket'),
            ),
          ],
        ),
      ),
    ),
  );
}
