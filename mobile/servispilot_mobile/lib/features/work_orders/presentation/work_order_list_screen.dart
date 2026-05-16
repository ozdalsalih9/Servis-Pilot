import 'package:flutter/material.dart';
import 'package:servispilot_mobile/features/auth/presentation/auth_controller.dart';
import 'package:servispilot_mobile/features/work_orders/models/assignable_user.dart';
import 'package:servispilot_mobile/features/work_orders/models/app_notification.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_summary.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/create_work_order_screen.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/management_screen.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_order_detail_screen.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_orders_controller.dart';

class WorkOrderListScreen extends StatefulWidget {
  const WorkOrderListScreen({
    required this.authController,
    required this.controller,
    required this.serverUrl,
    required this.onChangeServer,
    super.key,
  });

  final AuthController authController;
  final WorkOrdersController controller;
  final String serverUrl;
  final Future<void> Function() onChangeServer;

  @override
  State<WorkOrderListScreen> createState() => _WorkOrderListScreenState();
}

class _WorkOrderListScreenState extends State<WorkOrderListScreen> {
  static const _statusOptions = <String>[
    'open',
    'in_review',
    'assigned',
    'in_progress',
    'on_hold',
    'completed',
    'cancelled',
  ];

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController =
        TextEditingController(text: widget.controller.searchQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.loadList();
      widget.controller.loadUnreadNotificationCount();
      final role = widget.authController.session?.user.role;
      if (role == 'admin' || role == 'operations') {
        widget.controller.ensureAssignableUsersLoaded();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.session?.user;
    final canAssign = user?.role == 'admin' || user?.role == 'operations';
    final canDelete = user?.role == 'admin';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Operasyon Akisi'),
        actions: [
          AnimatedBuilder(
            animation: widget.controller,
            builder: (context, _) {
              final count = widget.controller.unreadNotificationCount;
              return IconButton(
                onPressed: _openNotifications,
                tooltip: 'Bildirimler',
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text(count > 99 ? '99+' : '$count'),
                  child: const Icon(Icons.notifications_none_outlined),
                ),
              );
            },
          ),
          if (canAssign)
            IconButton(
              onPressed: _openManagement,
              tooltip: 'Yonetim',
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
          IconButton(
            onPressed: () {
              widget.onChangeServer();
            },
            tooltip: 'Server degistir',
            icon: const Icon(Icons.dns_outlined),
          ),
          IconButton(
            onPressed: () {
              widget.authController.logout();
            },
            tooltip: 'Cikis yap',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: canAssign
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              icon: const Icon(Icons.add),
              label: const Text('Yeni is emri'),
            )
          : null,
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final items = widget.controller.items;
          return RefreshIndicator(
            onRefresh: widget.controller.loadList,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _WorkspaceHeader(
                  name: user?.fullName ?? 'Bilinmeyen kullanici',
                  role: user?.role ?? '-',
                  serverUrl: widget.serverUrl,
                  totalCount: items.length,
                  openCount: items
                      .where((item) =>
                          item.status == 'open' || item.status == 'assigned')
                      .length,
                  urgentCount: items
                      .where((item) =>
                          item.priority == 'high' ||
                          item.priority == 'critical')
                      .length,
                ),
                const SizedBox(height: 12),
                _FilterPanel(
                  searchController: _searchController,
                  selectedStatus: widget.controller.selectedStatusFilter,
                  selectedAssignedUserId:
                      widget.controller.selectedAssignedUserIdFilter,
                  assignableUsers: widget.controller.assignableUsers,
                  canAssign: canAssign,
                  statusOptions: _statusOptions,
                  onSearchChanged: widget.controller.updateSearchQuery,
                  onStatusChanged: widget.controller.updateStatusFilter,
                  onAssignedUserChanged:
                      widget.controller.updateAssignedUserFilter,
                  onApply: widget.controller.loadList,
                  onClear: _clearFilters,
                ),
                const SizedBox(height: 12),
                if (widget.controller.errorMessage != null)
                  _InlineBanner(
                    message: widget.controller.errorMessage!,
                    icon: Icons.error_outline,
                    color: const Color(0xFFB91C1C),
                    background: const Color(0xFFFEF2F2),
                  ),
                if (widget.controller.infoMessage != null)
                  _InlineBanner(
                    message: widget.controller.infoMessage!,
                    icon: Icons.info_outline,
                    color: const Color(0xFF92400E),
                    background: const Color(0xFFFFFBEB),
                  ),
                if (widget.controller.isListLoading && items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (items.isEmpty)
                  const _EmptyState()
                else
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _WorkOrderCard(
                        item: item,
                        onTap: () {
                          _openDetail(context, item.id);
                        },
                        canAssign: canAssign,
                        canDelete: canDelete,
                        onDelete: () => _confirmDelete(item),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openDetail(BuildContext context, String workOrderId) async {
    final role = widget.authController.session?.user.role;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkOrderDetailScreen(
          workOrderId: workOrderId,
          controller: widget.controller,
          canAssign: role == 'admin' || role == 'operations',
        ),
      ),
    );

    if (context.mounted) {
      await widget.controller.loadList();
    }
  }

  Future<void> _openNotifications() async {
    await widget.controller.loadNotifications();
    if (!mounted) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            return _NotificationSheet(
              notifications: widget.controller.notifications,
              isLoading: widget.controller.isNotificationsLoading,
              onMarkAllRead: widget.controller.markAllNotificationsRead,
              onTap: (notification) async {
                final detail =
                    await widget.controller.openNotification(notification);
                if (!sheetContext.mounted) {
                  return;
                }

                Navigator.of(sheetContext).pop();
                if (detail != null && mounted) {
                  await _openDetail(context, detail.id);
                }
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openCreate() async {
    final detail = await Navigator.of(context).push<WorkOrderDetail>(
      MaterialPageRoute<WorkOrderDetail>(
        builder: (_) => CreateWorkOrderScreen(controller: widget.controller),
      ),
    );

    if (!mounted || detail == null) {
      return;
    }

    await _openDetail(context, detail.id);
  }

  Future<void> _openManagement() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManagementScreen(controller: widget.controller),
      ),
    );

    if (mounted) {
      await widget.controller.loadList();
    }
  }

  Future<void> _clearFilters() async {
    _searchController.clear();
    widget.controller.updateSearchQuery('');
    widget.controller.updateStatusFilter(null);
    widget.controller.updateAssignedUserFilter(null);
    await widget.controller.loadList();
  }

  Future<void> _confirmDelete(WorkOrderSummary item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Is emrini sil'),
        content: Text(
          '${item.title} kalici olarak silinsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgec'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final deleted = await widget.controller.deleteWorkOrder(item.id);
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Is emri silindi.'
              : widget.controller.errorMessage ?? 'Is emri silinemedi.',
        ),
        backgroundColor: deleted ? null : Colors.redAccent,
      ),
    );
  }
}

class _NotificationSheet extends StatelessWidget {
  const _NotificationSheet({
    required this.notifications,
    required this.isLoading,
    required this.onMarkAllRead,
    required this.onTap,
  });

  final List<AppNotification> notifications;
  final bool isLoading;
  final Future<void> Function() onMarkAllRead;
  final Future<void> Function(AppNotification notification) onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Bildirimler',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: isLoading || notifications.isEmpty
                        ? null
                        : onMarkAllRead,
                    icon: const Icon(Icons.done_all),
                    label: const Text('Tumunu okundu yap'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (isLoading && notifications.isEmpty)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (notifications.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text('Bildirim bulunmuyor.'),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: notifications.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: notification.isRead
                              ? const Color(0xFFE5E7EB)
                              : const Color(0xFFDBEAFE),
                          child: Icon(
                            notification.isRead
                                ? Icons.notifications_none
                                : Icons.notifications_active_outlined,
                            color: notification.isRead
                                ? Colors.black54
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                        title: Text(
                          notification.title,
                          style: TextStyle(
                            fontWeight: notification.isRead
                                ? FontWeight.w600
                                : FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(notification.body),
                        trailing: notification.workOrderId == null
                            ? null
                            : const Icon(Icons.chevron_right),
                        onTap: () => onTap(notification),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.searchController,
    required this.selectedStatus,
    required this.selectedAssignedUserId,
    required this.assignableUsers,
    required this.canAssign,
    required this.statusOptions,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onAssignedUserChanged,
    required this.onApply,
    required this.onClear,
  });

  final TextEditingController searchController;
  final String? selectedStatus;
  final String? selectedAssignedUserId;
  final List<AssignableUser> assignableUsers;
  final bool canAssign;
  final List<String> statusOptions;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onAssignedUserChanged;
  final Future<void> Function() onApply;
  final Future<void> Function() onClear;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: searchController,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Is emri, musteri, lokasyon veya cihaz ara',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: onSearchChanged,
              onSubmitted: (_) {
                onApply();
              },
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChipButton(
                    label: 'Tum isler',
                    selected: selectedStatus == null,
                    onTap: () {
                      onStatusChanged(null);
                      onApply();
                    },
                  ),
                  ...statusOptions.map(
                    (status) => _FilterChipButton(
                      label: _statusText(status),
                      selected: selectedStatus == status,
                      onTap: () {
                        onStatusChanged(status);
                        onApply();
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (canAssign) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: selectedAssignedUserId,
                decoration: const InputDecoration(
                  labelText: 'Teknisyen',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tum teknisyenler'),
                  ),
                  ...assignableUsers.map(
                    (user) => DropdownMenuItem<String?>(
                      value: user.id,
                      child: Text(user.fullName),
                    ),
                  ),
                ],
                onChanged: onAssignedUserChanged,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onClear,
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: const Text('Temizle'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onApply,
                    icon: const Icon(Icons.search),
                    label: const Text('Ara'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _statusText(String value) =>
      value.replaceAll('_', ' ').toUpperCase();
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text(label),
        onSelected: (_) => onTap(),
        showCheckmark: false,
      ),
    );
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({
    required this.name,
    required this.role,
    required this.serverUrl,
    required this.totalCount,
    required this.openCount,
    required this.urgentCount,
  });

  final String name;
  final String role;
  final String serverUrl;
  final int totalCount;
  final int openCount;
  final int urgentCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Operasyon',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF111827),
                      ),
                ),
              ),
              _RoleBadge(role: role),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: const TextStyle(
              color: Color(0xFF4B5563),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeaderMetric(
                  label: 'Toplam',
                  value: totalCount.toString(),
                  icon: Icons.format_list_bulleted,
                  color: const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeaderMetric(
                  label: 'Aktif',
                  value: openCount.toString(),
                  icon: Icons.pending_actions_outlined,
                  color: const Color(0xFF0F766E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeaderMetric(
                  label: 'Acil',
                  value: urgentCount.toString(),
                  icon: Icons.priority_high,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            serverUrl,
            style: const TextStyle(
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        role.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  const _HeaderMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkOrderCard extends StatelessWidget {
  const _WorkOrderCard({
    required this.item,
    required this.onTap,
    required this.canAssign,
    required this.canDelete,
    required this.onDelete,
  });

  final WorkOrderSummary item;
  final VoidCallback onTap;
  final bool canAssign;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (item.status.toLowerCase()) {
      'open' => const Color(0xFF2563EB),
      'assigned' => const Color(0xFF7C3AED),
      'in_progress' => const Color(0xFFEA580C),
      'completed' => const Color(0xFF059669),
      'cancelled' => const Color(0xFF6B7280),
      _ => const Color(0xFF0F766E),
    };
    final priorityColor = switch (item.priority.toLowerCase()) {
      'critical' => const Color(0xFFB91C1C),
      'high' => const Color(0xFFDC2626),
      'medium' => const Color(0xFF2563EB),
      _ => const Color(0xFF6B7280),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 44,
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.customerName} - ${item.locationName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF4B5563),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (canDelete)
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Sil',
                      icon: const Icon(Icons.delete_outline),
                      color: const Color(0xFFDC2626),
                    )
                  else
                    const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Pill(
                    label: _statusLabel(item.status),
                    color: statusColor,
                  ),
                  _Pill(
                    label: item.priority.toUpperCase(),
                    color: priorityColor,
                  ),
                  _Pill(
                    label: item.assignedTechnicianName ?? 'Atama yok',
                    filled: false,
                  ),
                  if (item.dueAt != null)
                    _Pill(
                      label: 'Termin ${_formatDate(item.dueAt!)}',
                      filled: false,
                      icon: Icons.event_outlined,
                    ),
                  if (canAssign && item.assignedTechnicianName == null)
                    const _Pill(
                      label: 'ATAMA BEKLIYOR',
                      color: Color(0xFFD97706),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _statusLabel(String value) =>
      value.replaceAll('_', ' ').toUpperCase();

  static String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day.$month';
  }
}

class _InlineBanner extends StatelessWidget {
  const _InlineBanner({
    required this.message,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String message;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    this.filled = true,
    this.color = const Color(0xFF111827),
    this.icon,
  });

  final String label;
  final bool filled;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textColor = filled ? Colors.white : const Color(0xFF111827);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? color : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(999),
        border: filled ? null : Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Column(
        children: [
          Icon(Icons.build_circle_outlined, size: 44),
          SizedBox(height: 12),
          Text(
            'Goruntulenecek is emri yok.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
