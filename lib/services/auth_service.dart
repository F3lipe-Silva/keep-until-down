import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';

import 'app_data_service.dart';
import 'appwrite_service.dart';
import 'auth_error.dart';
import 'cloud_sync_service.dart';
import 'local_storage_service.dart';

class AppUser {
  final String id;
  final String email;
  final String name;

  const AppUser({required this.id, required this.email, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name};

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    email: (json['email'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
  );
}

class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService _instance = AuthService._();

  factory AuthService() => _instance;

  final Account _account = Account(AppwriteService.client);
  AppUser? _user;
  bool _initialized = false;
  bool _offlineSession = false;

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isOfflineSession => _offlineSession;

  Future<void> initialize() async {
    if (_initialized) return;
    final local = LocalStorageService();
    await local.initialize();

    final cached = local.cachedUser;
    if (cached != null) {
      try {
        _user = AppUser.fromJson(cached);
        _offlineSession = true;
        await local.switchToUser(_user!.id, mergeDirtyGuest: false);
      } catch (_) {
        _user = null;
      }
    }

    try {
      final remoteUser = await _account.get().timeout(
        const Duration(seconds: 2),
      );
      _user = AppUser(
        id: remoteUser.$id,
        email: remoteUser.email,
        name: remoteUser.name,
      );
      _offlineSession = false;
      final prevScope = local.activeScope;
      await local.setCachedUser(_user!.toJson());
      await local.switchToUser(
        _user!.id,
        previousScope: prevScope,
        mergeDirtyGuest: true,
        mergeLocalData: true,
      );
    } on AppwriteException catch (error) {
      if (error.code == 401) {
        _user = null;
        _offlineSession = false;
        await local.clearCachedUser();
        await local.switchToGuest();
      }
    } on TimeoutException {
      // Keep the cached user scope usable while offline.
    } catch (_) {
      // Network/DNS failures keep the cached user scope usable offline.
    }

    _initialized = true;
    notifyListeners();
  }

  Future<bool> refreshSession({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final local = LocalStorageService();
    await local.initialize();

    try {
      final remoteUser = await _account.get().timeout(timeout);
      _user = AppUser(
        id: remoteUser.$id,
        email: remoteUser.email,
        name: remoteUser.name,
      );
      _offlineSession = false;
      final prevScope = local.activeScope;
      await local.setCachedUser(_user!.toJson());
      await local.switchToUser(
        _user!.id,
        previousScope: prevScope,
        mergeDirtyGuest: true,
        mergeLocalData: true,
      );
      notifyListeners();
      return true;
    } on AppwriteException catch (error) {
      if (error.code == 401) {
        _user = null;
        _offlineSession = false;
        await local.clearCachedUser();
        await local.switchToGuest();
        notifyListeners();
      } else if (_user != null) {
        _offlineSession = true;
        notifyListeners();
      }
      return false;
    } on TimeoutException {
      if (_user != null) {
        _offlineSession = true;
        notifyListeners();
      }
      return false;
    } catch (_) {
      if (_user != null) {
        _offlineSession = true;
        notifyListeners();
      }
      return false;
    }
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    await _account.createEmailPasswordSession(email: email, password: password);
    final remoteUser = await _account.get().catchError((Object error) {
      if (error is! AppwriteException) throw error;
      throw AppwriteException(
        'O servidor aceitou o login, mas não foi possível recuperar a sessão. '
            '${friendlyAuthError(error)}',
        error.code,
        'account_session_unavailable',
      );
    });
    final user = AppUser(
      id: remoteUser.$id,
      email: remoteUser.email,
      name: remoteUser.name,
    );

    final local = LocalStorageService();
    final prevScope = local.activeScope;
    await local.setCachedUser(user.toJson());
    await local.switchToUser(
      user.id,
      previousScope: prevScope,
      mergeDirtyGuest: true,
      mergeLocalData: true,
    );
    _user = user;
    _offlineSession = false;
    notifyListeners();
    await AppDataService.reloadAll();
    unawaited(CloudSyncService().syncNow().catchError((Object _) {}));
    return user;
  }

  Future<AppUser> register({
    required String email,
    required String password,
    String? name,
  }) async {
    await _account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: name?.trim().isEmpty == true ? null : name?.trim(),
    );
    try {
      return await login(email: email, password: password);
    } on AppwriteException catch (error) {
      throw AppwriteException(
        'Conta criada, mas a entrada automática falhou. '
            'Use Entrar na conta para tentar novamente. ${friendlyAuthError(error)}',
        error.code,
        'account_registration_login_failed',
      );
    }
  }

  Future<void> logout() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (_) {
      // Offline or an expired session must still let the user return to guest
      // mode locally. The server session will expire on its own.
    }
    _user = null;
    _offlineSession = false;
    final local = LocalStorageService();
    await local.clearCachedUser();
    await local.switchToGuest();
    notifyListeners();
    await AppDataService.reloadAll();
  }
}
