import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/constant/permissions.dart';
import 'package:imis/qms_documents/models/pap_signatory.dart';
import 'package:imis/qms_documents/models/procedures.dart';
import 'package:imis/qms_documents/services/procedures_service.dart';
import 'package:imis/widgets/common/pagination_controls.dart';
import 'package:imis/widgets/dialog/delete_dialog.dart';
import 'package:intl/intl.dart';
import 'package:motion_toast/motion_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/auth_util.dart';
import '../../utils/permission_service.dart';
import 'procedures_page.dart';

class ProceduresListPage extends StatefulWidget {
  const ProceduresListPage({super.key});

  @override
  State<ProceduresListPage> createState() => _ProceduresListPageState();
}

class _ProceduresListPageState extends State<ProceduresListPage> {
  final _searchCtrl = TextEditingController();
  final int _pageSize = 15;

  late final ProceduresService _service = ProceduresService(Dio());

  List<Procedures> _allItems = [];
  // String _statusFilter = 'All';
  bool _isLoading = false;
  int _currentPage = 1;
  String _query = '';
  Timer? _debounce;
  String _roleId = '';
  bool _editing = false;
  Procedures? _editingProc;
  int _editorSeed = 0;

  // static const _statusTabs = ['All', 'Draft', 'Pending', 'Approved'];
  String _statusFilter = 'Draft';
  // static const _statusTabs = ['Draft', 'Pending', 'Master', 'All'];
  bool _canViewDraft = false;

  List<String> get _statusTabs => [
    if (_canViewDraft) 'Draft',
    'Pending',
    'Master',
    'All',
  ];

  List<Procedures> get _visibleItems =>
      _canViewDraft
          ? _allItems
          : _allItems.where((p) => _statusOf(p) != 'Draft').toList();
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final String? selectedRoleName = prefs.getString('selectedRole');
    final roles = await AuthUtil.fetchRoles();

    if (roles != null && roles.isNotEmpty) {
      var currentRole = roles.first;
      if (selectedRoleName != null) {
        try {
          currentRole = roles.firstWhere((r) => r.name == selectedRoleName);
        } catch (_) {}
      }
      _roleId = currentRole.id;
    }

    final canViewDraft = PermissionService().hasPermission(
      AppPermissions.draftPolicyAndProcedure,
    );

    if (!mounted) return;
    setState(() {
      _canViewDraft = canViewDraft;
      if (!canViewDraft && _statusFilter == 'Draft') _statusFilter = 'Pending';
    });
    await _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime? d) {
    if (d == null || d.year < 2000) return '';
    return '${_months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Map<String, String> _headerOf(Procedures p) => {
    'title': p.title ?? '',
    'section': p.officeName ?? '',
    'owner': p.processOwner ?? '',
    'docCode': p.documentCode ?? '',
    'revision': p.revision ?? '',
    'reference': p.regulatoryStandard ?? '',
    'effectivity': _fmtDate(p.effectiveDate),
  };

  // ---------------- Status ----------------

  bool _isSigned(PapSignatory s) =>
      s.dateSigned != null && s.dateSigned!.year > 1900;

  List<PapSignatory> _signatoriesOf(Procedures p) =>
      (p.papSignatories ?? <PapSignatory>[])
          .where((s) => s.isDeleted != true)
          .toList()
        ..sort((a, b) => (a.orderLevel ?? 0).compareTo(b.orderLevel ?? 0));

  PapSignatory? _nextSignatory(Procedures p) {
    for (final s in _signatoriesOf(p)) {
      if (!_isSigned(s)) return s;
    }
    return null;
  }

  String _statusOf(Procedures p) {
    if (p.isDraft ?? true) return 'Draft';
    if (_signatoriesOf(p).isEmpty || _nextSignatory(p) != null) {
      return 'Pending';
    }
    return 'Master';
  }

  Color _statusColor(String status) => switch (status) {
    'Master' => kSuccess,
    'Pending' => Colors.orange.shade600,
    'Draft' => Colors.grey.shade600,
    _ => primaryColor,
  };

  IconData _statusIcon(String status) => switch (status) {
    'Draft' => Icons.edit_note_rounded,
    'Pending' => Icons.pending_actions_rounded,
    'Master' => Icons.check_circle_rounded,
    _ => Icons.list_alt_rounded,
  };

  String _cleanName(String? name) => (name ?? '').replaceAll('..', '.').trim();

  List<Procedures> get _filtered =>
      _statusFilter == 'All'
          ? _visibleItems
          : _visibleItems.where((p) => _statusOf(p) == _statusFilter).toList();

  int _countOf(String status) =>
      status == 'All'
          ? _visibleItems.length
          : _visibleItems.where((p) => _statusOf(p) == status).length;

  List<Procedures> get _pageItems =>
      _filtered.skip((_currentPage - 1) * _pageSize).take(_pageSize).toList();

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    final t = error ? MotionToast.error : MotionToast.success;
    t(
      toastAlignment: Alignment.topCenter,
      description: Text(msg, style: GoogleFonts.plusJakartaSans()),
    ).show(context);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final result = await _service.getProceduresList(
        page: 1,
        pageSize: 1000,
        search: _query.trim().isEmpty ? null : _query.trim(),
        roleId: _roleId,
      );
      if (!mounted) return;
      setState(() {
        _allItems = result.items.toList();
        final lastPage = (_filtered.length / _pageSize).ceil();
        if (_currentPage > lastPage) {
          _currentPage = lastPage < 1 ? 1 : lastPage;
        }
      });
    } catch (e) {
      _toast('$e', error: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String v) {
    setState(() {
      _query = v;
      _currentPage = 1;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _openEditor({Procedures? proc}) {
    setState(() {
      _editingProc = proc;
      _editorSeed++;
      _editing = true;
    });
  }

  Future<void> _openEditorById(int? id) async {
    if (id == null) return;
    try {
      final p = await _service.getById(id);
      if (!mounted) return;
      _openEditor(proc: p);
    } catch (e) {
      _toast('$e', error: true);
    }
  }

  void _closeEditor() {
    if (!mounted) return;
    setState(() => _editing = false);
    _load();
  }

  void _confirmDelete(Procedures p) {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder:
          (ctx) => DeleteDialog(
            title: 'Procedure',
            itemName: 'procedure',
            onDelete: () async {
              Navigator.pop(ctx);
              try {
                await _service.delete(p.id!);
                _toast('Procedure deleted successfully');
                await _load();
              } catch (e) {
                _toast('$e', error: true);
              }
            },
          ),
    );
  }

  void _showTimeline(Procedures p) {
    final status = _statusOf(p);
    final signatories = _signatoriesOf(p);
    final next = _nextSignatory(p);
    final nextIndex = next == null ? -1 : signatories.indexOf(next);

    showDialog(
      context: context,
      builder:
          (ctx) => Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380, maxHeight: 560),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _statusColor(status).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.route_outlined,
                            color: _statusColor(status),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Approval Timeline',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.title ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Flexible(
                      child:
                          status == 'Draft' || signatories.isEmpty
                              ? _timelineEmpty(
                                status == 'Draft'
                                    ? 'This document is still in Draft stage.'
                                    : 'No signatories found',
                              )
                              : ListView.builder(
                                shrinkWrap: true,
                                itemCount: signatories.length,
                                itemBuilder:
                                    (_, i) => _timelineTile(
                                      signatories[i],
                                      isDone: _isSigned(signatories[i]),
                                      isPending: i == nextIndex,
                                      isLast: i == signatories.length - 1,
                                    ),
                              ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  Widget _timelineEmpty(String message) {
    return Center(
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hourglass_empty, size: 40, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timelineTile(
    PapSignatory s, {
    required bool isDone,
    required bool isPending,
    required bool isLast,
  }) {
    final color =
        isDone
            ? kSuccess
            : isPending
            ? Colors.orange.shade600
            : Colors.grey.shade400;

    final rawLabel = (s.label ?? '').trim();
    final label =
        (s.orderLevel ?? 0) == 0
            ? 'Prepared by'
            : rawLabel.isEmpty
            ? 'Signatory'
            : rawLabel;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child:
                      isDone
                          ? const Icon(
                            Icons.check,
                            size: 9,
                            color: Colors.white,
                          )
                          : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: isDone ? kSuccess : Colors.grey.shade200,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _cleanName(s.signatoryName),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1D23),
                    ),
                  ),
                  if (isDone)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Signed on ${DateFormat('MMMM d, y').format(s.dateSigned!.toLocal())}',
                        style: TextStyle(
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  gap8px,
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isDone
                          ? 'Done'
                          : isPending
                          ? 'Pending'
                          : 'Waiting',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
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

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      final p = _editingProc;
      return ProceduresPage(
        key: ValueKey(_editorSeed),
        service: _service,
        id: p?.id,
        sectionId: p?.sectionId,
        initialHtml: p?.content,
        initialHeader: p == null ? null : _headerOf(p),
        onClose: _closeEditor,
      );
    }

    final isMobile = MediaQuery.of(context).size.width < 600;
    final rows = _pageItems;
    final total = _filtered.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(isMobile),
          _buildFilterBar(),
          gap4px,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 32,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 10,
                      color: Colors.black.withValues(alpha: .05),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusTabs(),
                    if (!isMobile) _buildTableHeader(),
                    const SizedBox(height: 5),
                    Expanded(
                      child:
                          _isLoading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  color: primaryColor,
                                ),
                              )
                              : rows.isEmpty
                              ? _buildEmpty()
                              : ListView.separated(
                                itemCount: rows.length,
                                separatorBuilder:
                                    (_, __) => Divider(
                                      height: 1,
                                      color: Colors.grey.withValues(alpha: .2),
                                    ),
                                itemBuilder: (context, index) {
                                  final p = rows[index];
                                  final no =
                                      ((_currentPage - 1) * _pageSize) +
                                      index +
                                      1;
                                  return isMobile
                                      ? _buildMobileRow(no, p)
                                      : _buildDesktopRow(no, p);
                                },
                              ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      color: Theme.of(context).cardColor,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          PaginationInfo(
                            currentPage: _currentPage,
                            totalItems: total,
                            itemsPerPage: _pageSize,
                          ),
                          PaginationControls(
                            currentPage: _currentPage,
                            totalItems: total,
                            itemsPerPage: _pageSize,
                            isLoading: _isLoading,
                            onPageChanged:
                                (page) => setState(() => _currentPage = page),
                          ),
                          const SizedBox(width: 60),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton:
          isMobile
              ? FloatingActionButton(
                backgroundColor: primaryColor,
                onPressed: () => _openEditor(),
                child: const Icon(Icons.add, color: Colors.white),
              )
              : null,
    );
  }

  Widget _buildStatusTabs() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [for (final label in _statusTabs) _statusTab(label)],
        ),
      ),
    );
  }

  Widget _statusTab(String label) {
    final selected = _statusFilter == label;
    final color =
        selected
            ? primaryColor
            : label == 'All'
            ? Colors.grey.shade600
            : _statusColor(label);
    final textColor = selected ? primaryColor : Colors.grey.shade600;

    return InkWell(
      onTap:
          () => setState(() {
            _statusFilter = label;
            _currentPage = 1;
          }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? primaryColor : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_statusIcon(label), size: 14, color: color),
            const SizedBox(width: 5),
            Text(
              label == 'Pending' ? 'For Approval' : label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color:
                    selected
                        ? primaryColor.withValues(alpha: 0.12)
                        : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_countOf(label)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCell(Procedures p) {
    final status = _statusOf(p);
    final draft = status == 'Draft';
    final color = _statusColor(status);
    final nextName =
        status == 'Pending' ? _cleanName(_nextSignatory(p)?.signatoryName) : '';

    return Tooltip(
      message: 'View approval timeline',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _showTimeline(p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      draft
                          ? Colors.grey.shade200
                          : color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: draft ? FontWeight.w500 : FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              if (nextName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3, left: 10),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Awaiting ',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                        TextSpan(
                          text: nextName,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 50,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          const Text(
            'No procedures available',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildPageHeader(bool isMobile) {
    final width = MediaQuery.of(context).size.width;
    final isSmall = width < 900;
    final isXSmall = width < 700;
    final count = _visibleItems.length;
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(20, isXSmall ? 12 : 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isXSmall ? 6 : 8),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.description_outlined,
                  color: primaryColor,
                  size: isXSmall ? 18 : 22,
                ),
              ),
              SizedBox(width: isXSmall ? 8 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Policy and Procedures Information',
                      style: TextStyle(
                        fontSize:
                            isXSmall
                                ? 12
                                : isSmall
                                ? 14
                                : 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1A1D23),
                      ),
                    ),
                    Text(
                      '$count procedure${count != 1 ? 's' : ''} found',
                      style: TextStyle(
                        fontSize: isXSmall ? 10 : 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isMobile)
                ElevatedButton.icon(
                  onPressed: () => _openEditor(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: EdgeInsets.symmetric(
                      vertical: isXSmall ? 8 : 10,
                      horizontal: isXSmall ? 10 : 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  icon: Icon(
                    Icons.add,
                    color: Colors.white,
                    size: isXSmall ? 14 : 16,
                  ),
                  label: Text(
                    isXSmall ? 'Add' : 'Add New',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isXSmall ? 11 : 13,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEEFF2)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: SizedBox(
                      height: 38,
                      child: TextField(
                        controller: _searchCtrl,
                        style: GoogleFonts.plusJakartaSans(fontSize: 12),
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Search title, doc. code, section...',
                          hintStyle: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                          prefixIcon: const Icon(Icons.search, size: 18),
                          suffixIcon:
                              _query.isEmpty
                                  ? null
                                  : IconButton(
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      _onSearchChanged('');
                                    },
                                  ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: primaryColor),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    const style = TextStyle(fontWeight: FontWeight.bold, fontSize: 12);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 1, child: Text('#', style: style)),
          Expanded(flex: 3, child: Text('Title', style: style)),
          Expanded(flex: 2, child: Text('Doc. Code', style: style)),
          Expanded(flex: 2, child: Text('Revision', style: style)),
          Expanded(flex: 2, child: Text('Section', style: style)),
          Expanded(flex: 2, child: Text('Effectivity Date', style: style)),
          Expanded(flex: 2, child: Text('Status', style: style)),
          Expanded(flex: 2, child: Text('Actions', style: style)),
        ],
      ),
    );
  }

  Widget _buildDesktopRow(int no, Procedures p) {
    const cell = TextStyle(fontSize: 12);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text('$no', style: cell)),
          Expanded(flex: 3, child: Text(p.title ?? '', style: cell)),
          Expanded(flex: 2, child: Text(p.documentCode ?? '', style: cell)),
          Expanded(flex: 2, child: Text(p.revision ?? '', style: cell)),
          Expanded(flex: 2, child: Text(p.officeName ?? '', style: cell)),
          Expanded(
            flex: 2,
            child: Text(_fmtDate(p.effectiveDate), style: cell),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _statusCell(p),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Tooltip(
                  message: 'Edit',
                  child: IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    onPressed: () => _openEditorById(p.id),
                  ),
                ),
                Tooltip(
                  message: 'Delete',
                  child: IconButton(
                    icon: const Icon(
                      CupertinoIcons.delete_simple,
                      size: 16,
                      color: Colors.redAccent,
                    ),
                    onPressed: () => _confirmDelete(p),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileRow(int no, Procedures p) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$no',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                color: Theme.of(context).cardColor,
                icon: const Icon(Icons.more_vert),
                onSelected: (v) {
                  if (v == 'edit') _openEditorById(p.id);
                  if (v == 'delete') _confirmDelete(p);
                },
                itemBuilder:
                    (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 16),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.delete_simple,
                              color: Colors.red,
                              size: 16,
                            ),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          _statusCell(p),
          const SizedBox(height: 8),
          Text('Title: ${p.title ?? ''}', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            'Doc. Code: ${p.documentCode ?? ''}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            'Section: ${p.officeName ?? ''}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
