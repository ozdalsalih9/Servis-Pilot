import 'package:flutter/material.dart';
import 'package:servispilot_mobile/features/work_orders/models/catalog_models.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_orders_controller.dart';

class CreateWorkOrderScreen extends StatefulWidget {
  const CreateWorkOrderScreen({
    required this.controller,
    super.key,
  });

  final WorkOrdersController controller;

  @override
  State<CreateWorkOrderScreen> createState() => _CreateWorkOrderScreenState();
}

class _CreateWorkOrderScreenState extends State<CreateWorkOrderScreen> {
  static const _priorities = <String>['low', 'medium', 'high', 'critical'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _customerId;
  String? _locationId;
  String? _assetId;
  String _priority = 'medium';
  DateTime? _dueAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.loadCustomers();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni Is Emri')),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                const _FormIntro(),
                const SizedBox(height: 12),
                if (widget.controller.errorMessage != null) ...[
                  _MessageBanner(
                    message: widget.controller.errorMessage!,
                    isError: true,
                  ),
                  const SizedBox(height: 12),
                ],
                _SectionCard(
                  icon: Icons.apartment_outlined,
                  title: 'Musteri ve lokasyon',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey('customer.$_customerId'),
                        initialValue: _customerId,
                        decoration: const InputDecoration(
                          labelText: 'Musteri',
                          border: OutlineInputBorder(),
                        ),
                        items: widget.controller.customers
                            .map(
                              (customer) => DropdownMenuItem<String>(
                                value: customer.id,
                                child: Text(customer.companyName),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Musteri sec.' : null,
                        onChanged: widget.controller.isCatalogLoading ||
                                widget.controller.isDetailMutating
                            ? null
                            : _onCustomerChanged,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey('location.$_locationId.$_customerId'),
                        initialValue: _locationId,
                        decoration: const InputDecoration(
                          labelText: 'Lokasyon',
                          border: OutlineInputBorder(),
                        ),
                        items: widget.controller.locations
                            .map(
                              (location) => DropdownMenuItem<String>(
                                value: location.id,
                                child: Text(_locationLabel(location)),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Lokasyon sec.' : null,
                        onChanged: _customerId == null ||
                                widget.controller.isCatalogLoading ||
                                widget.controller.isDetailMutating
                            ? null
                            : _onLocationChanged,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('asset.$_assetId.$_locationId'),
                        initialValue: _assetId,
                        decoration: const InputDecoration(
                          labelText: 'Cihaz',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Cihaz secmeden devam et'),
                          ),
                          ...widget.controller.assets.map(
                            (asset) => DropdownMenuItem<String?>(
                              value: asset.id,
                              child: Text(_assetLabel(asset)),
                            ),
                          ),
                        ],
                        onChanged: _locationId == null ||
                                widget.controller.isCatalogLoading ||
                                widget.controller.isDetailMutating
                            ? null
                            : (value) {
                                setState(() {
                                  _assetId = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  icon: Icons.assignment_outlined,
                  title: 'Talep bilgisi',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        maxLength: 160,
                        decoration: const InputDecoration(
                          labelText: 'Baslik',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Baslik gir.'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descriptionController,
                        maxLength: 4000,
                        minLines: 4,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: 'Aciklama',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Aciklama gir.'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey('priority.$_priority'),
                        initialValue: _priority,
                        decoration: const InputDecoration(
                          labelText: 'Oncelik',
                          border: OutlineInputBorder(),
                        ),
                        items: _priorities
                            .map(
                              (priority) => DropdownMenuItem<String>(
                                value: priority,
                                child: Text(priority.toUpperCase()),
                              ),
                            )
                            .toList(),
                        onChanged: widget.controller.isDetailMutating
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _priority = value;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: widget.controller.isDetailMutating
                            ? null
                            : _pickDueDate,
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          _dueAt == null
                              ? 'Termin sec'
                              : 'Termin: ${_formatDate(_dueAt!)}',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SafeArea(
                  top: false,
                  child: FilledButton.icon(
                    onPressed:
                        widget.controller.isDetailMutating ? null : _submit,
                    icon: widget.controller.isDetailMutating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_task_outlined),
                    label: const Text('Is emrini olustur'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _onCustomerChanged(String? value) async {
    setState(() {
      _customerId = value;
      _locationId = null;
      _assetId = null;
    });

    if (value != null) {
      await widget.controller.loadLocations(value);
    }
  }

  Future<void> _onLocationChanged(String? value) async {
    setState(() {
      _locationId = value;
      _assetId = null;
    });

    if (value != null) {
      await widget.controller.loadAssets(value);
    }
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      _dueAt = DateTime(picked.year, picked.month, picked.day, 18);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final detail = await widget.controller.createWorkOrder(
      customerId: _customerId!,
      locationId: _locationId!,
      assetId: _assetId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      priority: _priority,
      dueAt: _dueAt,
    );

    if (!mounted) {
      return;
    }

    if (detail == null) {
      return;
    }

    Navigator.of(context).pop<WorkOrderDetail>(detail);
  }

  static String _locationLabel(LocationLookup location) {
    return '${location.name} - ${location.city}';
  }

  static String _assetLabel(AssetLookup asset) {
    return asset.assetTag == null || asset.assetTag!.isEmpty
        ? asset.displayName
        : '${asset.assetTag} - ${asset.displayName}';
  }

  static String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day.$month.${value.year}';
  }
}

class _FormIntro extends StatelessWidget {
  const _FormIntro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Row(
        children: [
          Icon(Icons.playlist_add_check_outlined, color: Color(0xFF0F766E)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Musteriyi sec, talebi yaz, is emrini olustur.',
              style: TextStyle(
                color: Color(0xFF374151),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF0F766E), size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFB91C1C) : const Color(0xFF0F766E);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
