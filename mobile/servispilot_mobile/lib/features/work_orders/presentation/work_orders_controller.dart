import 'package:flutter/foundation.dart';
import 'package:servispilot_mobile/core/network/api_client.dart';
import 'package:servispilot_mobile/features/work_orders/data/work_orders_repository.dart';
import 'package:servispilot_mobile/features/work_orders/models/assignable_user.dart';
import 'package:servispilot_mobile/features/work_orders/models/app_notification.dart';
import 'package:servispilot_mobile/features/work_orders/models/audio_transcript.dart';
import 'package:servispilot_mobile/features/work_orders/models/catalog_models.dart';
import 'package:servispilot_mobile/features/work_orders/models/user_admin.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_summary.dart';

class WorkOrdersController extends ChangeNotifier {
  WorkOrdersController(this._repository);

  final WorkOrdersRepository _repository;
  final Map<String, WorkOrderDetail> _detailCache = {};

  List<WorkOrderSummary> _items = const [];
  List<AssignableUser> _assignableUsers = const [];
  List<CustomerLookup> _customers = const [];
  List<LocationLookup> _locations = const [];
  List<AssetLookup> _assets = const [];
  List<UserAdmin> _users = const [];
  List<AppNotification> _notifications = const [];
  bool _isListLoading = false;
  bool _isDetailMutating = false;
  bool _isCatalogLoading = false;
  bool _isNotificationsLoading = false;
  int _unreadNotificationCount = 0;
  double? _uploadProgress;
  String? _errorMessage;
  String? _infoMessage;
  String _searchQuery = '';
  String? _selectedStatusFilter;
  String? _selectedAssignedUserIdFilter;
  bool _hasLoadedAssignableUsers = false;

  List<WorkOrderSummary> get items => _items;
  List<AssignableUser> get assignableUsers => _assignableUsers;
  List<CustomerLookup> get customers => _customers;
  List<LocationLookup> get locations => _locations;
  List<AssetLookup> get assets => _assets;
  List<UserAdmin> get users => _users;
  List<AppNotification> get notifications => _notifications;
  bool get isListLoading => _isListLoading;
  bool get isDetailMutating => _isDetailMutating;
  bool get isCatalogLoading => _isCatalogLoading;
  bool get isNotificationsLoading => _isNotificationsLoading;
  int get unreadNotificationCount => _unreadNotificationCount;
  double? get uploadProgress => _uploadProgress;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;
  String get searchQuery => _searchQuery;
  String? get selectedStatusFilter => _selectedStatusFilter;
  String? get selectedAssignedUserIdFilter => _selectedAssignedUserIdFilter;

  WorkOrderDetail? detailFor(String id) => _detailCache[id];

  void clearState() {
    _items = const [];
    _assignableUsers = const [];
    _customers = const [];
    _locations = const [];
    _assets = const [];
    _users = const [];
    _notifications = const [];
    _detailCache.clear();
    _errorMessage = null;
    _infoMessage = null;
    _isListLoading = false;
    _isDetailMutating = false;
    _isCatalogLoading = false;
    _isNotificationsLoading = false;
    _unreadNotificationCount = 0;
    _uploadProgress = null;
    _searchQuery = '';
    _selectedStatusFilter = null;
    _selectedAssignedUserIdFilter = null;
    _hasLoadedAssignableUsers = false;
    notifyListeners();
  }

  Future<void> loadList() async {
    _errorMessage = null;
    _infoMessage = null;
    _isListLoading = true;
    notifyListeners();

    try {
      final result = await _repository.fetchList(
        search: _searchQuery,
        status: _selectedStatusFilter,
        assignedUserId: _selectedAssignedUserIdFilter,
      );
      _items = result.data;
      await loadUnreadNotificationCount();
      _infoMessage = result.isFromCache
          ? 'Sunucuya ulasilamadi. Son senkronize liste gosteriliyor.'
          : null;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isListLoading = false;
      notifyListeners();
    }
  }

  void updateSearchQuery(String value) {
    _searchQuery = value.trim();
    notifyListeners();
  }

  void updateStatusFilter(String? value) {
    _selectedStatusFilter = value == null || value.isEmpty ? null : value;
    notifyListeners();
  }

  void updateAssignedUserFilter(String? value) {
    _selectedAssignedUserIdFilter =
        value == null || value.isEmpty ? null : value;
    notifyListeners();
  }

  Future<void> ensureAssignableUsersLoaded() async {
    if (_hasLoadedAssignableUsers) {
      return;
    }

    try {
      _assignableUsers = await _repository.fetchAssignableUsers();
      _hasLoadedAssignableUsers = true;
      notifyListeners();
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
    }
  }

  Future<void> loadNotifications() async {
    _errorMessage = null;
    _isNotificationsLoading = true;
    notifyListeners();

    try {
      _notifications = await _repository.fetchNotifications();
      _unreadNotificationCount =
          _notifications.where((item) => !item.isRead).length;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isNotificationsLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUnreadNotificationCount() async {
    try {
      _unreadNotificationCount =
          await _repository.fetchUnreadNotificationCount();
      notifyListeners();
    } on ApiException {
      // Notification count should not block the work-order list.
    }
  }

  Future<WorkOrderDetail?> openNotification(
      AppNotification notification) async {
    if (!notification.isRead) {
      await _repository.markNotificationRead(notification.id);
    }

    await loadNotifications();
    final workOrderId = notification.workOrderId;
    if (workOrderId == null || workOrderId.isEmpty) {
      return null;
    }

    return loadDetail(workOrderId, force: true);
  }

  Future<void> markAllNotificationsRead() async {
    _errorMessage = null;
    _isNotificationsLoading = true;
    notifyListeners();

    try {
      await _repository.markAllNotificationsRead();
      await loadNotifications();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isNotificationsLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCustomers() async {
    _errorMessage = null;
    _isCatalogLoading = true;
    notifyListeners();

    try {
      _customers = await _repository.fetchCustomers();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadLocations(String customerId) async {
    _errorMessage = null;
    _isCatalogLoading = true;
    _locations = const [];
    _assets = const [];
    notifyListeners();

    try {
      _locations = await _repository.fetchLocations(customerId);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAssets(String locationId) async {
    _errorMessage = null;
    _isCatalogLoading = true;
    _assets = const [];
    notifyListeners();

    try {
      _assets = await _repository.fetchAssets(locationId);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUsers() async {
    _errorMessage = null;
    _isCatalogLoading = true;
    notifyListeners();

    try {
      _users = await _repository.fetchUsers();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveCustomer({
    String? id,
    required String companyName,
    required String contactName,
    required String phone,
    required String email,
    required String address,
  }) async {
    _errorMessage = null;
    _isCatalogLoading = true;
    notifyListeners();

    try {
      await _repository.saveCustomer(
        id: id,
        companyName: companyName,
        contactName: contactName,
        phone: phone,
        email: email,
        address: address,
      );
      _customers = await _repository.fetchCustomers();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveLocation({
    String? id,
    required String customerId,
    required String name,
    required String addressLine,
    required String city,
    required String notes,
  }) async {
    _errorMessage = null;
    _isCatalogLoading = true;
    notifyListeners();

    try {
      await _repository.saveLocation(
        id: id,
        customerId: customerId,
        name: name,
        addressLine: addressLine,
        city: city,
        notes: notes,
      );
      _locations = await _repository.fetchLocations(customerId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveAsset({
    String? id,
    required String locationId,
    required String assetType,
    required String brand,
    required String model,
    required String serialNumber,
    required String assetTag,
    required String notes,
  }) async {
    _errorMessage = null;
    _isCatalogLoading = true;
    notifyListeners();

    try {
      await _repository.saveAsset(
        id: id,
        locationId: locationId,
        assetType: assetType,
        brand: brand,
        model: model,
        serialNumber: serialNumber,
        assetTag: assetTag,
        notes: notes,
      );
      _assets = await _repository.fetchAssets(locationId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveUser({
    String? id,
    required String fullName,
    required String email,
    required String role,
    required bool isActive,
    String? password,
  }) async {
    _errorMessage = null;
    _isCatalogLoading = true;
    notifyListeners();

    try {
      await _repository.saveUser(
        id: id,
        fullName: fullName,
        email: email,
        role: role,
        isActive: isActive,
        password: password,
      );
      _users = await _repository.fetchUsers();
      _assignableUsers = await _repository.fetchAssignableUsers();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> createWorkOrder({
    required String customerId,
    required String locationId,
    required String? assetId,
    required String title,
    required String description,
    required String priority,
    required DateTime? dueAt,
  }) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.createWorkOrder(
        customerId: customerId,
        locationId: locationId,
        assetId: assetId,
        title: title,
        description: description,
        priority: priority,
        dueAt: dueAt,
      );
      _detailCache[detail.id] = detail;
      await loadList();
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<bool> deleteWorkOrder(String id) async {
    _errorMessage = null;
    _infoMessage = null;
    _isListLoading = true;
    notifyListeners();

    try {
      await _repository.deleteWorkOrder(id);
      _items = _items.where((item) => item.id != id).toList();
      _detailCache.remove(id);
      _infoMessage = 'Is emri silindi.';
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isListLoading = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> loadDetail(String id, {bool force = false}) async {
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    if (!force && _detailCache.containsKey(id)) {
      return _detailCache[id];
    }

    try {
      final result = await _repository.fetchDetail(id);
      final detail = result.data;
      _detailCache[id] = detail;
      _infoMessage = result.isFromCache
          ? 'Sunucuya ulasilamadi. Son senkronize detay gosteriliyor.'
          : null;
      notifyListeners();
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }

  Future<WorkOrderDetail?> updateStatus(String id, String status) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.updateStatus(id, status);
      _detailCache[id] = detail;
      await loadList();
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> assignWorkOrder(
    String id,
    String assignedUserId,
  ) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.assignWorkOrder(id, assignedUserId);
      _detailCache[id] = detail;
      await loadList();
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> addNote(String id, String note) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.addNote(id, note);
      _detailCache[id] = detail;
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> closeWorkOrder({
    required String id,
    required String closingNote,
    required String resolutionCode,
  }) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.closeWorkOrder(
        id: id,
        closingNote: closingNote,
        resolutionCode: resolutionCode,
      );
      _detailCache[id] = detail;
      await loadList();
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> uploadAttachment({
    required String id,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    _uploadProgress = 0;
    notifyListeners();

    try {
      final detail = await _repository.uploadAttachment(
        workOrderId: id,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
        onSendProgress: (sent, total) {
          if (total <= 0) {
            return;
          }

          _uploadProgress = sent / total;
          notifyListeners();
        },
      );
      _detailCache[id] = detail;
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      _uploadProgress = null;
      notifyListeners();
    }
  }

  Future<List<int>?> downloadAttachment(String attachmentId) async {
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      return await _repository.downloadAttachment(attachmentId);
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }

  Future<AudioTranscript?> createTranscript({
    required String workOrderId,
    required String mediaFileId,
  }) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final transcript = await _repository.createTranscript(
        workOrderId: workOrderId,
        mediaFileId: mediaFileId,
      );
      final detail = (await _repository.fetchDetail(workOrderId)).data;
      _detailCache[workOrderId] = detail;
      _infoMessage = transcript.status == 'provider_unavailable'
          ? transcript.errorMessage ??
              'Transkript saglayicisi yapilandirilmadi.'
          : 'Transkript olusturuldu.';
      return transcript;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> generateAiExtraction(String workOrderId) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.generateAiExtraction(workOrderId);
      _detailCache[workOrderId] = detail;
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> createReportDraft(String workOrderId) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.createReportDraft(workOrderId);
      _detailCache[workOrderId] = detail;
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> createReportFromAudio({
    required String workOrderId,
    required String mediaFileId,
  }) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final transcript = await _repository.createTranscript(
        workOrderId: workOrderId,
        mediaFileId: mediaFileId,
      );

      if (transcript.status != 'completed') {
        final message = transcript.errorMessage ??
            (transcript.status == 'provider_unavailable'
                ? 'Transkript saglayicisi yapilandirilmadi.'
                : 'Transkript olusturulamadi.');
        _errorMessage = message;

        final detail = (await _repository.fetchDetail(workOrderId)).data;
        _detailCache[workOrderId] = detail;
        return null;
      }

      await _repository.generateAiExtraction(workOrderId);
      final detail = await _repository.createReportDraft(workOrderId);
      _detailCache[workOrderId] = detail;
      _infoMessage = 'Ses kaydindan rapor taslagi olusturuldu.';
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<WorkOrderDetail?> updateReport({
    required String workOrderId,
    required String reportId,
    required String reportText,
    required bool approve,
  }) async {
    _errorMessage = null;
    _infoMessage = null;
    _isDetailMutating = true;
    notifyListeners();

    try {
      final detail = await _repository.updateReport(
        workOrderId: workOrderId,
        reportId: reportId,
        reportText: reportText,
        approve: approve,
      );
      _detailCache[workOrderId] = detail;
      return detail;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isDetailMutating = false;
      notifyListeners();
    }
  }

  Future<List<int>?> downloadReportPdf({
    required String workOrderId,
    required String reportId,
  }) async {
    _errorMessage = null;
    notifyListeners();

    try {
      return await _repository.downloadReportPdf(
        workOrderId: workOrderId,
        reportId: reportId,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }
}
