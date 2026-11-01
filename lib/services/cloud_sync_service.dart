// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'normalized_data_projector.dart';

class CloudSyncService extends ChangeNotifier {
  CloudSyncService._();

  static final CloudSyncService _instance = CloudSyncService._();

  factory CloudSyncService() => _instance;

  Timer? _debounce;
  Future<void>? _inFlight;
  AppUser? _inFlightUser;
  DateTime? _lastSyncAt;
  String? _lastError;
  DateTime? _rateLimitedUntil;

  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastError => _lastError;
  bool get isSyncing => _inFlight != null;

  void scheduleSync() {
    if (!AuthService().isAuthenticated || AuthService().isOfflineSession) {
      return;
    }
    if (_rateLimitedUntil != null &&
        DateTime.now().isBefore(_rateLimitedUntil!)) {
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 5), () {
      unawaited(syncNow().catchError((Object _) {}));
    });
  }

  Future<void> syncNow() {
    final running = _inFlight;
    if (running != null) {
      if (identical(_inFlightUser, AuthService().user)) return running;
      // A new login must not join an upload belonging to the previous session.
      return running.catchError((Object _) {}).then((_) => syncNow());
    }
    late final Future<void> future;
    _inFlightUser = AuthService().user;
    future = _syncNowInternal().whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
        notifyListeners();
      }
    });
    _inFlight = future;
    notifyListeners();
    return future;
  }

  Future<void> _syncNowInternal() async {
    final auth = AuthService();
    final user = auth.user;
    if (user == null || auth.isOfflineSession) return;

    if (_rateLimitedUntil != null &&
        DateTime.now().isBefore(_rateLimitedUntil!)) {
      final secondsLeft =
          _rateLimitedUntil!.difference(DateTime.now()).inSeconds;
      _lastError =
          'Servidor ocupado. Aguardando liberação em ${secondsLeft}s...';
      notifyListeners();
      return;
    }

    try {
      final applied = await NormalizedDataProjector().sync();
      if (!applied) {
        scheduleSync();
        return;
      }
      _rateLimitedUntil = null;
      _lastSyncAt = DateTime.now();
      _lastError = null;
      notifyListeners();
    } catch (error) {
      final str = error.toString().toLowerCase();
      if (str.contains('429') || str.contains('rate_limit')) {
        _rateLimitedUntil = DateTime.now().add(const Duration(seconds: 45));
        _lastError =
            'Limite de requisições atingido. Aguardando 45s para tentar novamente.';
      } else {
        _lastError = error.toString();
      }
      notifyListeners();
      rethrow;
    }
  }
}
