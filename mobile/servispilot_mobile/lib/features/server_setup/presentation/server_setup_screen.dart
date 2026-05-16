import 'package:flutter/material.dart';
import 'package:servispilot_mobile/features/server_setup/presentation/server_setup_controller.dart';

class ServerSetupScreen extends StatefulWidget {
  const ServerSetupScreen({
    required this.controller,
    required this.onSaved,
    super.key,
  });

  final ServerSetupController controller;
  final Future<void> Function() onSaved;

  @override
  State<ServerSetupScreen> createState() => _ServerSetupScreenState();
}

class _ServerSetupScreenState extends State<ServerSetupScreen> {
  late final TextEditingController _serverController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _serverController =
        TextEditingController(text: widget.controller.seedValue());
  }

  @override
  void dispose() {
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final saved = await widget.controller.saveServerUrl(_serverController.text);
    if (saved) {
      await widget.onSaved();
    }
  }

  Future<void> _testConnection() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await widget.controller.testConnection(_serverController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF111827), Color(0xFF1D4ED8), Color(0xFFF59E0B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: AnimatedBuilder(
                  animation: widget.controller,
                  builder: (context, _) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sunucu kurulumu',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Ilk olarak ServisPilot backend adresini kaydet. Bu faz bitmeden diger ekrana gecilmeyecek.',
                              ),
                              const SizedBox(height: 24),
                              TextFormField(
                                controller: _serverController,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Server URL',
                                  hintText: 'https://servispilot.local',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Server URL zorunlu.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Ornek: https://servispilot.local veya http://10.0.2.2:8080',
                                style: TextStyle(color: Colors.black54),
                              ),
                              if (widget.controller.errorMessage != null) ...[
                                const SizedBox(height: 16),
                                Text(
                                  widget.controller.errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              if (widget.controller.successMessage != null) ...[
                                const SizedBox(height: 16),
                                Text(
                                  widget.controller.successMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFF047857),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: widget.controller.isBusy
                                          ? null
                                          : () {
                                              _testConnection();
                                            },
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 18,
                                        ),
                                      ),
                                      child: const Text('Baglantiyi test et'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: widget.controller.isBusy
                                          ? null
                                          : () {
                                              _save();
                                            },
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 18,
                                        ),
                                      ),
                                      child: widget.controller.isBusy
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text('Kaydet ve devam et'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
