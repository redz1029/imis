// ignore_for_file: use_build_context_synchronously

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:motion_toast/motion_toast.dart';
import 'package:imis/ISO/IQA/audit_programme/services/audit_programme_service.dart';
import 'package:imis/ISO/IQA/audit_programme/models/audit_programme.dart';
import 'package:imis/ISO/IQA/widgets/approval_workflow_widgets.dart';
import 'package:imis/utils/auth_util.dart';
import 'package:imis/user/models/user_registration.dart';
import 'package:imis/ISO/IQA/audit_programme/pages/audit_programme_print_preview_page.dart';
import 'package:imis/constant/permissions.dart';
import 'package:imis/utils/permission_service.dart';
import 'package:imis/constant/constant.dart';

/// TEMPORARILY false so last year's paper audits can be encoded; the inline
/// self-audit highlight is off. Set true (and restore the commented blocks)
/// to re-enable the rule.
const bool _kSelfAuditCheckEnabled = false;

// =============================================================================
// 1. DATA MODELS & DTO ADAPTERS MATCHING C# BACKEND
// =============================================================================

class AuditPlanEntryRow {
  int? id;
  int dayNumber;

  int? selectedOfficeId;
  String officeText;

  List<int> selectedIsoStandardIds;

  int? selectedTeamId;

  final TextEditingController officeTextController;
  final FocusNode officeFocusNode;

  AuditPlanEntryRow({
    this.id,
    required this.dayNumber,
    this.selectedOfficeId,
    String? officeText,
    List<int>? selectedIsoStandardIds,
    this.selectedTeamId,
  }) : officeText = officeText ?? '',
       selectedIsoStandardIds = selectedIsoStandardIds ?? <int>[],
       officeTextController = TextEditingController(text: officeText ?? ''),
       officeFocusNode = FocusNode();

  void dispose() {
    officeTextController.dispose();
    officeFocusNode.dispose();
  }

  factory AuditPlanEntryRow.fromJson(Map<String, dynamic> json) {
    int? officeId;
    String officeName = '';
    final processes = json['auditPlanProcesses'] ?? json['AuditPlanProcesses'];
    if (processes != null && (processes as List).isNotEmpty) {
      final item = processes[0];
      officeId =
          (item['officeId'] ?? item['OfficeId'] ?? item['office']?['id'])
              as int?;
      final rawName =
          item['processName'] ?? item['ProcessName'] ?? item['office']?['name'];
      officeName = rawName?.toString() ?? '';
    }

    final List<int> standardIds = [];
    final standards =
        json['isoStandardAuditPlans'] ?? json['IsoStandardAuditPlans'];
    if (standards != null) {
      for (final item in (standards as List)) {
        final rawStdId =
            item['isoStandardId'] ??
            item['IsoStandardId'] ??
            item['isoStandard']?['id'];
        if (rawStdId != null) {
          final parsed = rawStdId is int
              ? rawStdId
              : int.tryParse(rawStdId.toString());
          if (parsed != null) standardIds.add(parsed);
        }
      }
    }

    int? teamId;
    final auditors = json['isoAuditors'] ?? json['IsoAuditors'];
    if (auditors != null && (auditors as List).isNotEmpty) {
      final item = auditors[0];
      teamId =
          (item['teamId'] ?? item['TeamId'] ?? item['team']?['id']) as int?;
    }

    return AuditPlanEntryRow(
      id: (json['id'] ?? json['Id']) as int?,
      dayNumber: (json['dayNumber'] ?? json['DayNumber'] ?? 1) as int,
      selectedOfficeId: officeId,
      officeText: officeName,
      selectedIsoStandardIds: standardIds,
      selectedTeamId: teamId,
    );
  }

  Map<String, dynamic> toBackendDtoJson(
    int auditPlanId, {
    required DateTime dayDate,
  }) {
    final trimmedOfficeText = officeText.trim();
    final dateOnly = DateTime(dayDate.year, dayDate.month, dayDate.day);

    return {
      'id': id ?? 0,
      'auditPlanId': auditPlanId,
      'dayNumber': dayNumber,
      'time': dateOnly.toIso8601String(),
      'auditPlanProcesses': trimmedOfficeText.isNotEmpty
          ? [
              {
                'id': 0,
                'officeId': selectedOfficeId,
                'processName': trimmedOfficeText,
                'auditPlanEntryId': 0,
              },
            ]
          : [],
      'isoStandardAuditPlans': selectedIsoStandardIds
          .map((sid) => {'id': 0, 'isoStandardId': sid})
          .toList(),
      'isoAuditors': selectedTeamId != null
          ? [
              {'id': 0, 'teamId': selectedTeamId},
            ]
          : [],
    };
  }
}

class OfficeDto {
  final int id;
  final String name;

  OfficeDto({required this.id, required this.name});

  factory OfficeDto.fromJson(Map<String, dynamic> json) {
    return OfficeDto(
      id: json['id'] ?? json['Id'] ?? 0,
      name: json['name'] ?? json['Name'] ?? 'Unnamed Office',
    );
  }
}

class IsoStandardDto {
  final int id;
  final String clause;
  final String? name;

  IsoStandardDto({required this.id, required this.clause, this.name});

  String get displayLabel {
    if (clause.isNotEmpty && name != null && name!.isNotEmpty) {
      return '$clause - $name';
    }
    return clause.isNotEmpty ? clause : (name ?? '');
  }

  factory IsoStandardDto.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['Id'] ?? 0;
    return IsoStandardDto(
      id: rawId is int ? rawId : int.parse(rawId.toString()),
      clause:
          json['clauseRef'] ??
          json['ClauseRef'] ??
          json['clause'] ??
          json['Clause'] ??
          '',
      name: json['name'] ?? json['Name'],
    );
  }
}

class TeamDto {
  final int id;
  final String name;

  TeamDto({required this.id, required this.name});

  factory TeamDto.fromJson(Map<String, dynamic> json) {
    return TeamDto(
      id: json['id'] ?? json['Id'] ?? 0,
      name: json['name'] ?? json['Name'] ?? 'Unnamed Team',
    );
  }
}

// =============================================================================
// 2. MAIN PROGRAMME PAGE
// =============================================================================

class AuditProgrammePage extends StatefulWidget {
  final int? programmeId;

  const AuditProgrammePage({super.key, this.programmeId});

  @override
  State<AuditProgrammePage> createState() => _AuditProgrammePageState();
}

class _AuditProgrammePageState extends State<AuditProgrammePage> {
  static const Color primaryThemeColor = primaryColor;

  final AuditProgrammeService _service = AuditProgrammeService(Dio());

  final TextEditingController _forController = TextEditingController(
    text: 'ISO-QMR',
  );
  final TextEditingController _fromController = TextEditingController(
    text: 'Internal Quality Audit Committee',
  );
  final TextEditingController _purposeController = TextEditingController(
    text:
        'Preparation and submission for approval of the ISO Internal Quality Audit Programme.',
  );
  // FIX: added, was declared but never disposed/loaded/shown/sent.
  final TextEditingController _planNameController = TextEditingController(
    text: 'ISO Internal Quality Audit Plan',
  );
  final TextEditingController
  _internalAuditSchedController = TextEditingController(
    text:
        'Internal Quality Audit will be conducted on April 25 – 28, May 23 – 26, and July 4, 2023.\n\n'
        'Follow-up/Revisit Internal Audit will be conducted on October 3 – 5, October 24 – 26, and November 8, 2023.',
  );
  final TextEditingController
  _auditPlanObjectiveController = TextEditingController(
    text:
        'To properly manage the implementation of the Internal Quality Audit activities as per scheduled audit plan.',
  );
  final TextEditingController _scopeOfAuditController = TextEditingController(
    text:
        'Management Processes, all Core Processes, and Support Processes of all Departments/Sections/Units of the Organization.',
  );
  final TextEditingController _objectivesController = TextEditingController(
    text:
        '1. To determine the adequacy of the documented quality management system in conformance to the ISO 9001:2015 standards and other regulatory and statutory requirements;\n'
        '2. To verify legal compliance and adherence to the quality policy and achievement of its objectives and targets; and\n'
        '3. To determine areas for improvement on all processes including the status of active nonconformities and customer satisfaction surveys.',
  );
  final TextEditingController _scopeController = TextEditingController(
    text:
        'All Departments/Sections/Units shall be audited twice a year. The first internal audit will be conducted on the second quarter and the follow-up audit will be conducted on the fourth quarter of the year.',
  );
  final TextEditingController _criteriaController = TextEditingController(
    text:
        'Audit criteria is based on the data presented from the documents and records and are as follows:\n'
        '1. ISO 9001:2015\n2. Quality Manual\n3. Quality Objectives\n4. Standard Operating Procedure\n5. Statutory, regulatory laws and other applicable laws affecting the Organization',
  );
  final TextEditingController _methodologyController = TextEditingController(
    text:
        'Auditors may use the following Audit Methodologies:\n'
        '1. IQA Procedure\n2. Using the P-D-C-A Approach/Checklist\n3. QOC - Questions-Observe-Check Method\n4. Others as applicable',
  );
  final TextEditingController _auditorSelectionController =
      TextEditingController(
        text: 'The QMR shall select and evaluate based on the IQA Procedure.',
      );
  final TextEditingController _reportingController = TextEditingController(
    text:
        'Results of audits shall be presented during the closing meeting. Final audit reports shall be submitted 1 week after the conduct of each audit.',
  );
  final TextEditingController _verificationController = TextEditingController(
    text: 'All nonconformities still open shall be verified on the next audit.',
  );
  final TextEditingController _limitationsController = TextEditingController(
    text:
        'In order to advocate independence as an audit principle, cross posting of auditors will be implemented. In no case will any auditor be assigned to audit his/her own work or his/her division.',
  );

  final List<AuditPlanEntryRow> _entries = [];

  /// Days that hold a single typed line (e.g. "Reporting") instead of
  /// office / clause / team rows. On the original form Reporting is a day of
  /// its own, so it is added from the "Add Day" menu as an input-only day.
  final Set<int> _textOnlyDays = <int>{};

  int? _existingAuditPlanId;
  String _existingRowVersion = '';
  bool _existingIsDeleted = false;

  final Map<int, DateTime> _dayDates = {};

  List<OfficeDto> _offices = [];
  List<IsoStandardDto> _standards = [];
  List<TeamDto> _teams = [];
  String? _teamsMessage;

  /// Team -> home-offices map for inline self-audit detection (one fetch).
  TeamOfficeConflictMap _conflictMap = TeamOfficeConflictMap.empty();

  AuditProgramme? _loadedProgramme;
  UserRegistration? _currentUser;
  bool _isAdmin = false;
  bool _isLeadAuditor = false;

  bool _isLoading = true;
  String? _errorMessage;

  /// True when the signed-in role holds [permission] (Administrators always
  /// pass). Used to gate the workflow actions shown on this page.
  bool _hasPermission(String permission) {
    if (_isAdmin) return true;
    return permissionService.hasPermission(permission);
  }

  @override
  void initState() {
    super.initState();
    _loadAllFormData();
  }

  @override
  void dispose() {
    _forController.dispose();
    _fromController.dispose();
    _purposeController.dispose();
    // FIX: was missing — leaked this controller on every close.
    _planNameController.dispose();
    _internalAuditSchedController.dispose();
    _auditPlanObjectiveController.dispose();
    _scopeOfAuditController.dispose();
    _objectivesController.dispose();
    _scopeController.dispose();
    _criteriaController.dispose();
    _methodologyController.dispose();
    _auditorSelectionController.dispose();
    _reportingController.dispose();
    _verificationController.dispose();
    _limitationsController.dispose();

    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  /// A free-text activity: typed text only — no office from the list,
  /// no clause and no team. An input-only day (e.g. "Reporting") is saved
  /// this way.
  bool _isFreeTextActivity(AuditPlanEntryRow e) =>
      e.selectedOfficeId == null &&
      e.selectedTeamId == null &&
      e.selectedIsoStandardIds.isEmpty &&
      e.officeText.trim().isNotEmpty;

  /// Works out which loaded days are input-only days.
  ///
  /// * A day whose only line is a typed activity is an input-only day.
  /// * Older programmes stored the closing line ("Reporting") as the last line
  ///   of the last audit day. That line is moved onto a day of its own, as on
  ///   the original form, so it is edited in one place.
  void _classifyDays() {
    _textOnlyDays.clear();
    if (_entries.isEmpty) return;

    final byDay = <int, List<AuditPlanEntryRow>>{};
    for (final e in _entries) {
      byDay.putIfAbsent(e.dayNumber, () => <AuditPlanEntryRow>[]).add(e);
    }

    for (final day in byDay.keys) {
      final rows = byDay[day]!;
      if (rows.length == 1 && _isFreeTextActivity(rows.first)) {
        _textOnlyDays.add(day);
      }
    }

    final lastDay = byDay.keys.reduce((a, b) => a > b ? a : b);
    if (_textOnlyDays.contains(lastDay)) return;

    final rows = byDay[lastDay]!;
    final candidate = rows.last;
    final hasRealRow = rows.any((e) => !_isFreeTextActivity(e));
    if (rows.length > 1 && hasRealRow && _isFreeTextActivity(candidate)) {
      final newDay = lastDay + 1;
      candidate.dayNumber = newDay;
      _dayDates[newDay] = (_dayDates[lastDay] ?? DateTime.now()).add(
        const Duration(days: 1),
      );
      _textOnlyDays.add(newDay);
    }
  }

  Future<void> _loadAllFormData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      _currentUser = await AuthUtil.fetchLoggedUser();
      _isAdmin = await AuthUtil.isCurrentUserAdmin();
      _isLeadAuditor = await AuthUtil.isCurrentUserLeadAuditor();
      await Future.wait([
        _fetchMasterOffices(),
        _fetchMasterIsoStandards(),
        _fetchMasterTeams(),
        _fetchConflictMap(),
      ]);

      if (widget.programmeId != null) {
        final programme = await _service.getAuditProgrammeById(
          widget.programmeId!,
        );

        if (programme != null) {
          _loadedProgramme = programme;
          final jsonMap = programme.toJson();

          _existingRowVersion = programme.rowVersion;
          _existingIsDeleted = programme.isDeleted;

          _forController.text = jsonMap['for'] ?? jsonMap['For'] ?? '';
          _fromController.text = jsonMap['from'] ?? jsonMap['From'] ?? '';
          _purposeController.text =
              jsonMap['purpose'] ?? jsonMap['Purpose'] ?? '';
          _internalAuditSchedController.text =
              jsonMap['internalAuditSched'] ??
              jsonMap['InternalAuditSched'] ??
              '';
          _scopeController.text =
              jsonMap['scopeAndFreqAudit'] ??
              jsonMap['ScopeAndFreqAudit'] ??
              '';

          final loadedObjectives =
              jsonMap['objectives'] as List? ??
              jsonMap['Objectives'] as List? ??
              [];
          if (loadedObjectives.isNotEmpty) {
            _objectivesController.text = loadedObjectives
                .map(
                  (o) =>
                      (o['description'] ?? o['Description'] ?? '').toString(),
                )
                .where((line) => line.isNotEmpty)
                .join('\n');
          }

          _auditPlanObjectiveController.text =
              jsonMap['auditPlanObjective'] ??
              jsonMap['AuditPlanObjective'] ??
              '';
          _scopeOfAuditController.text =
              jsonMap['scopeOfAudit'] ?? jsonMap['ScopeOfAudit'] ?? '';

          _criteriaController.text =
              jsonMap['auditCriteria'] ?? jsonMap['AuditCriteria'] ?? '';
          _methodologyController.text =
              jsonMap['auditMethodology'] ?? jsonMap['AuditMethodology'] ?? '';
          _auditorSelectionController.text =
              jsonMap['selectionAndEvaluationOfAuditors'] ??
              jsonMap['SelectionAndEvaluationOfAuditors'] ??
              '';
          _reportingController.text =
              jsonMap['reporting'] ?? jsonMap['Reporting'] ?? '';
          _verificationController.text =
              jsonMap['verificationOfPreviousNonconformities'] ??
              jsonMap['VerificationOfPreviousNonconformities'] ??
              '';
          _limitationsController.text =
              jsonMap['auditLimitations'] ?? jsonMap['AuditLimitations'] ?? '';

          final auditPlans =
              jsonMap['auditPlan'] as List? ??
              jsonMap['AuditPlans'] as List? ??
              [];

          for (var plan in auditPlans) {
            _existingAuditPlanId ??= (plan['id'] ?? plan['Id']) as int?;

            // FIX: was missing — PlanName is `required` on AuditPlanDto;
            // without loading it back, editing an existing programme and
            // saving again would send an empty string, which is valid JSON
            // but silently blanks out the real plan name server-side.
            final loadedPlanName = plan['planName'] ?? plan['PlanName'];
            if (loadedPlanName != null &&
                (loadedPlanName as String).isNotEmpty) {
              _planNameController.text = loadedPlanName;
            }

            final entriesList =
                plan['entries'] as List? ?? plan['Entries'] as List? ?? [];
            for (var entryJson in entriesList) {
              final row = AuditPlanEntryRow.fromJson(entryJson);
              _entries.add(row);

              if (!_dayDates.containsKey(row.dayNumber)) {
                final rawTime = entryJson['time'] ?? entryJson['Time'];
                final parsed = rawTime != null
                    ? DateTime.tryParse(rawTime.toString())
                    : null;
                _dayDates[row.dayNumber] = parsed != null
                    ? DateTime(parsed.year, parsed.month, parsed.day)
                    : DateTime.now();
              }
            }
          }

          // Mark the input-only days (e.g. Reporting) among the loaded days.
          _classifyDays();
        }
      }

      if (_entries.isEmpty) {
        _dayDates.clear();
        _textOnlyDays.clear();
        _dayDates[1] = DateTime.now();
        _entries.add(AuditPlanEntryRow(dayNumber: 1));
      }
    } catch (e) {
      _errorMessage = 'Error loading form data: $e';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchMasterOffices() async {
    try {
      final offices = await _service.getOffices();
      final seen = <int>{};
      _offices = offices
          .map((o) => OfficeDto.fromJson(o.toJson()))
          .where((o) => seen.add(o.id))
          .toList();
    } catch (e) {
      debugPrint('Failed to load offices: $e');
    }
  }

  Future<void> _fetchMasterIsoStandards() async {
    try {
      final standards = await _service.getIsoStandards();
      final seen = <int>{};
      _standards = standards
          .map((s) => IsoStandardDto.fromJson(s.toJson()))
          .where((s) => seen.add(s.id))
          .toList();
    } catch (e) {
      debugPrint('Failed to load ISO standards: $e');
    }
  }

  Future<void> _fetchMasterTeams() async {
    try {
      final teams = await _service.getTeams(strict: true);
      final seen = <int>{};
      _teams = teams
          .map((t) => TeamDto.fromJson(t.toJson()))
          .where((t) => seen.add(t.id))
          .toList();
      _teamsMessage = null;
    } catch (e) {
      debugPrint('Failed to load teams: $e');
      _teamsMessage = e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> _fetchConflictMap() async {
    try {
      _conflictMap = await _service.getTeamOfficeConflictMap();
    } catch (e) {
      debugPrint('Failed to load team-office map: $e');
    }
  }

  int get _nextDayNumber => _dayDates.keys.isEmpty
      ? 1
      : (_dayDates.keys.reduce((a, b) => a > b ? a : b) + 1);

  /// Adds a day. A normal day starts with one schedule row (office, clauses,
  /// team). An input-only day ([textOnly]) holds a single typed line such as
  /// "Reporting", as the original form shows it.
  void _addDay(bool textOnly) {
    setState(() {
      final day = _nextDayNumber;
      final lastDate = _dayDates.values.isEmpty
          ? DateTime.now()
          : _dayDates.values.reduce((a, b) => a.isAfter(b) ? a : b);
      _dayDates[day] = lastDate.add(const Duration(days: 1));
      if (textOnly) {
        _textOnlyDays.add(day);
        _entries.add(AuditPlanEntryRow(dayNumber: day, officeText: 'Reporting'));
      } else {
        _entries.add(AuditPlanEntryRow(dayNumber: day));
      }
    });
  }

  void _addRowToDay(int day) {
    setState(() {
      _entries.add(AuditPlanEntryRow(dayNumber: day));
    });
  }

  void _removeEntry(AuditPlanEntryRow entry) {
    setState(() {
      entry.dispose();
      _entries.remove(entry);
    });
  }

  void _removeDay(int day) {
    setState(() {
      final toRemove = _entries.where((e) => e.dayNumber == day).toList();
      for (final e in toRemove) {
        e.dispose();
      }
      _entries.removeWhere((e) => e.dayNumber == day);
      _dayDates.remove(day);
      _textOnlyDays.remove(day);
    });
  }

  Future<void> _pickDayDate(int day) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dayDates[day] ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primaryThemeColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dayDates[day] = picked);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: primaryThemeColor,
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFFBFBFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: primaryThemeColor, width: 1.5),
      ),
    );
  }

  bool _isSaving = false;

  /// Opens the native print preview for the saved Audit Programme.
  /// Only available once the programme exists on the server (edit mode).
  void _openPrintPreview() {
    final id = widget.programmeId;
    if (id == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => AuditProgrammePrintPreviewPage(programmeId: id),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: primaryThemeColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.programmeId == null
                  ? 'CREATE AUDIT PROGRAMME'
                  : 'EDIT AUDIT PROGRAMME',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),

          if (_loadedProgramme?.approvalHistory.isNotEmpty == true)
            TextButton.icon(
              onPressed: () => ApprovalHistoryDialog.show(
                context,
                title: 'Audit Programme',
                history: _loadedProgramme!.approvalHistory,
              ),
              icon: const Icon(Icons.history, color: Colors.white, size: 18),
              label: const Text(
                'History',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          if (widget.programmeId != null)
            IconButton(
              onPressed: _openPrintPreview,
              icon: const Icon(Icons.print_outlined, color: Colors.white),
              tooltip: 'Print Preview',
              splashRadius: 20,
            ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.white),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSignatoriesCard() {
    final signatories = _loadedProgramme?.signatories ?? [];
    if (signatories.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: primaryThemeColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'IQA APPROVAL SIGNATORIES',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: primaryThemeColor,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              if (_loadedProgramme?.approvalHistory.isNotEmpty == true)
                TextButton.icon(
                  onPressed: () => ApprovalHistoryDialog.show(
                    context,
                    title: 'Audit Programme',
                    history: _loadedProgramme!.approvalHistory,
                  ),
                  icon: const Icon(
                    Icons.history,
                    size: 16,
                    color: primaryThemeColor,
                  ),
                  label: const Text(
                    'View History',
                    style: TextStyle(fontSize: 12, color: primaryThemeColor),
                  ),
                ),
            ],
          ),
          const Divider(height: 16),
          ...signatories.map((s) {
            final label = s.signatoryLabel ?? 'Signatory';
            final name = s.signatoryName ?? 'Unassigned';
            final status = s.approvalStatus ?? 'Pending';
            final date = s.dateSigned != null
                ? DateFormat(
                    'MMM d, yyyy h:mm a',
                  ).format(s.dateSigned!.toLocal())
                : null;

            Color statusColor;
            IconData statusIcon;
            switch (status.toLowerCase()) {
              case 'approved':
                statusColor = Colors.green.shade700;
                statusIcon = Icons.check_circle_outline;
                break;
              case 'noted':
                statusColor = Colors.blue.shade700;
                statusIcon = Icons.info_outline;
                break;
              case 'rejected':
              case 'disapproved':
                statusColor = Colors.redAccent;
                statusIcon = Icons.cancel_outlined;
                break;
              default:
                statusColor = Colors.orange.shade800;
                statusIcon = Icons.access_time;
            }

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 130,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E9EA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      label.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: primaryThemeColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        if (date != null)
                          Text(
                            'Signed: $date',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        if (s.remarks != null && s.remarks!.isNotEmpty)
                          Text(
                            '"${s.remarks}"',
                            style: TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey.shade700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    final isEdit = widget.programmeId != null;
    final status = _loadedProgramme?.effectiveStatusName ?? 'Draft';
    final hasRejection =
        _loadedProgramme?.latestRejection != null ||
        status == 'Revision Required' ||
        status == 'Rejected';

    final canShowDecisions =
        isEdit &&
        (_isAdmin ||
            status == 'Pending' ||
            _loadedProgramme?.signatories.isNotEmpty == true);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final currentUserId = _currentUser?.id ?? '';
          final signatories = _loadedProgramme?.signatories ?? [];
          final matchingSig = signatories.where(
            (s) => s.signatoryId == currentUserId,
          );
          final sigLabel = matchingSig.isNotEmpty
              ? (matchingSig.first.signatoryLabel ?? '').toUpperCase()
              : '';

          // A role that only notes / approves (e.g. QMS, QMR) can open the
          // programme but must not see the author's buttons: saving needs the
          // Add / Edit permission and submitting needs its own permission.
          final canSaveDraft =
              _isAdmin ||
              _hasPermission(AppPermissions.addAuditProgramme) ||
              (isEdit && _hasPermission(AppPermissions.editAuditProgramme));
          final canSubmitForApproval =
              _isAdmin ||
              _hasPermission(AppPermissions.auditProgrammeSubmitForApproval) ||
              sigLabel.contains('SUBMIT');

          // Only the Lead Auditor can re-open an APPROVED programme; its
          // signatories then sign it again under the next signatories revision.
          final canRevise = isEdit && _isLeadAuditor && status == 'Approved';

          final leftActions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: primaryThemeColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (isEdit) ...[
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _openPrintPreview,
                  icon: const Icon(
                    Icons.picture_as_pdf_outlined,
                    size: 16,
                    color: primaryThemeColor,
                  ),
                  label: const Text(
                    'PRINT PREVIEW',
                    style: TextStyle(
                      color: primaryThemeColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: primaryThemeColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                if (canRevise) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _isSaving ? null : _handleRevise,
                    icon: Icon(
                      Icons.edit_note,
                      size: 18,
                      color: Colors.orange.shade800,
                    ),
                    label: Text(
                      'REVISE',
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.orange.shade800),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ],
                if (canSaveDraft) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _isSaving
                      ? null
                      : () => _submitProgramme(isDraft: true),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: primaryThemeColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: const Text(
                    'SAVE AS DRAFT',
                    style: TextStyle(
                      color: primaryThemeColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ],
                if (canSubmitForApproval) ...[
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () => _submitProgramme(isDraft: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryThemeColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: Text(
                    hasRejection
                        ? 'RESUBMIT FOR APPROVAL'
                        : 'SUBMIT FOR APPROVAL',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ],
              ] else if (canSaveDraft) ...[
                ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () => _submitProgramme(isDraft: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryThemeColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: const Text(
                    'SAVE AS DRAFT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          );

          // The workflow actions are permission-driven. The signatory label
          // is only a fallback for signers that were configured before the
          // permissions existed (it carries the role name of the approver).
          final canShowNoted =
              _isAdmin ||
              _hasPermission(AppPermissions.auditProgrammeNote) ||
              sigLabel.contains('NOTE') ||
              sigLabel.contains('QMS');
          final canShowApproveReject =
              _isAdmin ||
              _hasPermission(AppPermissions.auditProgrammeApprove) ||
              _hasPermission(AppPermissions.auditProgrammeReject) ||
              sigLabel.contains('APPROV') ||
              sigLabel.contains('QMR');

          final rightActions = canShowDecisions
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canShowNoted)
                      OutlinedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _handleDecide('Noted'),
                        icon: const Icon(Icons.info_outline, size: 16),
                        label: const Text('NOTED'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryThemeColor,
                          side: const BorderSide(color: primaryThemeColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    if (canShowApproveReject) ...[
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : () => _handleReject(),
                        icon: const Icon(
                          Icons.cancel_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'REJECT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _handleDecide('Approve'),
                        icon: const Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'APPROVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ],
                )
              : const SizedBox.shrink();

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [leftActions, rightActions],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleRevise() async {
    if (widget.programmeId == null) return;
    final reason = await RevisionDialog.show(
      context,
      title: 'Revise Audit Programme',
      subtitle:
          'The approved programme is re-opened so you can change it. Its '
          'signatories will have to sign it again, as the next signatories revision.',
    );
    if (reason == null) return;

    setState(() => _isSaving = true);
    try {
      await _service.reviseAuditProgramme(widget.programmeId!, reason: reason);
      if (!mounted) return;
      MotionToast.success(
        toastAlignment: Alignment.topCenter,
        description: const Text(
          'Audit Programme reopened. Make your changes and submit it for approval again.',
        ),
      ).show(context);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      MotionToast.error(
        toastAlignment: Alignment.topCenter,
        description: Text('Failed: $e'),
      ).show(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleReject() async {
    if (widget.programmeId == null) return;
    final reason = await RejectionDialog.show(
      context,
      title: 'Reject Audit Programme',
      subtitle: 'Please provide the reason for rejecting this audit programme.',
    );
    if (reason == null) return;

    setState(() => _isSaving = true);
    try {
      final user = _currentUser ?? await AuthUtil.fetchLoggedUser();
      await _service.decideAuditProgramme(
        widget.programmeId!,
        approverId: user?.id ?? '',
        action: 'Reject',
        comments: reason,
      );
      if (!mounted) return;
      MotionToast.success(
        toastAlignment: Alignment.topCenter,
        description: const Text('Audit Programme rejected with comment.'),
      ).show(context);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      MotionToast.error(
        toastAlignment: Alignment.topCenter,
        description: Text('Failed: $e'),
      ).show(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleDecide(String action) async {
    if (widget.programmeId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Confirm $action'),
        content: Text(
          'Are you sure you want to mark this Audit Programme as $action?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'Approve'
                  ? Colors.green.shade700
                  : primaryThemeColor,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      final user = _currentUser ?? await AuthUtil.fetchLoggedUser();
      await _service.decideAuditProgramme(
        widget.programmeId!,
        approverId: user?.id ?? '',
        action: action,
      );
      if (!mounted) return;
      MotionToast.success(
        toastAlignment: Alignment.topCenter,
        description: Text('Audit Programme $action-d successfully.'),
      ).show(context);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      MotionToast.error(
        toastAlignment: Alignment.topCenter,
        description: Text('Failed: $e'),
      ).show(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Every entry that pairs a team with one of that team's own offices.
  /// The authoritative copy of this rule lives on the backend; this mirrors it
  /// so the user gets the error inline, before a round trip.
  // TEMPORARILY DISABLED (see _submitProgramme).
  // List<String> _selfAuditConflicts() {
  //   final messages = <String>[];
  //   for (final entry in _entries) {
  //     final teamId = entry.selectedTeamId;
  //     final officeId = entry.selectedOfficeId;
  //     if (teamId == null || officeId == null) continue;
  //     if (_conflictMap.isSelfAudit(teamId: teamId, officeId: officeId)) {
  //       messages.add(
  //         _conflictMap.conflictMessage(teamId: teamId, officeId: officeId),
  //       );
  //     }
  //   }
  //   return messages;
  // }

  /// The first input-only day left without text, or null when all are filled.
  int? _emptyTextOnlyDay() {
    final days = _textOnlyDays.toList()..sort();
    for (final day in days) {
      final rows = _entries.where((e) => e.dayNumber == day);
      if (rows.any((e) => e.officeText.trim().isEmpty)) return day;
    }
    return null;
  }

  /// The entries sent to the backend. An input-only day (e.g. Reporting) is
  /// saved as a single typed line: no office, no clause and no team.
  List<Map<String, dynamic>> _buildEntriesPayload() {
    final planId = _existingAuditPlanId ?? 0;

    for (final e in _entries) {
      if (_textOnlyDays.contains(e.dayNumber)) {
        e.selectedOfficeId = null;
        e.selectedTeamId = null;
        e.selectedIsoStandardIds = <int>[];
      }
    }

    return <Map<String, dynamic>>[
      for (final e in _entries)
        e.toBackendDtoJson(
          planId,
          dayDate: _dayDates[e.dayNumber] ?? DateTime.now(),
        ),
    ];
  }

  Future<void> _submitProgramme({required bool isDraft}) async {
    // TEMPORARILY DISABLED: self-audit check, so last year's manual (paper)
    // internal quality audits can be encoded. Re-enable afterwards.
    // final conflicts = _selfAuditConflicts();
    // if (conflicts.isNotEmpty) {
    //   if (mounted) {
    //     MotionToast.error(
    //       toastAlignment: Alignment.topCenter,
    //       description: Text(conflicts.first),
    //     ).show(context);
    //   }
    //   return;
    // }

    // An input-only day must have its text (e.g. "Reporting").
    final emptyDay = _emptyTextOnlyDay();
    if (emptyDay != null) {
      if (mounted) {
        MotionToast.error(
          toastAlignment: Alignment.topCenter,
          description: Text(
            '${_dayDates[emptyDay] == null ? 'A line' : DateFormat('MMMM d, yyyy').format(_dayDates[emptyDay]!)}: enter its text (e.g. Reporting) or remove the date.',
          ),
        ).show(context);
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isDraft ? 'Confirm Save as Draft' : 'Confirm Submit'),
          content: Text(
            isDraft
                ? 'Are you sure you want to save this as draft?'
                : 'Are you sure you want to submit this for approval?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('No', style: TextStyle(color: primaryThemeColor)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Yes', style: TextStyle(color: primaryThemeColor)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    final allDates = _dayDates.values.toList()..sort();
    final startDate = allDates.isNotEmpty ? allDates.first : DateTime.now();
    final endDate = allDates.isNotEmpty
        ? allDates.last
        : DateTime.now().add(const Duration(days: 30));

    final payload = {
      'id': widget.programmeId ?? 0,
      'rowVersion': _existingRowVersion,
      'isDeleted': _existingIsDeleted,
      'year': DateTime.now().year,
      'for': _forController.text,
      'from': _fromController.text,
      'purpose': _purposeController.text,
      'scopeAndFreqAudit': _scopeController.text,
      'internalAuditSched': _internalAuditSchedController.text,
      'auditPlanObjective': _auditPlanObjectiveController.text,
      'scopeOfAudit': _scopeOfAuditController.text,
      'objectives': _objectivesController.text
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList()
          .asMap()
          .entries
          .map((e) => {'id': 0, 'sortOrder': e.key, 'description': e.value})
          .toList(),
      'auditCriteria': _criteriaController.text,
      'auditMethodology': _methodologyController.text,
      'selectionAndEvaluationOfAuditors': _auditorSelectionController.text,
      'reporting': _reportingController.text,
      'verificationOfPreviousNonconformities': _verificationController.text,
      'auditLimitations': _limitationsController.text,
      'auditPlan': [
        {
          'id': _existingAuditPlanId ?? 0,
          'auditProgrammeId': widget.programmeId ?? 0,
          // FIX: was missing — AuditPlanDto.PlanName is `required`; every
          // save was crashing the backend with a 400 JsonException before
          // this field existed on the payload.
          'planName': _planNameController.text,
          'startDate': startDate.toIso8601String(),
          'endDate': endDate.toIso8601String(),
          'entries': _buildEntriesPayload(),
        },
      ],
    };

    setState(() => _isSaving = true);
    try {
      final programme = AuditProgramme.fromJson(payload);
      final saved = await _service.addOrUpdateAuditProgramme(programme);

      final targetId = widget.programmeId ?? saved.id;
      if (!isDraft && targetId > 0) {
        final user = _currentUser ?? await AuthUtil.fetchLoggedUser();
        await _service.submitAuditProgramme(targetId, userId: user?.id);
      }

      if (!mounted) return;
      MotionToast.success(
        toastAlignment: Alignment.topCenter,
        description: Text(
          isDraft ? 'Saved as draft' : 'Submitted for approval',
        ),
      ).show(context);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      MotionToast.error(
        toastAlignment: Alignment.topCenter,
        description: Text('Failed to save: $e'),
      ).show(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 960,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: mainBgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: primaryThemeColor,
                        ),
                      )
                    : _errorMessage != null
                    ? Center(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_loadedProgramme?.latestRejection != null)
                              RejectionBanner(
                                rejection: _loadedProgramme!.latestRejection!,
                                onViewHistory: () => ApprovalHistoryDialog.show(
                                  context,
                                  title: 'Audit Programme',
                                  history: _loadedProgramme!.approvalHistory,
                                ),
                              ),
                            if (_loadedProgramme?.signatories.isNotEmpty ==
                                true)
                              _buildSignatoriesCard(),
                            _buildCard(
                              title: 'PROGRAMME HEADER',
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: _forController,
                                          decoration: _inputDecoration('FOR'),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: TextFormField(
                                          controller: _fromController,
                                          decoration: _inputDecoration('FROM'),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _purposeController,
                                    maxLines: 2,
                                    decoration: _inputDecoration('PURPOSE'),
                                  ),
                                  const SizedBox(height: 12),
                                  // FIX: was missing — no UI control ever
                                  // existed for the plan's required name.
                                  TextFormField(
                                    controller: _planNameController,
                                    decoration: _inputDecoration('PLAN NAME'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            _buildCard(
                              title:
                                  'I. OBJECTIVES & II. SCOPE AND FREQUENCY OF AUDIT',
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _objectivesController,
                                    maxLines: 4,
                                    decoration: _inputDecoration(
                                      'I. OBJECTIVES',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _scopeController,
                                    maxLines: 3,
                                    decoration: _inputDecoration(
                                      'II. SCOPE AND FREQUENCY OF AUDIT',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            AuditPlanEntriesSection(
                              internalAuditSchedController:
                                  _internalAuditSchedController,
                              auditPlanObjectiveController:
                                  _auditPlanObjectiveController,
                              scopeOfAuditController: _scopeOfAuditController,
                              entries: _entries,
                              dayDates: _dayDates,
                              textOnlyDays: _textOnlyDays,
                              offices: _offices,
                              standards: _standards,
                              teams: _teams,
                              teamsMessage: _teamsMessage,
                              conflictMap: _conflictMap,
                              onAddDay: _addDay,
                              onAddRowToDay: _addRowToDay,
                              onRemoveEntry: _removeEntry,
                              onRemoveDay: _removeDay,
                              onPickDayDate: _pickDayDate,
                            ),
                            const SizedBox(height: 16),

                            _buildCard(
                              title:
                                  'IV - IX. AUDIT SPECIFICATIONS & PROCEDURES',
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _criteriaController,
                                    maxLines: 4,
                                    decoration: _inputDecoration(
                                      'IV. AUDIT CRITERIA',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _methodologyController,
                                    maxLines: 4,
                                    decoration: _inputDecoration(
                                      'V. AUDIT METHODOLOGY',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _auditorSelectionController,
                                    maxLines: 2,
                                    decoration: _inputDecoration(
                                      'VI. SELECTION AND EVALUATION OF AUDITORS',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _reportingController,
                                    maxLines: 2,
                                    decoration: _inputDecoration(
                                      'VII. REPORTING',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _verificationController,
                                    maxLines: 2,
                                    decoration: _inputDecoration(
                                      'VIII. VERIFICATION OF PREVIOUS NONCONFORMITIES / FOLLOW UP ACTIONS',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _limitationsController,
                                    maxLines: 3,
                                    decoration: _inputDecoration(
                                      'IX. AUDIT LIMITATIONS',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(
              255,
              226,
              114,
              114,
            ).withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: primaryThemeColor,
              letterSpacing: 0.5,
            ),
          ),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }
}

// =============================================================================
// 3. AUDIT PLAN ENTRIES SECTION
// =============================================================================

class AuditPlanEntriesSection extends StatefulWidget {
  final TextEditingController internalAuditSchedController;
  final TextEditingController auditPlanObjectiveController;
  final TextEditingController scopeOfAuditController;
  final List<AuditPlanEntryRow> entries;
  final Map<int, DateTime> dayDates;

  /// Days that show a single input instead of office / clause / team rows.
  final Set<int> textOnlyDays;
  final List<OfficeDto> offices;
  final List<IsoStandardDto> standards;
  final List<TeamDto> teams;

  /// Why [teams] is empty, when the list could not be loaded (e.g. the user
  /// may not view teams). Shown in the team dropdown instead of a bare
  /// "No options available".
  final String? teamsMessage;
  final TeamOfficeConflictMap conflictMap;

  /// Called with `true` to add an input-only day (e.g. Reporting) and with
  /// `false` to add a normal day with schedule rows.
  final void Function(bool textOnly) onAddDay;
  final void Function(int day) onAddRowToDay;
  final void Function(AuditPlanEntryRow entry) onRemoveEntry;
  final void Function(int day) onRemoveDay;
  final Future<void> Function(int day) onPickDayDate;

  const AuditPlanEntriesSection({
    super.key,
    required this.internalAuditSchedController,
    required this.auditPlanObjectiveController,
    required this.scopeOfAuditController,
    required this.entries,
    required this.dayDates,
    required this.textOnlyDays,
    required this.offices,
    required this.standards,
    required this.teams,
    this.teamsMessage,
    required this.conflictMap,
    required this.onAddDay,
    required this.onAddRowToDay,
    required this.onRemoveEntry,
    required this.onRemoveDay,
    required this.onPickDayDate,
  });

  @override
  State<AuditPlanEntriesSection> createState() =>
      _AuditPlanEntriesSectionState();
}

/// The selected clauses as chips, followed by a text field. Typing narrows a
/// suggestion list (by clause number or name); picking one, pressing Enter, or
/// typing exact clause numbers separated by commas / spaces ("4.1, 4.2.a")
/// adds them. The arrow still opens the full picker dialog.
class _ClauseTypeAhead extends StatefulWidget {
  const _ClauseTypeAhead({
    super.key,
    required this.standards,
    required this.selected,
    required this.onChanged,
    required this.search,
    required this.decoration,
    required this.onOpenPicker,
  });

  final List<IsoStandardDto> standards;
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;
  final List<IsoStandardDto> Function(String query) search;
  final InputDecoration decoration;
  final VoidCallback onOpenPicker;

  @override
  State<_ClauseTypeAhead> createState() => _ClauseTypeAheadState();
}

class _ClauseTypeAheadState extends State<_ClauseTypeAhead> {
  static const Color _accent = primaryColor;

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  IsoStandardDto? _byId(int id) {
    for (final s in widget.standards) {
      if (s.id == id) return s;
    }
    return null;
  }

  void _add(Iterable<IsoStandardDto> items) {
    final next = List<int>.from(widget.selected);
    for (final s in items) {
      if (!next.contains(s.id)) next.add(s.id);
    }
    if (next.length != widget.selected.length) widget.onChanged(next);
  }

  void _remove(int id) =>
      widget.onChanged(widget.selected.where((e) => e != id).toList());

  /// Beyond this many clauses the box shows the first few and a "+N more"
  /// chip, so a row with every chapter ticked stays one short line or two.
  static const int _kCollapsedCount = 8;
  bool _expanded = false;

  List<int> get _shown => _expanded || widget.selected.length <= _kCollapsedCount
      ? widget.selected
      : widget.selected.sublist(0, _kCollapsedCount);

  int get _hiddenCount => widget.selected.length - _shown.length;

  /// A plain container instead of Material's Chip: a form with many rows keeps
  /// dozens of these on screen, and Chip is far heavier to build and paint.
  Widget _clauseChip(int id) {
    final standard = _byId(id);
    final label = standard == null
        ? '#$id'
        : (standard.clause.isNotEmpty ? standard.clause : standard.displayLabel);
    return Container(
      key: ValueKey<int>(id),
      height: 20,
      padding: const EdgeInsets.only(left: 6, right: 2),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _accent.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: _accent)),
          const SizedBox(width: 2),
          InkWell(
            onTap: () => _remove(id),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close, size: 11, color: _accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreChip(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 20,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: _accent.withValues(alpha: .5)),
        ),
        child: Text(text, style: const TextStyle(fontSize: 10, color: _accent)),
      ),
    );
  }

  /// Clauses named exactly by [text]; null when any word is not a clause, so
  /// half-typed text falls back to the suggestion list instead.
  List<IsoStandardDto>? _exactMatches(String text) {
    final words = text
        .split(RegExp(r'[,;\s]+'))
        .map((w) => w.trim().toLowerCase())
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const [];
    final found = <IsoStandardDto>[];
    for (final w in words) {
      final match = widget.standards
          .where((s) => s.clause.trim().toLowerCase() == w)
          .toList();
      if (match.isEmpty) return null;
      found.add(match.first);
    }
    return found;
  }

  void _commitText(String text, VoidCallback pickHighlighted) {
    final exact = _exactMatches(text);
    if (exact != null && exact.isNotEmpty) {
      _add(exact);
      _controller.clear();
      return;
    }
    pickHighlighted();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<IsoStandardDto>(
      textEditingController: _controller,
      focusNode: _focus,
      displayStringForOption: (o) => o.displayLabel,
      optionsBuilder: (value) {
        final query = value.text.trim();
        if (query.isEmpty) return const Iterable<IsoStandardDto>.empty();
        return widget
            .search(query)
            .where((s) => !widget.selected.contains(s.id))
            .take(30);
      },
      onSelected: (option) {
        _add([option]);
        _controller.clear();
        _focus.requestFocus();
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return InputDecorator(
          decoration: widget.decoration.copyWith(
            suffixIcon: IconButton(
              tooltip: 'Browse all clauses',
              icon: const Icon(Icons.arrow_drop_down, color: _accent),
              onPressed: widget.onOpenPicker,
            ),
          ),
          isFocused: focusNode.hasFocus,
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final id in _shown) _clauseChip(id),
              if (_hiddenCount > 0)
                _moreChip('+$_hiddenCount more', () {
                  setState(() => _expanded = true);
                })
              else if (_expanded && widget.selected.length > _kCollapsedCount)
                _moreChip('show less', () {
                  setState(() => _expanded = false);
                }),
              SizedBox(
                width: 130,
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration.collapsed(
                    hintText: widget.selected.isEmpty
                        ? 'Type or select clause(s)'
                        : 'Add clause…',
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  onChanged: (text) {
                    // A comma or semicolon ends a clause number.
                    if (text.contains(',') || text.contains(';')) {
                      _commitText(text, () {});
                    }
                  },
                  onSubmitted: (text) => _commitText(text, onFieldSubmitted),
                ),
              ),
            ],
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, maxWidth: 360),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, i) {
                  final option = options.elementAt(i);
                  final highlighted =
                      AutocompleteHighlightedOption.of(context) == i;
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Container(
                      color: highlighted ? _accent.withValues(alpha: .10) : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Text(
                        option.displayLabel,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AuditPlanEntriesSectionState extends State<AuditPlanEntriesSection> {
  static const Color primaryThemeColor = primaryColor;

  InputDecoration _dropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.grey.shade700,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: primaryThemeColor, width: 1.5),
      ),
    );
  }

  /// Standards whose clause number or name contains every word typed
  /// (case-insensitive); all of them when nothing is typed.
  List<IsoStandardDto> _filteredStandards(String query) {
    final words = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return widget.standards;
    return widget.standards.where((s) {
      final haystack = '${s.clause} ${s.name ?? ''} ${s.displayLabel}'.toLowerCase();
      return words.every(haystack.contains);
    }).toList();
  }

  Future<void> _selectStandards(
    BuildContext context,
    AuditPlanEntryRow entry,
  ) async {
    final List<int> tempSelected = List<int>.from(entry.selectedIsoStandardIds);
    var query = '';

    final result = await showDialog<List<int>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Select Standard Chapters',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: primaryThemeColor,
                ),
              ),
              content: SizedBox(
                width: 360,
                child: widget.standards.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No standards available',
                          style: TextStyle(fontSize: 12),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Search by clause number or standard name.
                          TextField(
                            autofocus: true,
                            onChanged: (v) =>
                                setDialogState(() => query = v.trim()),
                            style: const TextStyle(fontSize: 13),
                            decoration: _dropdownDecoration('Search clause or standard')
                                .copyWith(
                              hintText: 'e.g. 8.5 or operation',
                              prefixIcon: const Icon(Icons.search, size: 18),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${tempSelected.length} selected',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Flexible(
                            child: _filteredStandards(query).isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Text(
                                      'No clause or standard matches your search.',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  )
                                : ListView(
                        shrinkWrap: true,
                        children: _filteredStandards(query).map((std) {
                          final checked = tempSelected.contains(std.id);
                          return CheckboxListTile(
                            dense: true,
                            activeColor: primaryThemeColor,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              std.displayLabel,
                              style: const TextStyle(fontSize: 13),
                            ),
                            value: checked,
                            onChanged: (val) {
                              setDialogState(() {
                                if (val == true) {
                                  if (!tempSelected.contains(std.id)) {
                                    tempSelected.add(std.id);
                                  }
                                } else {
                                  tempSelected.remove(std.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                          ),
                        ],
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, null),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, tempSelected),
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      color: primaryThemeColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() => entry.selectedIsoStandardIds = result);
    }
  }

  Widget _buildOfficeCombo(
    AuditPlanEntryRow entry,
    StateSetter setRowState, {
    String? errorText,
  }) {
    return RawAutocomplete<OfficeDto>(
      textEditingController: entry.officeTextController,
      focusNode: entry.officeFocusNode,
      optionsBuilder: (TextEditingValue value) {
        if (value.text.trim().isEmpty) return widget.offices;
        final query = value.text.trim().toLowerCase();
        return widget.offices.where(
          (o) => o.name.toLowerCase().contains(query),
        );
      },
      displayStringForOption: (o) => o.name,
      onSelected: (OfficeDto selection) {
        setRowState(() {
          entry.selectedOfficeId = selection.id;
          entry.officeText = selection.name;
        });
      },
      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
        return TextFormField(
          controller: textController,
          focusNode: focusNode,
          style: const TextStyle(fontSize: 12),
          decoration: _dropdownDecoration('ORGANIZATIONAL UNIT AND PROCESSES')
              .copyWith(
                hintText: 'Select or type office/process',
                hintStyle: const TextStyle(fontSize: 12),
                errorText: errorText,
                errorMaxLines: 4,
                suffixIcon: const Icon(
                  Icons.arrow_drop_down,
                  color: primaryThemeColor,
                ),
              ),
          // Per keystroke only the entry is updated; nothing on screen depends
          // on it, so there is no rebuild while typing.
          onChanged: (val) {
            entry.officeText = val;
            final match = widget.offices.where((o) => o.name == val);
            entry.selectedOfficeId = match.isNotEmpty ? match.first.id : null;
          },
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, minWidth: 260),
              child: options.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'No matches — your typed text will be saved as a new process name',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, i) {
                        final option = options.elementAt(i);
                        return InkWell(
                          onTap: () => onSelected(option),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Text(
                              option.name,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }

  /// "Add Day" with a choice: a normal day (schedule rows) or an input-only
  /// day such as Reporting.
  Widget _buildAddDayMenu() {
    return PopupMenuButton<bool>(
      tooltip: 'Add Date',
      onSelected: widget.onAddDay,
      itemBuilder: (context) => const [
        PopupMenuItem<bool>(
          value: false,
          child: Text(
            'Date with schedule rows',
            style: TextStyle(fontSize: 12),
          ),
        ),
        PopupMenuItem<bool>(
          value: true,
          child: Text(
            'Input-only line (e.g. Reporting)',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: primaryThemeColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_month, size: 16, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Add Date',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: Colors.white),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<int, List<AuditPlanEntryRow>> grouped = {};
    for (final e in widget.entries) {
      grouped.putIfAbsent(e.dayNumber, () => []).add(e);
    }
    final sortedDays = grouped.keys.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'III. INTERNAL AUDIT SCHEDULE',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: primaryThemeColor,
              letterSpacing: 0.5,
            ),
          ),
          const Divider(height: 20),
          TextFormField(
            controller: widget.internalAuditSchedController,
            maxLines: 3,
            style: const TextStyle(fontSize: 13),
            decoration: _dropdownDecoration('INTERNAL AUDIT SCHEDULE').copyWith(
              hintText:
                  'e.g. Internal Quality Audit will be conducted on April 25–28, '
                  'May 23–26, and July 4. Follow-up audit will be conducted on '
                  'October 3–5, October 24–26, and November 8.',
              hintStyle: const TextStyle(fontSize: 12),
              hintMaxLines: 4,
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: widget.auditPlanObjectiveController,
            maxLines: 2,
            style: const TextStyle(fontSize: 13),
            decoration: _dropdownDecoration('AUDIT PLAN OBJECTIVE'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: widget.scopeOfAuditController,
            maxLines: 2,
            style: const TextStyle(fontSize: 13),
            decoration: _dropdownDecoration('SCOPE OF AUDIT'),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SCHEDULE',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: const Color.fromARGB(255, 228, 100, 100),
                  letterSpacing: 0.5,
                ),
              ),
              _buildAddDayMenu(),
            ],
          ),
          const Divider(height: 20),

          for (final day in sortedDays) _buildDayGroup(day, grouped[day]!),
        ],
      ),
    );
  }

  /// The single input of an input-only day (e.g. "Reporting").
  Widget _buildTextOnlyRow(AuditPlanEntryRow entry) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: entry.officeTextController,
        style: const TextStyle(fontSize: 12),
        decoration: _dropdownDecoration('REPORTING / ACTIVITY').copyWith(
          filled: true,
          fillColor: Colors.white,
          hintText: 'e.g. Reporting',
          hintStyle: const TextStyle(fontSize: 12),
          helperText: 'Printed as this day\'s only line.',
        ),
        onChanged: (val) {
          entry.officeText = val;
          entry.selectedOfficeId = null;
        },
      ),
    );
  }

  Widget _buildDayGroup(int day, List<AuditPlanEntryRow> dayEntries) {
    final date = widget.dayDates[day] ?? DateTime.now();
    final isTextOnly =
        widget.textOnlyDays.contains(day) && dayEntries.length == 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE5E5E5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => widget.onPickDayDate(day),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat('MMMM d, yyyy').format(date).toUpperCase(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.edit_calendar,
                          size: 14,
                          color: primaryThemeColor,
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.dayDates.length > 1)
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.redAccent,
                    ),
                    tooltip: 'Remove this date',
                    onPressed: () => widget.onRemoveDay(day),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          if (isTextOnly)
            _buildTextOnlyRow(dayEntries.first)
          else ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: dayEntries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              // Each row repaints on its own: typing in one office box or
              // adding a clause must not rebuild every other row.
              itemBuilder: (context, i) => RepaintBoundary(
                key: ObjectKey(dayEntries[i]),
                child: StatefulBuilder(
                  builder: (context, setRowState) => _buildEntryRow(
                    dayEntries[i],
                    dayEntries.length,
                    setRowState,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => widget.onAddRowToDay(day),
                icon: const Icon(Icons.add, size: 16, color: primaryThemeColor),
                label: Text(
                  'Add Row to this date',
                  style: const TextStyle(
                    fontSize: 12,
                    color: primaryThemeColor,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Clauses taken from a row with "Copy clauses", ready to paste elsewhere.
  List<int> _copiedClauses = const [];

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  /// Rows that take clauses: every row except the input-only days (e.g.
  /// Reporting), which carry no clause.
  Iterable<AuditPlanEntryRow> get _clauseRows =>
      widget.entries.where((e) => !widget.textOnlyDays.contains(e.dayNumber));

  void _onClauseAction(String action, AuditPlanEntryRow entry) {
    switch (action) {
      case 'copy':
        setState(() => _copiedClauses = List<int>.from(entry.selectedIsoStandardIds));
        _toast(
          'Copied ${_copiedClauses.length} clause(s). Use "Paste clauses" on another row.',
        );
        break;
      case 'paste':
        setState(() => entry.selectedIsoStandardIds = List<int>.from(_copiedClauses));
        break;
      case 'all':
        final ids = List<int>.from(entry.selectedIsoStandardIds);
        var rows = 0;
        setState(() {
          for (final other in _clauseRows) {
            if (identical(other, entry)) continue;
            other.selectedIsoStandardIds = List<int>.from(ids);
            rows++;
          }
        });
        _toast('Clauses copied to $rows other row(s).');
        break;
    }
  }

  Widget _clauseMenu(AuditPlanEntryRow entry) {
    final hasClauses = entry.selectedIsoStandardIds.isNotEmpty;
    final canPaste = _copiedClauses.isNotEmpty;
    final hasOtherRows = _clauseRows.any((e) => !identical(e, entry));

    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String text, {
      required bool enabled,
    }) => PopupMenuItem<String>(
      value: value,
      enabled: enabled,
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );

    return PopupMenuButton<String>(
      tooltip: 'Copy clauses to other rows',
      icon: const Icon(Icons.copy_all_outlined, size: 20, color: primaryThemeColor),
      onSelected: (a) => _onClauseAction(a, entry),
      itemBuilder: (_) => [
        item('copy', Icons.copy_outlined, 'Copy clauses', enabled: hasClauses),
        item(
          'paste',
          Icons.content_paste_outlined,
          canPaste
              ? 'Paste clauses (${_copiedClauses.length})'
              : 'Paste clauses',
          enabled: canPaste,
        ),
        item(
          'all',
          Icons.library_add_check_outlined,
          'Copy to all other rows',
          enabled: hasClauses && hasOtherRows,
        ),
      ],
    );
  }

  Widget _buildEntryRow(
    AuditPlanEntryRow entry,
    int rowsInThisDay,
    StateSetter setRowState,
  ) {
    final safeTeamValue = widget.teams.any((t) => t.id == entry.selectedTeamId)
        ? entry.selectedTeamId
        : null;

    // Inline self-audit detection: both fields chosen + a team member whose
    // home office is the selected organizational unit.
    // TEMPORARILY DISABLED so last year's paper audits can be encoded.
    // final selfAudit =
    //     entry.selectedTeamId != null &&
    //     entry.selectedOfficeId != null &&
    //     widget.conflictMap.isSelfAudit(
    //       teamId: entry.selectedTeamId,
    //       officeId: entry.selectedOfficeId,
    //     );
    // final selfAuditMessage = selfAudit
    //     ? widget.conflictMap.conflictMessage(
    //         teamId: entry.selectedTeamId!,
    //         officeId: entry.selectedOfficeId!,
    //       )
    //     : null;
    final bool selfAudit = _kSelfAuditCheckEnabled;
    final String? selfAuditMessage = null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: selfAudit ? const Color(0xFFFDECEA) : Colors.grey.shade50,
        border: Border.all(
          color: selfAudit ? Colors.red.shade400 : Colors.grey.shade300,
          width: selfAudit ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          bool isWide = constraints.maxWidth > 800;

          Widget officeCombo = _buildOfficeCombo(
            entry,
            setRowState,
            errorText: selfAuditMessage,
          );

          Widget standardMultiSelect = _ClauseTypeAhead(
            key: ObjectKey(entry),
            standards: widget.standards,
            selected: entry.selectedIsoStandardIds,
            search: _filteredStandards,
            decoration: _dropdownDecoration('STANDARD CHAPTER'),
            onChanged: (ids) =>
                setRowState(() => entry.selectedIsoStandardIds = ids),
            onOpenPicker: () => _selectStandards(context, entry),
          );

          Widget teamDropdown = DropdownButtonFormField<int>(
            initialValue: safeTeamValue,
            isExpanded: true,
            hint: const Text('Select Team', style: TextStyle(fontSize: 12)),
            decoration: _dropdownDecoration('AUDIT TEAM').copyWith(
              errorText: selfAuditMessage ?? widget.teamsMessage,
              errorMaxLines: 4,
            ),
            items: widget.teams.isEmpty
                ? [
                    const DropdownMenuItem<int>(
                      value: null,
                      child: Text(
                        'No audit teams yet — add one in Settings > Auditor Team',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ]
                : widget.teams
                      .map(
                        (team) => DropdownMenuItem<int>(
                          value: team.id,
                          child: Text(
                            team.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      )
                      .toList(),
            onChanged: widget.teams.isEmpty
                ? null
                : (val) => setRowState(() => entry.selectedTeamId = val),
          );

          Widget removeButton = IconButton(
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.redAccent,
              size: 20,
            ),
            onPressed: rowsInThisDay > 1
                ? () => widget.onRemoveEntry(entry)
                : null,
            tooltip: 'Remove Row',
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 3, child: officeCombo),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: standardMultiSelect),
                _clauseMenu(entry),
                const SizedBox(width: 4),
                Expanded(flex: 3, child: teamDropdown),
                const SizedBox(width: 4),
                removeButton,
              ],
            );
          } else {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [_clauseMenu(entry), removeButton],
                ),
                officeCombo,
                const SizedBox(height: 8),
                standardMultiSelect,
                const SizedBox(height: 8),
                teamDropdown,
              ],
            );
          }
        },
      ),
    );
  }
}