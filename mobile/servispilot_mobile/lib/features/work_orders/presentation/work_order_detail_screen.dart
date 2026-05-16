import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:servispilot_mobile/core/files/local_file_opener.dart';
import 'package:servispilot_mobile/features/work_orders/models/assignable_user.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_attachment.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_event.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_orders_controller.dart';

class WorkOrderDetailScreen extends StatefulWidget {
  const WorkOrderDetailScreen({
    required this.workOrderId,
    required this.controller,
    required this.canAssign,
    super.key,
  });

  final String workOrderId;
  final WorkOrdersController controller;
  final bool canAssign;

  @override
  State<WorkOrderDetailScreen> createState() => _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends State<WorkOrderDetailScreen> {
  static const _statusOptions = <String>[
    'open',
    'in_review',
    'assigned',
    'in_progress',
    'on_hold',
    'completed',
    'cancelled',
  ];
  static const _allowedExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
    'mp3',
    'wav',
    'webm',
    'm4a',
    'pdf',
  ];
  static const int _maxUploadBytes = 15 * 1024 * 1024;

  late Future<WorkOrderDetail?> _detailFuture;
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _reportController = TextEditingController();
  final TextEditingController _closingNoteController = TextEditingController();
  final TextEditingController _resolutionCodeController =
      TextEditingController(text: 'resolved');
  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();

  String? _selectedStatus;
  String? _selectedAssignedUserId;
  _SelectedAttachment? _selectedAttachment;
  bool _isPickingAttachment = false;
  bool _isRecordingAudio = false;
  String? _openingAttachmentId;
  String? _syncedReportId;

  @override
  void initState() {
    super.initState();
    _detailFuture =
        widget.controller.loadDetail(widget.workOrderId, force: true);
    if (widget.canAssign) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.ensureAssignableUsersLoaded();
      });
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    _reportController.dispose();
    _closingNoteController.dispose();
    _resolutionCodeController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Is Emri Detayi'),
        actions: [
          IconButton(
            onPressed: _refreshDetail,
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<WorkOrderDetail?>(
        future: _detailFuture,
        builder: (context, snapshot) {
          return AnimatedBuilder(
            animation: widget.controller,
            builder: (context, _) {
              final detail = widget.controller.detailFor(widget.workOrderId);
              if (detail == null &&
                  snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }

              if (detail == null) {
                return Center(
                  child: Text(
                    widget.controller.errorMessage ?? 'Kayit bulunamadi.',
                  ),
                );
              }

              _syncDraftState(detail);

              return RefreshIndicator(
                onRefresh: () async {
                  await widget.controller.loadDetail(
                    widget.workOrderId,
                    force: true,
                  );
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    _HeroSummary(detail: detail),
                    const SizedBox(height: 12),
                    _NextStepPanel(
                      detail: detail,
                      isBusy: widget.controller.isDetailMutating ||
                          _isPickingAttachment,
                      isRecordingAudio: _isRecordingAudio,
                      onGenerateAi: () => _generateAiSummary(detail),
                      onCreateReport: () => _createReportDraft(detail),
                      onCapturePhoto: () => _capturePhoto(detail),
                      onToggleAudioRecording: () =>
                          _toggleAudioRecording(detail),
                    ),
                    const SizedBox(height: 12),
                    if (widget.controller.infoMessage != null) ...[
                      _MessageBanner(
                        message: widget.controller.infoMessage!,
                        color: const Color(0xFFD97706),
                        background: const Color(0xFFFFFBEB),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (widget.controller.errorMessage != null) ...[
                      _MessageBanner(
                        message: widget.controller.errorMessage!,
                        color: const Color(0xFFB91C1C),
                        background: const Color(0xFFFEF2F2),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _WorkOrderMeta(detail: detail),
                    const SizedBox(height: 16),
                    _AiSummarySection(
                      detail: detail,
                      isBusy: widget.controller.isDetailMutating,
                      onGenerate: () => _generateAiSummary(detail),
                    ),
                    const SizedBox(height: 16),
                    if (widget.canAssign) ...[
                      _AssignmentSection(
                        assignableUsers: widget.controller.assignableUsers,
                        selectedAssignedUserId:
                            _selectedAssignedUserId ?? detail.assignedUserId,
                        isBusy: widget.controller.isDetailMutating,
                        onChanged: (value) {
                          setState(() {
                            _selectedAssignedUserId = value;
                          });
                        },
                        onAssign: () => _assign(detail),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _ActionSection(
                      detail: detail,
                      controller: widget.controller,
                      selectedStatus: _selectedStatus ?? detail.status,
                      noteController: _noteController,
                      selectedAttachment: _selectedAttachment,
                      isPickingAttachment: _isPickingAttachment,
                      onStatusChanged: (value) {
                        setState(() {
                          _selectedStatus = value;
                        });
                      },
                      onApplyStatus: () => _applyStatus(detail),
                      onPickAttachment: _pickAttachment,
                      onCapturePhoto: () => _capturePhoto(detail),
                      onToggleAudioRecording: () =>
                          _toggleAudioRecording(detail),
                      onUploadAttachment: () => _uploadAttachment(detail),
                      onAddNote: () => _addNote(detail),
                      isRecordingAudio: _isRecordingAudio,
                    ),
                    const SizedBox(height: 16),
                    _AttachmentSection(
                      attachments: detail.attachments,
                      openingAttachmentId: _openingAttachmentId,
                      onOpen: _openAttachment,
                      onTranscribe: (attachment) =>
                          _createTranscript(detail, attachment),
                      onReportFromAudio: (attachment) =>
                          _createReportFromAudio(detail, attachment),
                      isBusy: widget.controller.isDetailMutating,
                    ),
                    const SizedBox(height: 16),
                    _ReportSection(
                      detail: detail,
                      reportController: _reportController,
                      isBusy: widget.controller.isDetailMutating,
                      onCreateDraft: () => _createReportDraft(detail),
                      onSave: () => _saveReport(detail, approve: false),
                      onApprove: () => _saveReport(detail, approve: true),
                      onDownloadPdf: () => _downloadReportPdf(detail),
                    ),
                    const SizedBox(height: 16),
                    _CloseSection(
                      detail: detail,
                      closingNoteController: _closingNoteController,
                      resolutionCodeController: _resolutionCodeController,
                      isBusy: widget.controller.isDetailMutating,
                      onClose: () => _closeWorkOrder(detail),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Timeline',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (detail.events.isEmpty)
                      const _EmptyTimeline()
                    else
                      ...detail.events
                          .map((event) => _TimelineItem(event: event)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _syncDraftState(WorkOrderDetail detail) {
    if (_selectedStatus == null || !_statusOptions.contains(_selectedStatus)) {
      _selectedStatus = detail.status;
    }
    _selectedAssignedUserId ??= detail.assignedUserId;
    final latestReport = detail.latestReport;
    if (latestReport != null && _syncedReportId != latestReport.id) {
      _syncedReportId = latestReport.id;
      _reportController.text = latestReport.reportText;
    }
  }

  void _refreshDetail() {
    setState(() {
      _detailFuture = widget.controller.loadDetail(
        widget.workOrderId,
        force: true,
      );
    });
  }

  Future<void> _applyStatus(WorkOrderDetail detail) async {
    final nextStatus = _selectedStatus ?? detail.status;
    if (nextStatus == detail.status) {
      _showSnackBar('Durum zaten ${_statusLabel(nextStatus)}.');
      return;
    }

    final updated = await widget.controller.updateStatus(
      detail.id,
      nextStatus,
    );

    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Durum guncellenemedi.',
        isError: true,
      );
      return;
    }

    setState(() {
      _selectedStatus = updated.status;
    });
    _showSnackBar('Durum ${_statusLabel(updated.status)} olarak guncellendi.');
  }

  Future<void> _assign(WorkOrderDetail detail) async {
    final assignedUserId = _selectedAssignedUserId;
    if (assignedUserId == null || assignedUserId.isEmpty) {
      _showSnackBar('Atanacak teknisyeni sec.', isError: true);
      return;
    }

    if (assignedUserId == detail.assignedUserId) {
      _showSnackBar('Bu is emri zaten secilen teknisyene atanmis.');
      return;
    }

    final updated = await widget.controller.assignWorkOrder(
      detail.id,
      assignedUserId,
    );

    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Atama yapilamadi.',
        isError: true,
      );
      return;
    }

    setState(() {
      _selectedAssignedUserId = updated.assignedUserId;
    });
    _showSnackBar('Is emri teknisyene atandi.');
  }

  Future<void> _addNote(WorkOrderDetail detail) async {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      _showSnackBar('Not alani bos birakilamaz.', isError: true);
      return;
    }

    final updated = await widget.controller.addNote(detail.id, note);
    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Not eklenemedi.',
        isError: true,
      );
      return;
    }

    _noteController.clear();
    _showSnackBar('Not timeline akisina eklendi.');
  }

  Future<void> _pickAttachment() async {
    if (_isPickingAttachment || widget.controller.isDetailMutating) {
      return;
    }

    setState(() {
      _isPickingAttachment = true;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true,
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );

      if (!mounted || result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        _showSnackBar('Dosya okunamadi.', isError: true);
        return;
      }

      if (bytes.length > _maxUploadBytes) {
        _showSnackBar('Dosya boyutu 15 MB sinirini asiyor.', isError: true);
        return;
      }

      final contentType = _resolveContentType(file.name);
      if (contentType == null) {
        _showSnackBar('Desteklenmeyen dosya tipi secildi.', isError: true);
        return;
      }

      setState(() {
        _selectedAttachment = _SelectedAttachment(
          name: file.name,
          bytes: bytes,
          contentType: contentType,
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPickingAttachment = false;
        });
      }
    }
  }

  Future<void> _uploadAttachment(WorkOrderDetail detail) async {
    final attachment = _selectedAttachment;
    if (attachment == null) {
      _showSnackBar('Once bir dosya sec.', isError: true);
      return;
    }

    final updated = await widget.controller.uploadAttachment(
      id: detail.id,
      bytes: attachment.bytes,
      fileName: attachment.name,
      contentType: attachment.contentType,
    );

    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Dosya yuklenemedi.',
        isError: true,
      );
      return;
    }

    setState(() {
      _selectedAttachment = null;
    });
    _showSnackBar('${attachment.name} yuklendi ve ekler listesine eklendi.');
  }

  Future<void> _capturePhoto(WorkOrderDetail detail) async {
    if (widget.controller.isDetailMutating) {
      return;
    }

    final photo = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 78,
      maxWidth: 1800,
    );
    if (photo == null) {
      return;
    }

    final bytes = await photo.readAsBytes();
    final fileName = 'photo-${DateTime.now().millisecondsSinceEpoch}.jpg';
    final updated = await widget.controller.uploadAttachment(
      id: detail.id,
      bytes: bytes,
      fileName: fileName,
      contentType: 'image/jpeg',
    );

    if (!mounted) {
      return;
    }

    _showSnackBar(
      updated == null
          ? widget.controller.errorMessage ?? 'Fotograf yuklenemedi.'
          : 'Fotograf eklendi.',
      isError: updated == null,
    );
  }

  Future<void> _toggleAudioRecording(WorkOrderDetail detail) async {
    if (widget.controller.isDetailMutating) {
      return;
    }

    if (_isRecordingAudio) {
      final path = await _audioRecorder.stop();
      if (!mounted) {
        return;
      }

      setState(() {
        _isRecordingAudio = false;
      });

      if (path == null) {
        _showSnackBar('Ses kaydi alinamadi.', isError: true);
        return;
      }

      final bytes = await XFile(path).readAsBytes();
      final fileName = 'voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
      final updated = await widget.controller.uploadAttachment(
        id: detail.id,
        bytes: bytes,
        fileName: fileName,
        contentType: 'audio/mp4',
      );

      if (!mounted) {
        return;
      }

      _showSnackBar(
        updated == null
            ? widget.controller.errorMessage ?? 'Ses kaydi yuklenemedi.'
            : 'Ses kaydi eklendi.',
        isError: updated == null,
      );
      return;
    }

    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      _showSnackBar('Mikrofon izni gerekli.', isError: true);
      return;
    }

    final directory = await getTemporaryDirectory();
    final path =
        '${directory.path}/servispilot-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 16000,
      ),
      path: path,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isRecordingAudio = true;
    });
    _showSnackBar('Ses kaydi basladi.');
  }

  Future<void> _createTranscript(
    WorkOrderDetail detail,
    WorkOrderAttachment attachment,
  ) async {
    final transcript = await widget.controller.createTranscript(
      workOrderId: detail.id,
      mediaFileId: attachment.id,
    );

    if (!mounted) {
      return;
    }

    if (transcript == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Transkript olusturulamadi.',
        isError: true,
      );
      return;
    }

    _showSnackBar(
      transcript.status == 'completed'
          ? 'Transkript olusturuldu.'
          : transcript.errorMessage ??
              'Transkript saglayicisi yapilandirilmadi.',
      isError: transcript.status != 'completed',
    );
  }

  Future<void> _createReportFromAudio(
    WorkOrderDetail detail,
    WorkOrderAttachment attachment,
  ) async {
    final updated = await widget.controller.createReportFromAudio(
      workOrderId: detail.id,
      mediaFileId: attachment.id,
    );

    if (!mounted) {
      return;
    }

    if (updated == null || updated.latestReport == null) {
      _showSnackBar(
        widget.controller.errorMessage ??
            'Ses kaydindan rapor taslagi olusturulamadi.',
        isError: true,
      );
      return;
    }

    setState(() {
      _syncedReportId = updated.latestReport!.id;
      _reportController.text = updated.latestReport!.reportText;
    });
    _showSnackBar('Ses kaydindan rapor taslagi olusturuldu.');
  }

  Future<void> _generateAiSummary(WorkOrderDetail detail) async {
    final updated = await widget.controller.generateAiExtraction(detail.id);
    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'AI ozeti olusturulamadi.',
        isError: true,
      );
      return;
    }

    _showSnackBar('AI ozeti olusturuldu.');
  }

  Future<void> _createReportDraft(WorkOrderDetail detail) async {
    final updated = await widget.controller.createReportDraft(detail.id);
    if (!mounted) {
      return;
    }

    if (updated == null || updated.latestReport == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Rapor taslagi olusturulamadi.',
        isError: true,
      );
      return;
    }

    setState(() {
      _syncedReportId = updated.latestReport!.id;
      _reportController.text = updated.latestReport!.reportText;
    });
    _showSnackBar('Rapor taslagi olusturuldu.');
  }

  Future<void> _saveReport(
    WorkOrderDetail detail, {
    required bool approve,
  }) async {
    final report = detail.latestReport;
    if (report == null) {
      _showSnackBar('Once rapor taslagi olustur.', isError: true);
      return;
    }

    final text = _reportController.text.trim();
    if (text.isEmpty) {
      _showSnackBar('Rapor metni bos birakilamaz.', isError: true);
      return;
    }

    final updated = await widget.controller.updateReport(
      workOrderId: detail.id,
      reportId: report.id,
      reportText: text,
      approve: approve,
    );

    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Rapor guncellenemedi.',
        isError: true,
      );
      return;
    }

    _showSnackBar(approve ? 'Rapor onaylandi.' : 'Rapor kaydedildi.');
  }

  Future<void> _downloadReportPdf(WorkOrderDetail detail) async {
    final report = detail.latestReport;
    if (report == null) {
      _showSnackBar('Once rapor taslagi olustur.', isError: true);
      return;
    }

    final bytes = await widget.controller.downloadReportPdf(
      workOrderId: detail.id,
      reportId: report.id,
    );
    if (!mounted) {
      return;
    }

    if (bytes == null || bytes.isEmpty) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'PDF indirilemedi.',
        isError: true,
      );
      return;
    }

    final result = await openLocalFile(
      bytes: bytes,
      fileName: 'servis-raporu-${detail.id}.pdf',
    );
    if (!mounted) {
      return;
    }

    _showSnackBar(result.message, isError: !result.success);
  }

  Future<void> _closeWorkOrder(WorkOrderDetail detail) async {
    if (detail.status == 'completed') {
      _showSnackBar('Is emri zaten tamamlanmis.');
      return;
    }

    final closingNote = _closingNoteController.text.trim();
    final resolutionCode = _resolutionCodeController.text.trim();
    if (closingNote.isEmpty || resolutionCode.isEmpty) {
      _showSnackBar('Cozum kodu ve kapanis notu gerekli.', isError: true);
      return;
    }

    final updated = await widget.controller.closeWorkOrder(
      id: detail.id,
      closingNote: closingNote,
      resolutionCode: resolutionCode,
    );

    if (!mounted) {
      return;
    }

    if (updated == null) {
      _showSnackBar(
        widget.controller.errorMessage ?? 'Is emri kapatilamadi.',
        isError: true,
      );
      return;
    }

    setState(() {
      _selectedStatus = updated.status;
    });
    _showSnackBar('Is emri tamamlandi.');
  }

  Future<void> _openAttachment(WorkOrderAttachment attachment) async {
    if (_openingAttachmentId != null) {
      return;
    }

    setState(() {
      _openingAttachmentId = attachment.id;
    });

    try {
      final bytes = await widget.controller.downloadAttachment(attachment.id);
      if (!mounted) {
        return;
      }

      if (bytes == null || bytes.isEmpty) {
        _showSnackBar(
          widget.controller.errorMessage ?? 'Dosya indirilemedi.',
          isError: true,
        );
        return;
      }

      final result = await openLocalFile(
        bytes: bytes,
        fileName: attachment.originalName,
      );

      if (!mounted) {
        return;
      }

      _showSnackBar(result.message, isError: !result.success);
    } finally {
      if (mounted) {
        setState(() {
          _openingAttachmentId = null;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFB91C1C) : null,
        ),
      );
  }

  String? _resolveContentType(String fileName) {
    final parts = fileName.toLowerCase().split('.');
    if (parts.length < 2) {
      return null;
    }

    return switch (parts.last) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'mp3' => 'audio/mpeg',
      'wav' => 'audio/wav',
      'webm' => 'audio/webm',
      'm4a' => 'audio/mp4',
      'pdf' => 'application/pdf',
      _ => null,
    };
  }

  static String _statusLabel(String value) {
    return value.replaceAll('_', ' ').toUpperCase();
  }
}

class _ActionSection extends StatelessWidget {
  const _ActionSection({
    required this.detail,
    required this.controller,
    required this.selectedStatus,
    required this.noteController,
    required this.selectedAttachment,
    required this.isPickingAttachment,
    required this.onStatusChanged,
    required this.onApplyStatus,
    required this.onPickAttachment,
    required this.onCapturePhoto,
    required this.onToggleAudioRecording,
    required this.onUploadAttachment,
    required this.onAddNote,
    required this.isRecordingAudio,
  });

  final WorkOrderDetail detail;
  final WorkOrdersController controller;
  final String selectedStatus;
  final TextEditingController noteController;
  final _SelectedAttachment? selectedAttachment;
  final bool isPickingAttachment;
  final ValueChanged<String?> onStatusChanged;
  final VoidCallback onApplyStatus;
  final Future<void> Function() onPickAttachment;
  final Future<void> Function() onCapturePhoto;
  final Future<void> Function() onToggleAudioRecording;
  final Future<void> Function() onUploadAttachment;
  final Future<void> Function() onAddNote;
  final bool isRecordingAudio;

  @override
  Widget build(BuildContext context) {
    final isBusy = controller.isDetailMutating || isPickingAttachment;

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Durum guncelle',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  items: _WorkOrderDetailScreenState._statusOptions
                      .map(
                        (status) => DropdownMenuItem<String>(
                          value: status,
                          child: Text(
                            _WorkOrderDetailScreenState._statusLabel(status),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: isBusy ? null : onStatusChanged,
                  decoration: const InputDecoration(
                    labelText: 'Yeni durum',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : onApplyStatus,
                    icon: controller.isDetailMutating &&
                            controller.uploadProgress == null
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.autorenew),
                    label: const Text('Durumu uygula'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saha notu',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  enabled: !isBusy,
                  maxLength: 4000,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    hintText: 'Teknisyen notu, saha gozlemi veya yapilan islem',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : onAddNote,
                    icon: const Icon(Icons.note_add_outlined),
                    label: const Text('Notu ekle'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ek dosya yukle',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'JPG, PNG, WEBP, MP3, WAV, WEBM, M4A ve PDF. Maksimum 15 MB.',
                  style: TextStyle(color: Colors.black54, height: 1.5),
                ),
                const SizedBox(height: 14),
                if (selectedAttachment != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedAttachment!.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_AttachmentSection.formatBytes(selectedAttachment!.bytes.length)} - ${selectedAttachment!.contentType}',
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text('Henuz dosya secilmedi.'),
                  ),
                if (controller.uploadProgress != null) ...[
                  const SizedBox(height: 14),
                  LinearProgressIndicator(value: controller.uploadProgress),
                  const SizedBox(height: 6),
                  Text(
                    'Yukleniyor: ${(controller.uploadProgress! * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy ? null : onPickAttachment,
                        icon: isPickingAttachment
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.attach_file),
                        label: const Text('Dosya sec'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: isBusy || selectedAttachment == null
                            ? null
                            : onUploadAttachment,
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: const Text('Yukle'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy ? null : onCapturePhoto,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Foto cek'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: isBusy ? null : onToggleAudioRecording,
                        icon: Icon(
                          isRecordingAudio
                              ? Icons.stop_circle_outlined
                              : Icons.mic_none_outlined,
                        ),
                        label:
                            Text(isRecordingAudio ? 'Kaydi bitir' : 'Ses al'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AssignmentSection extends StatelessWidget {
  const _AssignmentSection({
    required this.assignableUsers,
    required this.selectedAssignedUserId,
    required this.isBusy,
    required this.onChanged,
    required this.onAssign,
  });

  final List<AssignableUser> assignableUsers;
  final String? selectedAssignedUserId;
  final bool isBusy;
  final ValueChanged<String?> onChanged;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Teknisyen atama',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: selectedAssignedUserId,
              decoration: const InputDecoration(
                labelText: 'Teknisyen sec',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Teknisyen sec'),
                ),
                ...assignableUsers.map(
                  (user) => DropdownMenuItem<String?>(
                    value: user.id,
                    child: Text(user.fullName),
                  ),
                ),
              ],
              onChanged: isBusy ? null : onChanged,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isBusy ? null : onAssign,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Atamayi uygula'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentSection extends StatelessWidget {
  const _AttachmentSection({
    required this.attachments,
    required this.openingAttachmentId,
    required this.onOpen,
    required this.onTranscribe,
    required this.onReportFromAudio,
    required this.isBusy,
  });

  final List<WorkOrderAttachment> attachments;
  final String? openingAttachmentId;
  final Future<void> Function(WorkOrderAttachment attachment) onOpen;
  final Future<void> Function(WorkOrderAttachment attachment) onTranscribe;
  final Future<void> Function(WorkOrderAttachment attachment) onReportFromAudio;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ekler',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (attachments.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Bu is emrine eklenmis dosya bulunmuyor.',
                ),
              )
            else
              ...attachments.map(
                (attachment) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AttachmentCard(
                    attachment: attachment,
                    isOpening: openingAttachmentId == attachment.id,
                    onOpen: () => onOpen(attachment),
                    onTranscribe: attachment.fileType == 'audio'
                        ? () => onTranscribe(attachment)
                        : null,
                    onReportFromAudio: attachment.fileType == 'audio'
                        ? () => onReportFromAudio(attachment)
                        : null,
                    isBusy: isBusy,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '$bytes B';
  }
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({
    required this.attachment,
    required this.isOpening,
    required this.onOpen,
    required this.onTranscribe,
    required this.onReportFromAudio,
    required this.isBusy,
  });

  final WorkOrderAttachment attachment;
  final bool isOpening;
  final VoidCallback onOpen;
  final VoidCallback? onTranscribe;
  final VoidCallback? onReportFromAudio;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final accent = switch (attachment.fileType) {
      'image' => const Color(0xFF2563EB),
      'audio' => const Color(0xFF7C3AED),
      'pdf' => const Color(0xFFD97706),
      _ => const Color(0xFF475569),
    };
    final icon = switch (attachment.fileType) {
      'image' => Icons.image_outlined,
      'audio' => Icons.graphic_eq,
      'pdf' => Icons.picture_as_pdf_outlined,
      _ => Icons.insert_drive_file_outlined,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.originalName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${attachment.contentType} - ${_AttachmentSection.formatBytes(attachment.sizeBytes)}',
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Text(
                  _TimelineItem.formatDate(attachment.createdAt),
                  style: const TextStyle(
                    color: Colors.black45,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.tonalIcon(
                onPressed: isOpening ? null : onOpen,
                icon: isOpening
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.open_in_new),
                label: const Text('Ac'),
              ),
              if (onTranscribe != null) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onTranscribe,
                  icon: const Icon(Icons.record_voice_over_outlined),
                  label: const Text('Transkript'),
                ),
              ],
              if (onReportFromAudio != null) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: isBusy ? null : onReportFromAudio,
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Rapora cevir'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({
    required this.message,
    required this.color,
    required this.background,
  });

  final String message;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: color),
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

class _HeroSummary extends StatelessWidget {
  const _HeroSummary({required this.detail});

  final WorkOrderDetail detail;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (detail.status) {
      'open' => const Color(0xFF2563EB),
      'assigned' => const Color(0xFF7C3AED),
      'in_progress' => const Color(0xFFEA580C),
      'completed' => const Color(0xFF059669),
      _ => const Color(0xFF0F766E),
    };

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 52,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  detail.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: const Color(0xFF111827),
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            detail.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF4B5563),
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SummaryChip(
                label: detail.status.replaceAll('_', ' ').toUpperCase(),
                color: statusColor,
              ),
              _SummaryChip(
                label: detail.priority.toUpperCase(),
                color: const Color(0xFF111827),
              ),
              _SummaryChip(
                label: detail.assignedTechnicianName ?? 'Atama yok',
                filled: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    this.color = const Color(0xFF111827),
    this.filled = true,
  });

  final String label;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: filled ? color : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(999),
        border: filled ? null : Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: filled ? Colors.white : const Color(0xFF111827),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _NextStepPanel extends StatelessWidget {
  const _NextStepPanel({
    required this.detail,
    required this.isBusy,
    required this.isRecordingAudio,
    required this.onGenerateAi,
    required this.onCreateReport,
    required this.onCapturePhoto,
    required this.onToggleAudioRecording,
  });

  final WorkOrderDetail detail;
  final bool isBusy;
  final bool isRecordingAudio;
  final VoidCallback onGenerateAi;
  final VoidCallback onCreateReport;
  final Future<void> Function() onCapturePhoto;
  final Future<void> Function() onToggleAudioRecording;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hizli islemler',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 3.2,
              children: [
                _QuickActionButton(
                  label: detail.aiSummary == null ? 'AI ozeti' : 'AI yenile',
                  icon: Icons.auto_awesome_outlined,
                  onPressed: isBusy ? null : onGenerateAi,
                ),
                _QuickActionButton(
                  label: detail.latestReport == null
                      ? 'Rapor taslagi'
                      : 'Rapor yenile',
                  icon: Icons.description_outlined,
                  onPressed: isBusy ? null : onCreateReport,
                ),
                _QuickActionButton(
                  label: 'Foto cek',
                  icon: Icons.photo_camera_outlined,
                  onPressed: isBusy ? null : onCapturePhoto,
                ),
                _QuickActionButton(
                  label: isRecordingAudio ? 'Kaydi bitir' : 'Ses al',
                  icon: isRecordingAudio
                      ? Icons.stop_circle_outlined
                      : Icons.mic_none_outlined,
                  onPressed: isBusy ? null : onToggleAudioRecording,
                  emphasized: isRecordingAudio,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.emphasized = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return emphasized
        ? FilledButton(onPressed: onPressed, child: child)
        : OutlinedButton(onPressed: onPressed, child: child);
  }
}

class _WorkOrderMeta extends StatelessWidget {
  const _WorkOrderMeta({required this.detail});

  final WorkOrderDetail detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Is emri ozeti',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetaPill(label: 'Status: ${detail.status.toUpperCase()}'),
                _MetaPill(label: 'Oncelik: ${detail.priority.toUpperCase()}'),
                _MetaPill(label: 'Kaynak: ${detail.source.toUpperCase()}'),
                _MetaPill(label: 'Musteri: ${detail.customerName}'),
                _MetaPill(label: 'Lokasyon: ${detail.locationName}'),
                _MetaPill(
                  label: 'Atanan: ${detail.assignedTechnicianName ?? 'Yok'}',
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (detail.dueAt != null)
              Text(
                'Termin: ${_TimelineItem.formatDate(detail.dueAt!)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              )
            else
              const Text(
                'Termin atanmamis.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 10),
            Text(
              'Acilis: ${_TimelineItem.formatDate(detail.openedAt)}',
              style: const TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiSummarySection extends StatelessWidget {
  const _AiSummarySection({
    required this.detail,
    required this.isBusy,
    required this.onGenerate,
  });

  final WorkOrderDetail detail;
  final bool isBusy;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final summary = detail.aiSummary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'AI onerileri',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: isBusy ? null : onGenerate,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Olustur'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (summary == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('AI onerisi henuz olusturulmadi.'),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetaPill(label: 'Tip: ${summary.issueType}'),
                  _MetaPill(label: 'Oncelik: ${summary.priority}'),
                  _MetaPill(label: 'Cihaz: ${summary.assetText}'),
                ],
              ),
              const SizedBox(height: 12),
              Text(summary.summaryText),
              if (summary.requiredParts.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Parca / malzeme onerisi',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(summary.requiredParts),
              ],
              if (summary.followUpActions.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Takip aksiyonlari',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  summary.followUpActions,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportSection extends StatelessWidget {
  const _ReportSection({
    required this.detail,
    required this.reportController,
    required this.isBusy,
    required this.onCreateDraft,
    required this.onSave,
    required this.onApprove,
    required this.onDownloadPdf,
  });

  final WorkOrderDetail detail;
  final TextEditingController reportController;
  final bool isBusy;
  final VoidCallback onCreateDraft;
  final VoidCallback onSave;
  final VoidCallback onApprove;
  final VoidCallback onDownloadPdf;

  @override
  Widget build(BuildContext context) {
    final report = detail.latestReport;
    final hasReport = report != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Servis raporu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (hasReport) _MetaPill(label: report.status.toUpperCase()),
              ],
            ),
            const SizedBox(height: 12),
            if (!hasReport) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('Rapor taslagi henuz olusturulmadi.'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isBusy ? null : onCreateDraft,
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Rapor taslagi olustur'),
                ),
              ),
            ] else ...[
              TextField(
                controller: reportController,
                enabled: !isBusy && !report.isApproved,
                minLines: 8,
                maxLines: 16,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Rapor metni',
                ),
              ),
              if (report.approvedAt != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Onay: ${_TimelineItem.formatDate(report.approvedAt!)}',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isBusy || report.isApproved ? null : onSave,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Kaydet'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isBusy || report.isApproved ? null : onApprove,
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('Onayla'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onDownloadPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF indir / ac'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CloseSection extends StatelessWidget {
  const _CloseSection({
    required this.detail,
    required this.closingNoteController,
    required this.resolutionCodeController,
    required this.isBusy,
    required this.onClose,
  });

  final WorkOrderDetail detail;
  final TextEditingController closingNoteController;
  final TextEditingController resolutionCodeController;
  final bool isBusy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isCompleted = detail.status == 'completed';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Is emrini kapat',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (isCompleted)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  detail.closedAt == null
                      ? 'Is emri tamamlanmis.'
                      : 'Tamamlanma: ${_TimelineItem.formatDate(detail.closedAt!)}',
                ),
              )
            else ...[
              TextField(
                controller: resolutionCodeController,
                enabled: !isBusy,
                decoration: const InputDecoration(
                  labelText: 'Cozum kodu',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: closingNoteController,
                enabled: !isBusy,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Kapanis notu',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isBusy ? null : onClose,
                  icon: const Icon(Icons.task_alt_outlined),
                  label: const Text('Tamamlandi olarak kapat'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7EB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF111827),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  const _EmptyTimeline();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Text(
        'Timeline kaydi henuz olusmamis.',
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.event});

  final WorkOrderEvent event;

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor(event.eventType);
    final icon = _eventIcon(event.eventType);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.eventType.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(event.note),
                  const SizedBox(height: 10),
                  Text(
                    '${event.actorName ?? 'Sistem'} - ${formatDate(event.createdAt)}',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static IconData _eventIcon(String eventType) {
    return switch (eventType) {
      'created' => Icons.play_circle_outline,
      'assigned' => Icons.person_pin_circle_outlined,
      'status_changed' => Icons.sync_alt,
      'note_added' => Icons.sticky_note_2_outlined,
      'attachment_added' => Icons.attach_file,
      'closed' => Icons.task_alt,
      _ => Icons.bolt,
    };
  }

  static Color _accentColor(String eventType) {
    return switch (eventType) {
      'created' => const Color(0xFF2563EB),
      'assigned' => const Color(0xFF7C3AED),
      'status_changed' => const Color(0xFFEA580C),
      'note_added' => const Color(0xFF0F766E),
      'attachment_added' => const Color(0xFFD97706),
      'closed' => const Color(0xFF059669),
      _ => const Color(0xFF475569),
    };
  }

  static String formatDate(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }
}

class _SelectedAttachment {
  const _SelectedAttachment({
    required this.name,
    required this.bytes,
    required this.contentType,
  });

  final String name;
  final Uint8List bytes;
  final String contentType;
}
