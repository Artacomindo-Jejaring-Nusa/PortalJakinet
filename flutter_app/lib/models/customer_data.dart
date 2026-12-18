import 'pelanggan.dart';
import 'langganan.dart';
import 'invoice.dart';
import 'technician_ticket.dart';

class CustomerData {
  final Pelanggan pelanggan;
  final Langganan? langganan;
  final List<Invoice> invoices;
  final List<TechnicianTicket> tickets;

  CustomerData({
    required this.pelanggan,
    this.langganan,
    required this.invoices,
    this.tickets = const [],
  });

  factory CustomerData.fromJson(Map<String, dynamic> json) {
    var invoicesList = <Invoice>[];
    if (json['invoices'] != null) {
      invoicesList = (json['invoices'] as List)
          .map((i) => Invoice.fromJson(i))
          .toList();
    }
    var ticketsList = <TechnicianTicket>[];
    if (json['tickets'] != null && json['tickets'] is List) {
      ticketsList = (json['tickets'] as List)
          .whereType<Map<String, dynamic>>()
          .map((t) => TechnicianTicket.fromJson(t))
          .toList();
    }
    return CustomerData(
      pelanggan: Pelanggan.fromJson(json['pelanggan'] ?? {}),
      langganan: json['langganan'] != null
          ? Langganan.fromJson(json['langganan'])
          : null,
      invoices: invoicesList,
      tickets: ticketsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pelanggan': pelanggan.toJson(),
      'langganan': langganan?.toJson(),
      'invoices': invoices.map((i) => i.toJson()).toList(),
      'tickets': tickets.map((t) => t.toJson()).toList(),
    };
  }
}
