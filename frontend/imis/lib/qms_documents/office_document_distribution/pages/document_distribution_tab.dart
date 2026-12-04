import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:imis/common_services/common_service.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/qms_documents/office_document_distribution/models/office_document_distribution.dart';
import 'package:imis/qms_documents/office_document_distribution/models/policy_and_procedure_office_document.dart';
import 'package:imis/qms_documents/office_document_distribution/services/office_document_distribution_service.dart';
import 'package:imis/qms_documents/office_document_distribution/services/office_head_service.dart';
import 'package:imis/qms_documents/print_preview/office_distribution_print_preview.dart';
import 'package:intl/intl.dart';
import 'package:motion_toast/motion_toast.dart';

class DistributionHolder {
  final String userId;
  final String name;
  final int? officeId;
  const DistributionHolder({
    required this.userId,
    required this.name,
    this.officeId,
  });
}

class DistributionOffice {
  final int id;
  final String name;
  const DistributionOffice({required this.id, required this.name});
}

class DocumentDistributionTab extends StatefulWidget {
  final int? procedureId;
  final String Function() documentCode;
  final String Function() documentTitle;
  final DateTime? Function() effectivityDate;
  final String Function() revision;
  final List<DistributionHolder> holders;

  final List<DistributionOffice> offices;
  final Future<PolicyAndProcedureOfficeDocument?> Function(int procedureId)
  onLoad;
  final Future<PolicyAndProcedureOfficeDocument> Function(
    PolicyAndProcedureOfficeDocument doc,
  )
  onSave;

  const DocumentDistributionTab({
    super.key,
    required this.procedureId,
    required this.documentCode,
    required this.documentTitle,
    required this.effectivityDate,
    required this.revision,
    required this.onLoad,
    required this.onSave,
    this.holders = const [],
    this.offices = const [],
  });

  @override
  State<DocumentDistributionTab> createState() =>
      DocumentDistributionTabState();
}

class DocumentDistributionTabState extends State<DocumentDistributionTab> {
  static const _fNo = 2;
  static const _fHolder = 7;
  static const _fOffice = 7;
  static const _fDate = 4;
  static const _fRev = 3;
  // static const _fSig = 4;
  static const double _actionW = 44;
  static const double _minTableW = 1200;

  PolicyAndProcedureOfficeDocument? _doc;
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
  final _documentDistribution = OfficeDocumentDistributionService(Dio());
  final _headService = OfficeHeadService(Dio());
  final Map<String, String> _holderNames = {};
  final _common = CommonService(Dio());
  List<DistributionOffice> _offices = [];
  bool _officesLoading = false;

  List<DistributionOffice> get _officeOptions =>
      _offices.isNotEmpty ? _offices : widget.offices;

  Future<void> _loadOffices() async {
    setState(() => _officesLoading = true);
    try {
      final list = await _common.fetchAlloffices();
      if (!mounted) return;

      final byId = <int, DistributionOffice>{};
      for (final o in list) {
        final id = o.id;
        byId[id] = DistributionOffice(id: id, name: (o.name).trim());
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
  void didUpdateWidget(covariant DocumentDistributionTab oldWidget) {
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
              in (d?.officeDocumentDistributionList ??
                  const <OfficeDocumentDistribution>[]))
            if (!e.isDeleted) _DistRow.fromModel(e, _validDate),
        ];
        _dirty = false;
        _loadHolderNames();
      });
    } catch (e) {
      debugPrint('Distribution load failed: $e');
      if (mounted) {
        setState(() => _error = 'Failed to load distribution list');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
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

  Future<DateTime?> _pick(DateTime? current) {
    return showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
  }

  String? _validate() {
    for (var i = 0; i < _rows.length; i++) {
      if ((_rows[i].userId ?? '').trim().isEmpty) {
        return 'Copy ${i + 1}: Copy Holder is required';
      }
    }
    return null;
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
      final payload = PolicyAndProcedureOfficeDocument(
        id: parentId,
        isDeleted: false,
        rowVersion: _doc?.rowVersion,
        policyAndProcedureId: widget.procedureId,
        postingDate: _postingDate ?? DateTime.now(),
        isControlledCopy: _controlled,
        isMasterCopy: _master,
        officeDocumentDistributionList: [
          for (final r in _rows)
            r.toModel(
              parentId,
              effectivity: widget.effectivityDate(),
              revision: widget.revision(),
            ),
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

  void _printPreview() {
    String officeName(int? id) {
      if (id == null) return '';
      final match = _officeOptions.where((o) => o.id == id);
      return match.isNotEmpty ? match.first.name : '';
    }

    String holderName(String? userId) {
      if (userId == null || userId.isEmpty) return '';
      final match = widget.holders.where((h) => h.userId == userId);
      if (match.isNotEmpty) return match.first.name;
      return _holderNames[userId] ?? '';
    }

    DistributionPrintPreview.open(
      DistributionPrintData(
        documentCode: widget.documentCode(),
        documentTitle: widget.documentTitle(),
        rows: [
          for (var i = 0; i < _rows.length; i++)
            DistributionPrintRow(
              copyNo: '${i + 1}',
              office: officeName(_rows[i].officeId),
              holderName: holderName(_rows[i].userId),
              issuanceDate: widget.effectivityDate() ?? _rows[i].issuanceDate,
              issuanceRevision:
                  widget.revision().trim().isNotEmpty
                      ? widget.revision()
                      : _rows[i].issuanceRev.text,
              retrievalDate: _rows[i].retrievalDate,
              retrievalRevision: _rows[i].retrievalRev.text,
            ),
        ],
      ),
    );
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
          r.holderText.text = '';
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
        r.holderText.text = h.userId;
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

  // para lumabas ang pangalan ng mga existing rows pagka-load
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
            'Document Distribution List is locked',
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

  Widget _postingDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Posting Date',
          style: TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () async {
            final d = await _pick(_postingDate);
            if (d == null) return;
            setState(() {
              _postingDate = d;
              _dirty = true;
            });
          },
          child: InputDecorator(
            decoration: _dec(
              suffix: const Icon(Icons.calendar_today_outlined, size: 16),
            ),
            child: Text(
              _postingDate == null
                  ? 'Select date'
                  : DateFormat('MMM d, y').format(_postingDate!),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color:
                    _postingDate == null
                        ? Colors.grey.shade500
                        : Colors.black87,
              ),
            ),
          ),
        ),
      ],
    );
  }

  //Dont delete//
  // Widget _check(String label, bool value, ValueChanged<bool> onChanged) {
  //   return Row(
  //     mainAxisSize: MainAxisSize.min,
  //     children: [
  //       Checkbox(
  //         value: value,
  //         activeColor: primaryColor,
  //         visualDensity: VisualDensity.compact,
  //         onChanged: (v) {
  //           onChanged(v ?? false);
  //           _markDirty();
  //         },
  //       ),
  //       Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12)),
  //     ],
  //   );
  // }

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
            // _hCell('Issuance', _fDate + _fRev),
            // _hCell('Retrieval', _fDate + _fRev),
            const SizedBox(width: _actionW),
          ],
        ),
        Row(
          children: [
            _hCell('', _fNo, blank: true),
            _hCell('', _fOffice, blank: true),
            _hCell('', _fHolder, blank: true),
            // _hCell('Date', _fDate),
            // _hCell('Revision', _fRev),
            // // _hCell('Signature', _fSig),
            // _hCell('Date', _fDate),
            // _hCell('Revision', _fRev),
            // _hCell('Signature', _fSig),
            const SizedBox(width: _actionW),
          ],
        ),
      ],
    );
  }

  Widget _dateCell(DateTime? value, ValueChanged<DateTime> onPicked) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        final d = await _pick(value);
        if (d == null) return;
        onPicked(d);
        setState(() => _dirty = true);
      },
      child: InputDecorator(
        decoration: _dec(),
        child: Text(
          value == null ? 'Select' : DateFormat('MMM d, y').format(value),
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: value == null ? Colors.grey.shade500 : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _revCell(TextEditingController c) => TextField(
    controller: c,
    onChanged: (_) => _markDirty(),
    style: GoogleFonts.plusJakartaSans(fontSize: 12),
    decoration: _dec(hint: 'e.g. 00'),
  );

  //Dont delete
  // Widget _sigCell() => Container(
  //   height: 40,
  //   decoration: BoxDecoration(
  //     color: Colors.grey.shade50,
  //     borderRadius: BorderRadius.circular(8),
  //     border: Border.all(color: Colors.grey.shade300),
  //   ),
  // );

  Widget _holderCell(_DistRow r) {
    if (widget.holders.isEmpty) {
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

    final items = <DropdownMenuItem<String>>[
      for (final h in widget.holders)
        DropdownMenuItem<String>(
          value: h.userId,
          child: Text(h.name, overflow: TextOverflow.ellipsis),
        ),
    ];
    final cur = r.userId;
    final hasCur = cur != null && cur.isNotEmpty;
    if (hasCur && !widget.holders.any((h) => h.userId == cur)) {
      items.insert(
        0,
        DropdownMenuItem<String>(
          value: cur,
          child: Text(cur, overflow: TextOverflow.ellipsis),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      key: ValueKey('${identityHashCode(r)}-$cur'),
      value: hasCur ? cur : null,
      isExpanded: true,
      dropdownColor: Colors.white,
      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.black87),
      hint: Text(
        'Select holder…',
        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
      ),
      decoration: _dec(),
      items: items,
      onChanged: (v) {
        if (v == null) return;
        setState(() {
          r.userId = v;
          final match = widget.holders.where((h) => h.userId == v);
          if (match.isNotEmpty && match.first.officeId != null) {
            r.officeId = match.first.officeId;
          }
          _dirty = true;
        });
      },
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

        // Expanded(
        //   flex: _fDate,
        //   child: _dateCell(r.issuanceDate, (d) => r.issuanceDate = d),
        // ),
        // gap,
        // Expanded(flex: _fRev, child: _revCell(r.issuanceRev)),
        // gap,
        // Expanded(
        //   flex: _fDate,
        //   child: _dateCell(r.retrievalDate, (d) => r.retrievalDate = d),
        // ),
        // gap,
        // Expanded(flex: _fRev, child: _revCell(r.retrievalRev)),
        // gap,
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
                  'Document Distribution List',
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
                onPressed: _printPreview,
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
              // SizedBox(width: 170, child: _postingDateField()),
              // _check('Controlled Copy', _controlled, (v) {
              //   setState(() => _controlled = v);
              // }),
              // _check('Master Copy', _master, (v) {
              //   setState(() => _master = v);
              // }),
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
  final OfficeDocumentDistribution? source;
  String? userId;
  int? officeId;
  DateTime? issuanceDate;
  DateTime? retrievalDate;
  final TextEditingController holderText;
  final TextEditingController issuanceRev;
  final TextEditingController retrievalRev;

  _DistRow({
    this.source,
    this.userId,
    this.officeId,
    this.issuanceDate,
    this.retrievalDate,
  }) : holderText = TextEditingController(text: userId ?? ''),
       issuanceRev = TextEditingController(
         text: source?.issuanceRevision ?? '',
       ),
       retrievalRev = TextEditingController(
         text: source?.retrievalRevision ?? '',
       );

  factory _DistRow.fromModel(
    OfficeDocumentDistribution m,
    DateTime? Function(DateTime?) validDate,
  ) => _DistRow(
    source: m,
    userId: m.copyHolderUserId,
    officeId: m.officeId,
    issuanceDate: validDate(m.issuanceDate),
    retrievalDate: validDate(m.retrievalDate),
  );

  // Issuance comes from the policy's effectivity date and revision.
  OfficeDocumentDistribution toModel(
    int parentId, {
    bool deleted = false,
    DateTime? effectivity,
    String? revision,
  }) => OfficeDocumentDistribution(
    id: source?.id ?? 0,
    isDeleted: deleted,
    rowVersion: source?.rowVersion,
    policyAndProcedureOfficeDocumentDistributionId:
        source?.policyAndProcedureOfficeDocumentDistributionId ?? parentId,
    copyHolderUserId: userId,
    officeId: officeId,
    issuanceDate: effectivity ?? issuanceDate,
    issuanceRevision:
        (revision?.trim().isNotEmpty ?? false)
            ? revision!.trim()
            : issuanceRev.text.trim(),
    retrievalDate: retrievalDate,
    retrievalRevision: retrievalRev.text.trim(),
  );

  void dispose() {
    holderText.dispose();
    issuanceRev.dispose();
    retrievalRev.dispose();
  }
}
