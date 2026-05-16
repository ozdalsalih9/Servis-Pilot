import 'package:flutter/material.dart';
import 'package:servispilot_mobile/features/auth/presentation/auth_controller.dart';

class SessionReadyScreen extends StatelessWidget {
  const SessionReadyScreen({
    required this.controller,
    required this.serverUrl,
    required this.onChangeServer,
    super.key,
  });

  final AuthController controller;
  final String serverUrl;
  final Future<void> Function() onChangeServer;

  @override
  Widget build(BuildContext context) {
    final user = controller.session?.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Oturum hazir'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF115E59)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.fullName ?? 'Kullanici',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    user?.email ?? '-',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Rol: ${user?.role ?? '-'}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Faz 1 durumu',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Sunucu secildi'),
                    const Text('Login tamamlandi'),
                    const Text('Token secure storage icinde tutuluyor'),
                    const Text('Refresh token akisi interceptor ile hazir'),
                    const SizedBox(height: 16),
                    Text(
                      'Aktif sunucu: $serverUrl',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                controller.logout();
              },
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              child: const Text('Logout'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                onChangeServer();
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              child: const Text('Server ayarini degistir'),
            ),
          ],
        ),
      ),
    );
  }
}
