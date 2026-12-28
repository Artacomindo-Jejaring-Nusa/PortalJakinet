import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../models/technician_user.dart';

import '../models/technician_ticket.dart';
import '../services/api_service.dart';
import '../services/fcm_service.dart';

class TechnicianProvider with ChangeNotifier {
  final ApiService _apiService;

  TechnicianUser? _technicianUser;

  List<TechnicianTicket> _tickets = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMoreTickets = true;
  int _ticketPage = 0;
  bool _isInitialized = false;
  String _statusFilter = 'Semua';

  TechnicianUser? get technicianUser => _technicianUser;

  List<TechnicianTicket> get tickets => _tickets;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreTickets => _hasMoreTickets;
  bool get isInitialized => _isInitialized;
  String get statusFilter => _statusFilter;

  TechnicianProvider({ApiService? api}) : _apiService = api ?? ApiService() {
    _init();

    // Listen for FCM notifications to automatically auto-refresh technician tasks
    FCMService().onMessageReceived = () {
      refreshData(showLoading: false);
    };
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final role = prefs.getString('session_role');
      final identifier = prefs.getString('session_identifier');

      if (role == 'technician' && identifier != null && identifier.isNotEmpty) {
        final user = await _apiService.verifyTechnicianUser(identifier);
        if (user != null) {
          _technicianUser = user;
          await refreshData(showLoading: false);
        }
      }
    } catch (e) {
      // Ignore
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  void setTechnicianUser(TechnicianUser user) {
    _request++;
    _tickets = [];
    _ticketPage = 0;
    _hasMoreTickets = true;
    _isLoadingMore = false;
    error = null;
    _statusFilter = 'Semua';
    _technicianUser = user;
    _isInitialized = true;
    refreshData();
  }

  void setStatusFilter(String filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  int _request = 0;
  String? error;
  bool _saving = false;

  Future<void> refreshData({bool showLoading = true}) async {
    final user = _technicianUser;
    if (user == null) return;
    final request = ++_request;
    if (showLoading) {
      _isLoading = true;
      notifyListeners();
    }
    try {
      final result = await _apiService.getTechnicianTicketPage(user.id);
      if (request != _request) return;
      _tickets = result.tickets;
      _ticketPage = result.page;
      _hasMoreTickets = result.hasMore;
      error = null;
    } catch (_) {
      if (request == _request) {
        error = 'Gagal memuat tiket. Tarik layar untuk mencoba lagi.';
      }
    } finally {
      if (request == _request) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreTickets() async {
    final user = _technicianUser;
    if (user == null || _isLoading || _isLoadingMore || !_hasMoreTickets) {
      return;
    }
    final request = _request;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final result = await _apiService.getTechnicianTicketPage(
        user.id,
        page: _ticketPage + 1,
      );
      if (request != _request || user != _technicianUser) return;
      final existing = _tickets.map((ticket) => ticket.id).toSet();
      _tickets = [
        ..._tickets,
        ...result.tickets.where((ticket) => existing.add(ticket.id)),
      ];
      _ticketPage = result.page;
      _hasMoreTickets = result.hasMore;
      error = null;
    } catch (_) {
      if (request == _request) {
        error = 'Tiket berikutnya gagal dimuat. Gulir lagi untuk mencoba.';
      }
    } finally {
      if (request == _request) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<List<TechnicianTicketAction>> work(int id) =>
      _apiService.getTicketWork(id);

  Future<bool> updateTicketStatus(int id, Map<String, String> fields) async {
    final user = _technicianUser;
    final ticket = _tickets.where((t) => t.id == id).firstOrNull;
    if (user == null || ticket == null || ticket.finished || _saving) {
      return false;
    }
    _saving = true;
    try {
      if (!await _apiService.updateTicketStatus(id, fields) ||
          user != _technicianUser) {
        return false;
      }
      _tickets = [
        for (final t in _tickets)
          if (t.id == id) t.copyWith(status: fields['status']) else t,
      ];
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    } finally {
      _saving = false;
      if (user == _technicianUser) await refreshData(showLoading: false);
    }
  }

  int get activeTicketCount => _tickets.where((t) => !t.finished).length;
  List<TechnicianTicket> get filteredTickets => _tickets
      .where(
        (t) => switch (_statusFilter) {
          'Aktif' => t.active,
          'Tertunda' => t.paused,
          'Selesai' => t.finished,
          _ => true,
        },
      )
      .toList();

  void clear() {
    _request++;
    _technicianUser = null;
    _tickets = [];
    _ticketPage = 0;
    _hasMoreTickets = true;
    _isLoadingMore = false;
    error = null;
    _isLoading = false;
    _statusFilter = 'Semua';
    notifyListeners();
  }
}
