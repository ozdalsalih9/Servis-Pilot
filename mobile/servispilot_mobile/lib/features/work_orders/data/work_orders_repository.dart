import 'dart:typed_data';

import 'package:servispilot_mobile/core/network/api_client.dart';
import 'package:servispilot_mobile/core/storage/work_orders_cache_store.dart';
import 'package:servispilot_mobile/features/work_orders/models/assignable_user.dart';
import 'package:servispilot_mobile/features/work_orders/models/app_notification.dart';
import 'package:servispilot_mobile/features/work_orders/models/audio_transcript.dart';
import 'package:servispilot_mobile/features/work_orders/models/catalog_models.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_summary.dart';
import 'package:servispilot_mobile/features/work_orders/models/user_admin.dart';

class RepositoryLoadResult<T> {
  const RepositoryLoadResult({
    required this.data,
    required this.isFromCache,
  });

  final T data;
  final bool isFromCache;
}

class WorkOrdersRepository {
  WorkOrdersRepository(this._apiClient, this._cacheStore);

  final ApiClient _apiClient;
  final WorkOrdersCacheStore _cacheStore;

  Future<RepositoryLoadResult<List<WorkOrderSummary>>> fetchList({
    String? search,
    String? status,
    String? priority,
    String? assignedUserId,
  }) async {
    final query = <String, String>{
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (priority != null && priority.trim().isNotEmpty)
        'priority': priority.trim(),
      if (assignedUserId != null && assignedUserId.trim().isNotEmpty)
        'assignedUserId': assignedUserId.trim(),
    };
    final path = query.isEmpty
        ? '/api/work-orders'
        : '/api/work-orders?${Uri(queryParameters: query).query}';

    try {
      final response = await _apiClient.getJson(path) as List<dynamic>;
      final items = response
          .map(
            (item) => WorkOrderSummary.fromJson(item as Map<String, dynamic>),
          )
          .toList();
      await _cacheStore.writeList(items);
      return RepositoryLoadResult(data: items, isFromCache: false);
    } on ApiException catch (error) {
      if (error.statusCode != 0) {
        rethrow;
      }

      final cached = await _cacheStore.readList();
      if (cached.isEmpty) {
        rethrow;
      }

      return RepositoryLoadResult(data: cached, isFromCache: true);
    }
  }

  Future<RepositoryLoadResult<WorkOrderDetail>> fetchDetail(String id) async {
    try {
      final response = await _apiClient.getJson('/api/work-orders/$id')
          as Map<String, dynamic>;
      final detail = WorkOrderDetail.fromJson(response);
      await _cacheStore.writeDetail(detail);
      return RepositoryLoadResult(data: detail, isFromCache: false);
    } on ApiException catch (error) {
      if (error.statusCode != 0) {
        rethrow;
      }

      final cached = await _cacheStore.readDetail(id);
      if (cached == null) {
        rethrow;
      }

      return RepositoryLoadResult(data: cached, isFromCache: true);
    }
  }

  Future<WorkOrderDetail> updateStatus(String id, String status) async {
    final response = await _apiClient.patchJson(
      '/api/work-orders/$id/status',
      body: {'status': status},
    ) as Map<String, dynamic>;

    final detail = WorkOrderDetail.fromJson(response);
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<WorkOrderDetail> assignWorkOrder(
      String id, String assignedUserId) async {
    final response = await _apiClient.patchJson(
      '/api/work-orders/$id/assign',
      body: {'assignedUserId': assignedUserId},
    ) as Map<String, dynamic>;

    final detail = WorkOrderDetail.fromJson(response);
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<WorkOrderDetail> createWorkOrder({
    required String customerId,
    required String locationId,
    required String? assetId,
    required String title,
    required String description,
    required String priority,
    required DateTime? dueAt,
  }) async {
    final response = await _apiClient.postJson(
      '/api/work-orders',
      body: {
        'customerId': customerId,
        'locationId': locationId,
        'assetId': assetId,
        'title': title,
        'description': description,
        'priority': priority,
        'dueAt': dueAt?.toUtc().toIso8601String(),
      },
    ) as Map<String, dynamic>;

    final detail = WorkOrderDetail.fromJson(response);
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<void> deleteWorkOrder(String id) async {
    await _apiClient.deleteJson('/api/work-orders/$id');
    final cachedList = await _cacheStore.readList();
    await _cacheStore.writeList(
      cachedList.where((item) => item.id != id).toList(),
    );
    await _cacheStore.removeDetail(id);
  }

  Future<WorkOrderDetail> closeWorkOrder({
    required String id,
    required String closingNote,
    required String resolutionCode,
  }) async {
    final response = await _apiClient.postJson(
      '/api/work-orders/$id/close',
      body: {
        'closingNote': closingNote,
        'resolutionCode': resolutionCode,
      },
    ) as Map<String, dynamic>;

    final detail = WorkOrderDetail.fromJson(response);
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<WorkOrderDetail> addNote(String id, String note) async {
    await _apiClient.postJson(
      '/api/work-orders/$id/notes',
      body: {'note': note},
    );

    final detail = (await fetchDetail(id)).data;
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<WorkOrderDetail> uploadAttachment({
    required String workOrderId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    await _apiClient.postMultipart(
      '/api/work-orders/$workOrderId/attachments',
      fieldName: 'file',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
      onSendProgress: onSendProgress,
    );

    final detail = (await fetchDetail(workOrderId)).data;
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<List<int>> downloadAttachment(String attachmentId) {
    return _apiClient.getBytes('/api/attachments/$attachmentId');
  }

  Future<List<AssignableUser>> fetchAssignableUsers() async {
    final response =
        await _apiClient.getJson('/api/users/assignable') as List<dynamic>;
    return response
        .map((item) => AssignableUser.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<CustomerLookup>> fetchCustomers() async {
    final response =
        await _apiClient.getJson('/api/catalog/customers') as List<dynamic>;
    return response
        .map((item) => CustomerLookup.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CustomerLookup> saveCustomer({
    String? id,
    required String companyName,
    required String contactName,
    required String phone,
    required String email,
    required String address,
  }) async {
    final body = {
      'companyName': companyName,
      'contactName': contactName,
      'phone': phone,
      'email': email,
      'address': address,
    };
    final response = id == null
        ? await _apiClient.postJson('/api/catalog/customers', body: body)
        : await _apiClient.patchJson('/api/catalog/customers/$id', body: body);
    return CustomerLookup.fromJson(response as Map<String, dynamic>);
  }

  Future<List<LocationLookup>> fetchLocations(String customerId) async {
    final response =
        await _apiClient.getJson('/api/catalog/customers/$customerId/locations')
            as List<dynamic>;
    return response
        .map((item) => LocationLookup.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<LocationLookup> saveLocation({
    String? id,
    required String customerId,
    required String name,
    required String addressLine,
    required String city,
    required String notes,
  }) async {
    final body = {
      'customerId': customerId,
      'name': name,
      'addressLine': addressLine,
      'city': city,
      'notes': notes,
    };
    final response = id == null
        ? await _apiClient.postJson('/api/catalog/locations', body: body)
        : await _apiClient.patchJson('/api/catalog/locations/$id', body: body);
    return LocationLookup.fromJson(response as Map<String, dynamic>);
  }

  Future<List<AssetLookup>> fetchAssets(String locationId) async {
    final response = await _apiClient
        .getJson('/api/catalog/locations/$locationId/assets') as List<dynamic>;
    return response
        .map((item) => AssetLookup.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<AssetLookup> saveAsset({
    String? id,
    required String locationId,
    required String assetType,
    required String brand,
    required String model,
    required String serialNumber,
    required String assetTag,
    required String notes,
  }) async {
    final body = {
      'locationId': locationId,
      'assetType': assetType,
      'brand': brand,
      'model': model,
      'serialNumber': serialNumber,
      'assetTag': assetTag,
      'notes': notes,
    };
    final response = id == null
        ? await _apiClient.postJson('/api/catalog/assets', body: body)
        : await _apiClient.patchJson('/api/catalog/assets/$id', body: body);
    return AssetLookup.fromJson(response as Map<String, dynamic>);
  }

  Future<List<UserAdmin>> fetchUsers() async {
    final response = await _apiClient.getJson('/api/users') as List<dynamic>;
    return response
        .map((item) => UserAdmin.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<UserAdmin> saveUser({
    String? id,
    required String fullName,
    required String email,
    required String role,
    required bool isActive,
    String? password,
  }) async {
    final body = {
      'fullName': fullName,
      'email': email,
      'role': role,
      'isActive': isActive,
      'password': password,
    };
    final response = id == null
        ? await _apiClient.postJson('/api/users', body: body)
        : await _apiClient.patchJson('/api/users/$id', body: body);
    return UserAdmin.fromJson(response as Map<String, dynamic>);
  }

  Future<AudioTranscript> createTranscript({
    required String workOrderId,
    required String mediaFileId,
  }) async {
    final response = await _apiClient.postJson(
      '/api/work-orders/$workOrderId/audio-transcripts',
      body: {'mediaFileId': mediaFileId},
    ) as Map<String, dynamic>;

    return AudioTranscript.fromJson(response);
  }

  Future<WorkOrderDetail> generateAiExtraction(String workOrderId) async {
    await _apiClient.postJson(
      '/api/work-orders/$workOrderId/ai-extractions',
      body: null,
    );

    final detail = (await fetchDetail(workOrderId)).data;
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<WorkOrderDetail> createReportDraft(String workOrderId) async {
    await _apiClient.postJson(
      '/api/work-orders/$workOrderId/reports/draft',
      body: null,
    );

    final detail = (await fetchDetail(workOrderId)).data;
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<WorkOrderDetail> updateReport({
    required String workOrderId,
    required String reportId,
    required String reportText,
    required bool approve,
  }) async {
    await _apiClient.patchJson(
      '/api/work-orders/$workOrderId/reports/$reportId',
      body: {
        'reportText': reportText,
        'approve': approve,
      },
    );

    final detail = (await fetchDetail(workOrderId)).data;
    await _cacheStore.writeDetail(detail);
    return detail;
  }

  Future<List<int>> downloadReportPdf({
    required String workOrderId,
    required String reportId,
  }) {
    return _apiClient.getBytes(
      '/api/work-orders/$workOrderId/reports/$reportId/pdf',
    );
  }

  Future<List<AppNotification>> fetchNotifications() async {
    final response =
        await _apiClient.getJson('/api/notifications') as List<dynamic>;
    return response
        .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<int> fetchUnreadNotificationCount() async {
    final response = await _apiClient.getJson('/api/notifications/unread-count')
        as Map<String, dynamic>;
    return response['count'] as int? ?? 0;
  }

  Future<void> markNotificationRead(String id) async {
    await _apiClient.postJson('/api/notifications/$id/read', body: null);
  }

  Future<void> markAllNotificationsRead() async {
    await _apiClient.postJson('/api/notifications/read-all', body: null);
  }
}
