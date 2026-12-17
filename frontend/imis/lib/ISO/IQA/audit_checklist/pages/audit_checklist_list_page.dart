// ignore_for_file: use_build_context_synchronously

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:imis/ISO/IQA/audit_checklist/models/audit_checklist.dart';
import 'package:imis/ISO/IQA/audit_checklist/pages/audit_checklist_page.dart';
import 'package:imis/ISO/IQA/audit_checklist/pages/audit_checklist_print_preview_page.dart';
import 'package:imis/ISO/IQA/audit_checklist/services/audit_checklist_service.dart';
import 'package:imis/ISO/IQA/iqa_signatory/services/iqa_signatory_service.dart';
import 'package:imis/ISO/IQA/widgets/approval_workflow_widgets.dart';
import 'package:imis/ISO/IQA/widgets/iqa_list_toolbar.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/widgets/common/build_page_header.dart';
import 'package:imis/widgets/common/pagination_controls.dart';
import 'package:intl/intl.dart';
import 'package:motion_toast/motion_toast.dart';

/// The Audit Checklist list. Like the Audit Schedule list it has one row per
/// audited office (the checklist of one schedule), filtered by the period —
/// this year by default, since the IQA is executed once a year — and a row opens
/// its checklist directly.
class AuditChecklistListPage extends StatefulWidget {
  const AuditChecklistListPage({super.key});

  @override
  State<AuditChecklistListPage> createState() => _AuditChecklistListPageState();
}

class _AuditChecklistListPageState extends State<AuditChecklistListPage> {
  final AuditChecklistService _service = AuditChecklistService(Dio());

  bool _isLoading = false;
  String? _error;
  List<AuditChecklistSummary> _all = [];

  String _selectedTab = IqaStatus.all;
  DateTimeRange _range = IqaPeriod.currentYear();
  int _currentPage = 1;
  final int _pageSize = 15;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ---------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------
  /// [silent] refreshes in the background without swapping the rows for a
  /// loading spinner.
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final data = await _service.getSchedulesWithChecklistData();
      if (!mounted) return;
      setState(() {
        _all = data;
        _error = null;
        _ensurePageInRange();
      });
    } catch (e) {
      if (!mounted) return;
      if (silent) {
        // A failed background refresh keeps the rows already on screen.
        debugPrint('Audit checklist refresh failed: $e');
      } else {
        setState(() {
          _error =
              'Unable to load audit checklist. ${e.toString().replaceFirst('Exception: ', '')}';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Rows, period and tabs
  // ---------------------------------------------------------------------------
  String _statusOf(AuditChecklistSummary s) =>
      (s.statusName?.isNotEmpty ?? false) ? s.statusName! : 'Confirmed';

  String _titleOf(AuditChecklistSummary s) {
    final process = (s.officeProcess ?? '').trim();
    if (process.isNotEmpty) return process;
    final team = (s.teamName ?? '').trim();
    if (team.isNotEmpty) return team;
    return 'Schedule #${s.auditScheduleId}';
  }

  String _teamOf(AuditChecklistSummary s) {
    final team = (s.teamName ?? '').trim();
    return team.isEmpty ? '—' : team;
  }

  /// Which year the checklist belongs to: the year its schedule starts in.
  int? _yearOf(AuditChecklistSummary s) => (s.startDate ?? s.endDate)?.year;

  String _referenceOf(AuditChecklistSummary s) =>
      iqaReference('Audit Checklist', _yearOf(s));

  String _dateRangeOf(AuditChecklistSummary s) {
    final start = s.startDate ?? s.endDate;
    final end = s.endDate ?? s.startDate;
    if (start == null || end == null) return '—';
    final f = DateFormat('MMM d, yyyy');
    final a = DateTime(start.year, start.month, start.day);
    final b = DateTime(end.year, end.month, end.day);
    return a == b ? f.format(start) : '${f.format(start)} – ${f.format(end)}';
  }

  /// In the order of the schedule: by date, then by office.
  List<AuditChecklistSummary> get _inRange {
    final list = [
      for (final s in _all)
        if (IqaPeriod.matches(_range, s.startDate, s.endDate)) s,
    ];
    list.sort((a, b) {
      final ad = a.startDate ?? a.endDate;
      final bd = b.startDate ?? b.endDate;
      if (ad != null && bd != null) {
        final c = ad.compareTo(bd);
        if (c != 0) return c;
      } else if (ad != null) {
        return -1;
      } else if (bd != null) {
        return 1;
      }
      return _titleOf(a).toLowerCase().compareTo(_titleOf(b).toLowerCase());
    });
    return list;
  }

  /// The status tabs: Approved once every approval is done, else Confirmed.
  String _tabOf(AuditChecklistSummary s) =>
      _statusOf(s) == 'Approved' ? 'Approved' : 'Confirmed';

  int _countFor(String tab) {
    final items = _inRange;
    if (tab == IqaStatus.all) return items.length;
    return items.where((s) => _tabOf(s) == tab).length;
  }

  List<AuditChecklistSummary> get _filtered {
    final items = _inRange;
    if (_selectedTab == IqaStatus.all) return items;
    return items.where((s) => _tabOf(s) == _selectedTab).toList();
  }

  List<AuditChecklistSummary> get _paged {
    final filtered = _filtered;
    final start = (_currentPage - 1) * _pageSize;
    if (start >= filtered.length) return [];
    final end = (start + _pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  void _ensurePageInRange() {
    final total = _filtered.length;
    final maxPage = total == 0 ? 1 : ((total + _pageSize - 1) ~/ _pageSize);
    if (_currentPage > maxPage) _currentPage = maxPage;
    if (_currentPage < 1) _currentPage = 1;
  }

  void _selectTab(String tab) {
    setState(() {
      _selectedTab = tab;
      _currentPage = 1;
    });
  }

  void _setRange(DateTimeRange range) {
    setState(() {
      _range = range;
      _currentPage = 1;
    });
  }

  void _clearFilters() {
    setState(() {
      _range = IqaPeriod.currentYear();
      _selectedTab = IqaStatus.all;
      _currentPage = 1;
    });
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------
  Future<void> _openChecklist(AuditChecklistSummary s) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AuditChecklistPage(
        auditScheduleId: s.auditScheduleId,
        summary: s,
      ),
    );
    // The checklist may have been answered or approved in the dialog.
    if (mounted) _load(silent: true);
  }

  /// Who assigned the clauses, added or removed a question and answered it, and
  /// when. The checklist of a schedule is keyed by the schedule's id.
  void _showHistory(AuditChecklistSummary s) {
    if (s.auditScheduleId <= 0) {
      MotionToast.warning(
        description: const Text('This checklist has no schedule yet.'),
      ).show(context);
      return;
    }
    ApprovalHistoryDialog.showLoaded(
      context,
      title: 'Audit Checklist',
      load: () =>
          IQASignatoryService(Dio()).getHistory('AuditChecklist', s.auditScheduleId),
    );
  }

  void _printPreview(AuditChecklistSummary s) {
    if (s.auditScheduleId <= 0) {
      MotionToast.warning(
        description: const Text('This checklist has no schedule to print.'),
      ).show(context);
      return;
    }
    openAuditChecklistPrintPreview(context, s.auditScheduleId);
  }

  // ---------------------------------------------------------------------------
  // Widgets
  // ---------------------------------------------------------------------------
  Color _statusColor(String status) =>
      status == 'Approved' ? Colors.green.shade700 : Colors.blue.shade700;

  IconData _statusIcon(String status) => status == 'Approved'
      ? Icons.check_circle_outline
      : Icons.verified_outlined;

  Widget _buildStatusChip(String status) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(status), size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            status,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _refreshButton() {
    return ElevatedButton.icon(
      onPressed: _isLoading ? null : _load,
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      icon: const Icon(Icons.refresh, color: Colors.white),
      label: const Text('Refresh', style: TextStyle(color: Colors.white)),
    );
  }

  Widget _messageView({
    required IconData icon,
    required String message,
    Color? iconColor,
    Color? messageColor,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: iconColor ?? kMuted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: messageColor ?? kMuted),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final paged = _paged;
    final filteredTotal = _filtered.length;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildPageHeader(
              isMobile: isMobile,
              title: 'Audit Checklist',
              totalCount: _inRange.length,
              itemLabel: 'audit checklist',
              icon: Icons.checklist_rtl,
              actionButton: _refreshButton(),
            ),
            const SizedBox(height: 6),
            IqaPeriodFilter(
              range: _range,
              onChanged: _setRange,
              onClear: _clearFilters,
            ),
            const SizedBox(height: 6),
            IqaStatusTabs(
              tabs: IqaStatus.checklist,
              selected: _selectedTab,
              countOf: _countFor,
              onSelected: _selectTab,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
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
                    if (!isMobile) _buildHeaderRow(),
                    if (!isMobile) const Divider(height: 1, color: kBorder),
                    Expanded(child: _buildContent(paged, isMobile)),
                    Container(
                      padding: const EdgeInsets.all(10),
                      color: Theme.of(context).cardColor,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          PaginationInfo(
                            currentPage: _currentPage,
                            totalItems: filteredTotal,
                            itemsPerPage: _pageSize,
                          ),
                          PaginationControls(
                            currentPage: _currentPage,
                            totalItems: filteredTotal,
                            itemsPerPage: _pageSize,
                            isLoading: _isLoading,
                            onPageChanged: (page) =>
                                setState(() => _currentPage = page),
                          ),
                          const SizedBox(width: 60),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    const style = TextStyle(fontWeight: FontWeight.w600, color: kMuted);
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text('#', style: style)),
          Expanded(flex: 3, child: Text('Office / Process', style: style)),
          Expanded(flex: 2, child: Text('Reference', style: style)),
          Expanded(flex: 3, child: Text('Date Range', style: style)),
          Expanded(flex: 2, child: Text('Team', style: style)),
          SizedBox(width: 70, child: Text('Clauses', style: style)),
          Expanded(flex: 2, child: Text('Status', style: style)),
          SizedBox(width: 130, child: Text('Actions', style: style)),
        ],
      ),
    );
  }

  Widget _buildContent(List<AuditChecklistSummary> paged, bool isMobile) {
    if (_isLoading && _all.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }
    if (_error != null && _all.isEmpty) {
      return _messageView(
        icon: Icons.error_outline,
        iconColor: Colors.redAccent,
        message: _error!,
        messageColor: Colors.red,
        actionLabel: 'RETRY',
        onAction: _load,
      );
    }
    if (paged.isEmpty) {
      return Center(
        child: Text(
          _all.isEmpty
              ? 'No audit checklists found.\nConfirm an Audit Schedule that has ISO clauses assigned to generate its checklist.'
              : 'No audit checklists in this period.',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(color: kMuted),
        ),
      );
    }

    return ListView.separated(
      itemCount: paged.length,
      separatorBuilder: (context, index) => Divider(
        height: 1,
        color: Colors.grey.withValues(alpha: 0.2),
      ),
      itemBuilder: (context, index) {
        final s = paged[index];
        final rowNumber = (_currentPage - 1) * _pageSize + index + 1;
        return isMobile ? _buildMobileRow(s) : _buildDesktopRow(s, rowNumber);
      },
    );
  }

  Widget _buildDesktopRow(AuditChecklistSummary s, int rowNumber) {
    return InkWell(
      onTap: () => _openChecklist(s),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: 40, child: Text('$rowNumber')),
            Expanded(
              flex: 3,
              child: Text(
                _titleOf(s),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                _referenceOf(s),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(flex: 3, child: Text(_dateRangeOf(s))),
            Expanded(
              flex: 2,
              child: Text(
                _teamOf(s),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: 70, child: Text('${s.clauseCount}')),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildStatusChip(_statusOf(s)),
              ),
            ),
            SizedBox(
              width: 130,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Open checklist',
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    onPressed: () => _openChecklist(s),
                  ),
                  IconButton(
                    tooltip: 'History',
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: const Icon(Icons.history, size: 16),
                    onPressed: () => _showHistory(s),
                  ),
                  IconButton(
                    tooltip: 'Print preview',
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    onPressed: () => _printPreview(s),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileRow(AuditChecklistSummary s) {
    final team = _teamOf(s);
    final subtitle = <String>[
      if (team != '—' && team != _titleOf(s)) team,
      if (s.clauseCount > 0) '${s.clauseCount} clause(s)',
    ].join(' • ');

    return InkWell(
      onTap: () => _openChecklist(s),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titleOf(s),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _referenceOf(s),
                    style: const TextStyle(fontSize: 12, color: kMuted),
                  ),
                  Text(
                    _dateRangeOf(s),
                    style: const TextStyle(fontSize: 12, color: kMuted),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                  const SizedBox(height: 5),
                  _buildStatusChip(_statusOf(s)),
                ],
              ),
            ),
            PopupMenuButton<String>(
              color: Theme.of(context).cardColor,
              icon: Icon(Icons.more_vert, color: Colors.grey.shade500),
              onSelected: (value) {
                if (value == 'open') _openChecklist(s);
                if (value == 'history') _showHistory(s);
                if (value == 'print') _printPreview(s);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'open',
                  child: Row(
                    children: [
                      Icon(Icons.visibility_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Open checklist'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'history',
                  child: Row(
                    children: [
                      Icon(Icons.history, size: 18),
                      SizedBox(width: 8),
                      Text('History'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'print',
                  child: Row(
                    children: [
                      Icon(Icons.picture_as_pdf_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Print preview'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
