import 'package:flutter_test/flutter_test.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';

void main() {
  test('work order detail parses nullable AI summary and latest report', () {
    final detail = WorkOrderDetail.fromJson({
      'id': '50000000-0000-0000-0000-000000000001',
      'customerId': '20000000-0000-0000-0000-000000000001',
      'locationId': '30000000-0000-0000-0000-000000000001',
      'assetId': null,
      'title': 'Klima sogutmuyor',
      'description': 'Sogutma performansi dusuk.',
      'customerName': 'Marmara Plaza',
      'locationName': '3. Kat',
      'status': 'in_progress',
      'priority': 'high',
      'source': 'mobile',
      'assignedUserId': null,
      'assignedTechnicianName': null,
      'openedByUserId': '10000000-0000-0000-0000-000000000002',
      'openedAt': '2026-05-02T10:00:00Z',
      'dueAt': null,
      'closedAt': null,
      'aiSummary': {
        'issueType': 'hvac_cooling_issue',
        'priority': 'high',
        'assetText': 'Split klima',
        'summaryText': 'Saha ozeti',
        'requiredParts': 'Filtre ve gaz kontrol ekipmani hazirlansin.',
        'followUpActions': 'Gaz seviyesi kontrol edilsin.',
      },
      'latestReport': {
        'id': '80000000-0000-0000-0000-000000000001',
        'workOrderId': '50000000-0000-0000-0000-000000000001',
        'sourceExtractionId': null,
        'reportText': 'SERVIS RAPORU',
        'status': 'draft',
        'generatedByUserId': '10000000-0000-0000-0000-000000000002',
        'approvedByUserId': null,
        'approvedAt': null,
        'createdAt': '2026-05-02T10:30:00Z',
        'updatedAt': '2026-05-02T10:30:00Z',
      },
      'events': [],
      'attachments': [],
    });

    expect(detail.aiSummary?.issueType, 'hvac_cooling_issue');
    expect(
      detail.aiSummary?.requiredParts,
      'Filtre ve gaz kontrol ekipmani hazirlansin.',
    );
    expect(detail.latestReport?.status, 'draft');
    expect(detail.toJson()['aiSummary'], isA<Map<String, dynamic>>());
    expect(detail.toJson()['latestReport'], isA<Map<String, dynamic>>());
  });

  test('work order detail accepts missing AI fields', () {
    final detail = WorkOrderDetail.fromJson({
      'id': '50000000-0000-0000-0000-000000000002',
      'openedAt': '2026-05-02T10:00:00Z',
      'events': [],
      'attachments': [],
    });

    expect(detail.aiSummary, isNull);
    expect(detail.latestReport, isNull);
  });
}
