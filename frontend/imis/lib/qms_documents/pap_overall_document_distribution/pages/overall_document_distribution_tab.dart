import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:imis/common_services/common_service.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/qms_documents/office_document_distribution/services/office_head_service.dart';
import 'package:imis/qms_documents/pap_overall_document_distribution/models/overall_document_distribution_list.dart';
import 'package:imis/qms_documents/pap_overall_document_distribution/models/pap_overall_document_distribution.dart';
import 'package:imis/qms_documents/print_preview/office_distribution_print_preview.dart';
import 'package:motion_toast/motion_toast.dart';

class OverallDistributionOffice {
  final int id;
  final String name;
  const OverallDistributionOffice({required this.id, required this.name});
}

class OverallDocumentDistributionTab extends StatefulWidget {
  final int? procedureId;
  final String formCode;
  final String Function() documentCode;
  final String Function() documentTitle;
  final List<OverallDistributionOffice> offices;
  final Future<PapOverAllDocucmentDistribution?> Function(int procedureId)
  onLoad;
  final Future<PapOverAllDocucmentDistribution> Function(
    PapOverAllDocucmentDistribution doc,
  )
  onSave;

  const OverallDocumentDistributionTab({
    super.key,
    required this.procedureId,
    required this.documentCode,
    required this.documentTitle,
    required this.onLoad,
    required this.onSave,
    this.offices = const [],
    this.formCode = '',
  });

  @override
  State<OverallDocumentDistributionTab> createState() =>
      OverallDocumentDistributionTabState();
}

class OverallDocumentDistributionTabState
    extends State<OverallDocumentDistributionTab> {
  static const _fNo = 2;
  static const _fOffice = 7;
  static const _fHolder = 7;
  static const double _actionW = 44;
  static const double _minTableW = 1200;

  PapOverAllDocucmentDistribution? _doc;
  List<_DistRow> _rows = [];
  final List<_DistRow> _removed = [];
  DateTime? _postingDate;
  bool _controlled = true;
  bool _master = true;

  bool _loading = false;
  bool _saving = false;
  bool _dirty = false;
  String? _error;
  bool get dirty => _dirty;

  final _headService = OfficeHeadService(Dio());
  final Map<String, String> _holderNames = {};
  final _common = CommonService(Dio());
  List<OverallDistributionOffice> _offices = [];
  bool _officesLoading = false;

  List<OverallDistributionOffice> get _officeOptions =>
      _offices.isNotEmpty ? _offices : widget.offices;

  Future<void> _loadOffices() async {
    setState(() => _officesLoading = true);
    try {
      final list = await _common.fetchAlloffices();
      if (!mounted) return;

      final byId = <int, OverallDistributionOffice>{};
      for (final o in list) {
        final id = o.id;
        byId[id] = OverallDistributionOffice(id: id, name: (o.name).trim());
      }
      final sorted =
          byId.values.toList()..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );

      setState(() => _offices = sorted);
    } catch (e) {
      debugPrint('Load offices failed: $e');
    } finally {
      if (mounted) setState(() => _officesLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadOffices();
    if (widget.procedureId != null) reload();
  }

  @override
  void didUpdateWidget(covariant OverallDocumentDistributionTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.procedureId != widget.procedureId &&
        widget.procedureId != null) {
      reload();
    }
  }

  @override
  void dispose() {
    _disposeRows();
    super.dispose();
  }

  void _disposeRows() {
    for (final r in _rows) {
      r.dispose();
    }
    for (final r in _removed) {
      r.dispose();
    }
    _rows = [];
    _removed.clear();
  }

  DateTime? _validDate(DateTime? d) => (d == null || d.year < 2000) ? null : d;

  Future<void> reload() async {
    final pid = widget.procedureId;
    if (pid == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.onLoad(pid);
      if (!mounted) return;
      _disposeRows();
      setState(() {
        _doc = d;
        _postingDate = _validDate(d?.postingDate);
        _controlled = d?.isControlledCopy ?? true;
        _master = d?.isMasterCopy ?? true;
        _rows = [
          for (final e
              in (d?.overAllDocumentDistributionList ??
                  const <OverAllDocumentDistributionList>[]))
            if (!e.isDeleted) _DistRow.fromModel(e, _validDate),
        ];
        _dirty = false;
        _loadHolderNames();
      });
    } catch (e) {
      debugPrint('Overall distribution load failed: $e');
      if (mounted) {
        setState(() => _error = 'Failed to load distribution list');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addRow() => setState(() {
    _rows.add(_DistRow());
    _dirty = true;
  });

  void _removeRow(int i) => setState(() {
    final r = _rows.removeAt(i);
    if (r.source != null) {
      _removed.add(r);
    } else {
      r.dispose();
    }
    _dirty = true;
  });

  String? _validate() {
    for (var i = 0; i < _rows.length; i++) {
      if ((_rows[i].userId ?? '').trim().isEmpty) {
        return 'Copy ${i + 1}: Copy Holder is required';
      }
    }
    return null;
  }

  void _printPreview() {
    String officeName(int? id) {
      final match = _officeOptions.where((o) => o.id == id);
      return match.isEmpty ? '' : match.first.name;
    }

    DistributionPrintPreview.open(
      DistributionPrintData(
        documentCode: widget.documentCode(),
        documentTitle: widget.documentTitle(),
        formCode: widget.formCode,
        rows: [
          for (var i = 0; i < _rows.length; i++)
            DistributionPrintRow(
              copyNo: '${i + 1}',
              office: officeName(_rows[i].officeId),
              holderName: _holderNames[_rows[i].userId] ?? '',
              issuanceDate: _rows[i].issuanceDate,
              issuanceRevision: _rows[i].issuanceRev.text,
              retrievalDate: _rows[i].retrievalDate,
              retrievalRevision: _rows[i].retrievalRev.text,
            ),
        ],
      ),
    );
  }

  Future<void> save() async {
    if (_saving || widget.procedureId == null) return;

    final err = _validate();
    if (err != null) {
      MotionToast.error(
        title: const Text('Incomplete Row'),
        description: Text(err),
        toastAlignment: Alignment.center,
      ).show(context);
      return;
    }

    setState(() => _saving = true);
    try {
      final parentId = _doc?.id ?? 0;
      final payload = PapOverAllDocucmentDistribution(
        id: parentId,
        isDeleted: false,
        rowVersion: _doc?.rowVersion,
        policyAndProcedureId: widget.procedureId,
        policyAndProcedureTitle: widget.documentTitle(),
        postingDate: _postingDate ?? DateTime.now(),
        isControlledCopy: _controlled,
        isMasterCopy: _master,
        overAllDocumentDistributionList: [
          for (final r in _rows) r.toModel(parentId),
          for (final r in _removed) r.toModel(parentId, deleted: true),
        ],
      );

      await widget.onSave(payload);

      if (!mounted) return;
      MotionToast.success(
        title: const Text('Success'),
        description: const Text('Distribution list saved'),
        toastAlignment: Alignment.center,
      ).show(context);
      await reload();
    } catch (e) {
      if (!mounted) return;
      MotionToast.error(
        title: const Text('Failed to Save'),
        description: Text('$e', maxLines: 3, overflow: TextOverflow.ellipsis),
        toastAlignment: Alignment.center,
      ).show(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickOffice(_DistRow r) async {
    final options = _officeOptions;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) {
        String q = '';
        return StatefulBuilder(
          builder: (ctx, setS) {
            final list =
                options
                    .where(
                      (o) => o.name.toLowerCase().contains(q.toLowerCase()),
                    )
                    .toList();
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 420,
                  maxHeight: 480,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        autofocus: true,
                        onChanged: (v) => setS(() => q = v.trim()),
                        style: GoogleFonts.plusJakartaSans(fontSize: 12),
                        decoration: _dec(
                          hint: 'Search office…',
                          suffix: const Icon(Icons.search, size: 18),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    Expanded(
                      child:
                          list.isEmpty
                              ? Center(
                                child: Text(
                                  'No office found',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              )
                              : ListView.builder(
                                itemCount: list.length,
                                itemBuilder: (_, i) {
                                  final o = list[i];
                                  final sel = o.id == r.officeId;
                                  return ListTile(
                                    dense: true,
                                    selected: sel,
                                    selectedTileColor: primaryColor.withAlpha(
                                      25,
                                    ),
                                    title: Text(
                                      o.name,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight:
                                            sel
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                      ),
                                    ),
                                    trailing:
                                        sel
                                            ? Icon(
                                              Icons.check,
                                              size: 16,
                                              color: primaryColor,
                                            )
                                            : null,
                                    onTap: () => Navigator.pop(ctx, o.id),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked == null) return;
    setState(() {
      r.officeId = picked;
      _dirty = true;
    });
    await _applyOfficeHead(r, picked);
  }

  Future<void> _applyOfficeHead(_DistRow r, int officeId) async {
    try {
      final h = await _headService.getOfficeHead(officeId);
      if (!mounted || r.officeId != officeId) return;

      if (h == null) {
        setState(() {
          r.userId = null;
        });
        MotionToast.warning(
          title: const Text('No Office Head'),
          description: const Text('This office has no assigned head.'),
          toastAlignment: Alignment.center,
        ).show(context);
        return;
      }

      setState(() {
        r.userId = h.userId;
        _holderNames[h.userId] = h.fullName;
        _dirty = true;
      });
    } catch (e) {
      debugPrint('Fetch office head failed: $e');
      if (!mounted) return;
      MotionToast.error(
        title: const Text('Failed'),
        description: const Text('Could not load the office head.'),
        toastAlignment: Alignment.center,
      ).show(context);
    }
  }

  Future<void> _loadHolderNames() async {
    final ids = _rows.map((r) => r.officeId).whereType<int>().toSet();
    await Future.wait(
      ids.map((id) async {
        try {
          final h = await _headService.getOfficeHead(id);
          if (h != null) _holderNames[h.userId] = h.fullName;
        } catch (_) {}
      }),
    );
    if (mounted) setState(() {});
  }

  OutlineInputBorder _outline(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: c),
  );

  InputDecoration _dec({String? hint, Widget? suffix}) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade500),
    isDense: true,
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    border: _outline(Colors.grey.shade300),
    enabledBorder: _outline(Colors.grey.shade300),
    focusedBorder: _outline(primaryColor),
  );

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );

  Widget _locked() => _card(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, size: 40, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            'Overall Distribution Masterlist is locked',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "You can't use this form yet. Save the document first to unlock it.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    ),
  );

  Widget _info(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      const SizedBox(height: 4),
      Text(
        value.trim().isEmpty ? '—' : value.trim(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );

  Widget _hCell(String t, int flex, {bool blank = false}) => Expanded(
    flex: flex,
    child: Container(
      height: 34,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border.all(color: Colors.grey.shade300, width: 0.6),
      ),
      child:
          blank
              ? null
              : Text(
                t,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
    ),
  );

  Widget _tableHeader() {
    return Column(
      children: [
        Row(
          children: [
            _hCell('Copy No.', _fNo),
            _hCell('Office', _fOffice),
            _hCell('Copy Holder', _fHolder),
            const SizedBox(width: _actionW),
          ],
        ),
        Row(
          children: [
            _hCell('', _fNo, blank: true),
            _hCell('', _fOffice, blank: true),
            _hCell('', _fHolder, blank: true),
            const SizedBox(width: _actionW),
          ],
        ),
      ],
    );
  }

  Widget _holderCell(_DistRow r) {
    final id = r.userId;
    final name = (id == null || id.isEmpty) ? null : (_holderNames[id] ?? id);
    return InputDecorator(
      decoration: _dec(),
      child: Text(
        name ?? 'Auto (office head)',
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          color: name == null ? Colors.grey.shade500 : Colors.black87,
        ),
      ),
    );
  }

  Widget _officeCell(_DistRow r) {
    final options = _officeOptions;

    if (options.isEmpty) {
      return InputDecorator(
        decoration: _dec(),
        child: Text(
          _officesLoading
              ? 'Loading offices…'
              : (r.officeId == null ? '—' : 'Office #${r.officeId}'),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      );
    }

    final cur = r.officeId;
    final match = options.where((o) => o.id == cur);
    final label =
        cur == null
            ? 'Select office…'
            : (match.isNotEmpty ? match.first.name : 'Office #$cur');

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _pickOffice(r),
      child: InputDecorator(
        decoration: _dec(suffix: const Icon(Icons.arrow_drop_down, size: 20)),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: cur == null ? Colors.grey.shade500 : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _dataRow(int i) {
    final r = _rows[i];
    const gap = SizedBox(width: 6);
    return Row(
      key: ObjectKey(r),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: _fNo,
          child: Center(
            child: Text(
              '${i + 1}',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Expanded(flex: _fOffice, child: _officeCell(r)),
        gap,
        Expanded(flex: _fHolder, child: _holderCell(r)),
        gap,
        SizedBox(
          width: _actionW,
          child: IconButton(
            tooltip: 'Remove row',
            icon: Icon(
              Icons.delete_outline,
              size: 20,
              color: Colors.red.shade400,
            ),
            onPressed: () => _removeRow(i),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.procedureId == null) return _locked();

    if (_loading) {
      return _card(
        child: const Center(
          child: CircularProgressIndicator(color: primaryColor),
        ),
      );
    }

    if (_error != null) {
      return _card(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: reload, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Overall Distribution Masterlist',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _addRow,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Copy', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _officesLoading ? null : _printPreview,
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text(
                  'Print Preview',
                  style: TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _saving ? null : save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child:
                    _saving
                        ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Text('Save', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 32,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(width: 160, child: _info('Code', widget.documentCode())),
              SizedBox(
                width: 320,
                child: _info('Document Title', widget.documentTitle()),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: Colors.grey.shade200),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final w = math.max(c.maxWidth, _minTableW);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: w,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _tableHeader(),
                        const SizedBox(height: 10),
                        Expanded(
                          child:
                              _rows.isEmpty
                                  ? Center(
                                    child: Text(
                                      'No copies yet. Click "Add Copy" to start.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  )
                                  : ListView.separated(
                                    itemCount: _rows.length,
                                    separatorBuilder:
                                        (_, __) => const SizedBox(height: 10),
                                    itemBuilder: (_, i) => _dataRow(i),
                                  ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DistRow {
  final OverAllDocumentDistributionList? source;
  String? userId;
  int? officeId;
  DateTime? issuanceDate;
  DateTime? retrievalDate;
  final TextEditingController issuanceRev;
  final TextEditingController retrievalRev;

  _DistRow({
    this.source,
    this.userId,
    this.officeId,
    this.issuanceDate,
    this.retrievalDate,
  }) : issuanceRev = TextEditingController(
         text: source?.issuanceRevision ?? '',
       ),
       retrievalRev = TextEditingController(
         text: source?.vretrievalRevision ?? '',
       );

  factory _DistRow.fromModel(
    OverAllDocumentDistributionList m,
    DateTime? Function(DateTime?) validDate,
  ) => _DistRow(
    source: m,
    userId: m.copyHolderUserId,
    officeId: m.officeId,
    issuanceDate: validDate(m.issuanceDate),
    retrievalDate: validDate(m.retrievalDate),
  );

  OverAllDocumentDistributionList toModel(
    int parentId, {
    bool deleted = false,
  }) {
    final m = OverAllDocumentDistributionList(
      id: source?.id ?? 0,
      isDeleted: deleted,
      policyAndProcedureOverAllDocumentsDistributionId:
          source?.policyAndProcedureOverAllDocumentsDistributionId ?? parentId,
      copyHolderUserId: userId,
      officeId: officeId,
      issuanceDate: issuanceDate,
      issuanceRevision: issuanceRev.text.trim(),
      retrievalDate: retrievalDate,
      vretrievalRevision: retrievalRev.text.trim(),
    );
    m.rowVersion = source?.rowVersion;
    return m;
  }

  void dispose() {
    issuanceRev.dispose();
    retrievalRev.dispose();
  }
}
