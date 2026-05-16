import 'package:flutter/material.dart';
import 'package:servispilot_mobile/core/network/api_client.dart';
import 'package:servispilot_mobile/core/storage/server_config_store.dart';
import 'package:servispilot_mobile/core/storage/session_store.dart';
import 'package:servispilot_mobile/core/storage/work_orders_cache_store.dart';
import 'package:servispilot_mobile/core/theme/app_theme.dart';
import 'package:servispilot_mobile/features/auth/data/auth_repository.dart';
import 'package:servispilot_mobile/features/auth/presentation/auth_controller.dart';
import 'package:servispilot_mobile/features/auth/presentation/login_screen.dart';
import 'package:servispilot_mobile/features/server_setup/presentation/server_setup_controller.dart';
import 'package:servispilot_mobile/features/server_setup/presentation/server_setup_screen.dart';
import 'package:servispilot_mobile/features/work_orders/data/work_orders_repository.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_order_list_screen.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_orders_controller.dart';

class ServisPilotBootstrap extends StatefulWidget {
  const ServisPilotBootstrap({super.key});

  @override
  State<ServisPilotBootstrap> createState() => _ServisPilotBootstrapState();
}

class _ServisPilotBootstrapState extends State<ServisPilotBootstrap> {
  late final SessionStore _sessionStore;
  late final ServerConfigStore _serverConfigStore;
  late final ServerSetupController _serverSetupController;
  late final AuthController _authController;
  late final WorkOrdersController _workOrdersController;
  late final Future<void> _bootstrapFuture;

  @override
  void initState() {
    super.initState();
    _sessionStore = SessionStore();
    _serverConfigStore = ServerConfigStore();
    _serverSetupController = ServerSetupController(_serverConfigStore);

    late final AuthRepository authRepository;
    final apiClient = ApiClient(
      baseUrlProvider: () => _serverConfigStore.currentBaseUrl,
      accessTokenProvider: () => _authController.accessToken,
      refreshTokenProvider: () => _authController.refreshToken,
      refreshSession: (refreshToken) => authRepository.refresh(refreshToken),
      onSessionRefreshed: (session) =>
          _authController.acceptRefreshedSession(session),
      onUnauthorized: (reason) => _authController.handleUnauthorized(reason),
    );

    authRepository = AuthRepository(
      apiClient: apiClient,
      sessionStore: _sessionStore,
      serverConfigStore: _serverConfigStore,
    );
    _authController = AuthController(authRepository);
    final cacheStore = WorkOrdersCacheStore(
      () => _serverConfigStore.currentBaseUrl,
    );
    _workOrdersController = WorkOrdersController(
      WorkOrdersRepository(apiClient, cacheStore),
    );
    _bootstrapFuture = _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _serverSetupController.bootstrap();
    await _authController.bootstrap();
  }

  Future<void> _changeServer() async {
    await _serverSetupController.clear();
    await _authController.resetForServerChange();
    _workOrdersController.clearState();
  }

  Future<void> _afterServerSaved() async {
    await _authController.resetForServerChange();
    _workOrdersController.clearState();
  }

  @override
  void dispose() {
    _serverSetupController.dispose();
    _authController.dispose();
    _workOrdersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        return AnimatedBuilder(
          animation:
              Listenable.merge([_serverSetupController, _authController]),
          builder: (context, _) {
            return MaterialApp(
              title: 'ServisPilot Mobile',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              home: _buildHome(),
            );
          },
        );
      },
    );
  }

  Widget _buildHome() {
    if (!_serverSetupController.isInitialized ||
        !_authController.isInitialized) {
      return const _BootSplash();
    }

    if (!_serverSetupController.hasConfiguredServer) {
      return ServerSetupScreen(
        controller: _serverSetupController,
        onSaved: _afterServerSaved,
      );
    }

    if (!_authController.isAuthenticated) {
      return LoginScreen(
        controller: _authController,
        serverUrl: _serverSetupController.serverUrl!,
        onChangeServer: _changeServer,
      );
    }

    return WorkOrderListScreen(
      authController: _authController,
      controller: _workOrdersController,
      serverUrl: _serverSetupController.serverUrl!,
      onChangeServer: _changeServer,
    );
  }
}

class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF134E4A), Color(0xFFF59E0B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 20),
              Text(
                'ServisPilot hazirlaniyor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
