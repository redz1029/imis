// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:imis/constant/constant.dart';
// import 'package:imis/qms_documents/dcrrf/models/pap_dcrrf.dart';
// import 'package:imis/qms_documents/dcrrf/models/pap_dcrrf_history.dart';
// import 'package:imis/qms_documents/dcrrf/services/dcrrf_history_service.dart';
// import 'package:imis/qms_documents/print_preview/dcrrf_print_preview.dart';
// import 'package:intl/intl.dart';
// import 'package:motion_toast/motion_toast.dart';

// enum DcrrfType { newDoc, revision, deletion }

// enum DcrrfDecision { denied, approved }

// class DcrrfTab extends StatefulWidget {
//   final int? procedureId;
//   final Map<String, String> Function() header;
//   final String initiatorName;
//   final String? initiatorUserId;
//   final PapDcrrfService service;
//   final PapDcrrf? existing;
//   final void Function(PapDcrrf saved)? onSaved;

//   const DcrrfTab({
//     super.key,
//     required this.procedureId,
//     required this.header,
//     required this.initiatorName,
//     required this.service,
//     this.initiatorUserId,
//     this.existing,
//     this.onSaved,
//   });

//   @override
//   State<DcrrfTab> createState() => DcrrfTabState();
// }

// class DcrrfTabState extends State<DcrrfTab> {
//   static const _aAmended = 'Document Amended/Prepared';
//   static const _aHistory = 'Revision History Log Updated';
//   static const _aMaster = 'Master list Updated';
//   static const _aIssued = 'Document Issued';
//   static const _actionLabels = [_aAmended, _aHistory, _aMaster, _aIssued];

//   final _formKey = GlobalKey<FormState>();
//   final _initiator = TextEditingController();
//   final _reference = TextEditingController();
//   final _manualTitle = TextEditingController(text: 'QMS-DOCUMENTS');
//   final _docTitle = TextEditingController();
//   final _docCode = TextEditingController();
//   final _revNo = TextEditingController();
//   final _details = TextEditingController();
//   final _justification = TextEditingController();
//   final _denialReason = TextEditingController();
//   final Map<String, TextEditingController> _sig = {
//     for (final a in _actionLabels) a: TextEditingController(),
//   };
//   final Map<String, DateTime?> _actDate = {
//     for (final a in _actionLabels) a: null,
//   };

//   PapDcrrf? _record;
//   DateTime _date = DateTime.now();
//   DcrrfType? _type;
//   DcrrfDecision? _decision;
//   List<PapDcrrfHistoryLog> _history = [];

//   bool _loading = true;
//   bool _saving = false;
//   bool _dirty = false;
//   String? _error;

//   bool get _locked => _record == null || (_record!.id ?? 0) == 0;
//   bool get _detailsFromHistory => _history.isNotEmpty;
//   @override
//   void initState() {
//     super.initState();
//     _record = widget.existing;
//     WidgetsBinding.instance.addPostFrameCallback((_) => reload());
//   }

//   @override
//   void dispose() {
//     for (final c in [
//       _initiator,
//       _reference,
//       _manualTitle,
//       _docTitle,
//       _docCode,
//       _revNo,
//       _details,
//       _justification,
//       _denialReason,
//     ]) {
//       c.dispose();
//     }
//     for (final c in _sig.values) {
//       c.dispose();
//     }
//     super.dispose();
//   }

//   List<PapDcrrfHistoryLog> _sorted(List<PapDcrrfHistoryLog> rows) {
//     final s = [...rows];
//     s.sort((a, b) {
//       final c = (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0));
//       return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
//     });
//     return s;
//   }

//   DateTime? _valid(DateTime? d) => (d == null || d.year < 2000) ? null : d;

//   Future<void> reload() async {
//     if (_dirty || !mounted) return;
//     setState(() {
//       _loading = true;
//       _error = null;
//     });

//     List<PapDcrrfHistoryLog> rows = const [];
//     PapDcrrf? fetched;
//     String? error;
//     final id = widget.procedureId;
//     if (id != null) {
//       try {
//         final results = await Future.wait([
//           widget.service.getHistory(id),
//           widget.service.getByProcedureId(id),
//         ]);
//         final hist = results[0] as PapDcrrfHistory;
//         fetched = results[1] as PapDcrrf?;
//         rows = _sorted([
//           for (final r
//               in hist.policyAndProcedureLogList ?? const <PapDcrrfHistoryLog>[])
//             if (r.isDeleted != true) r,
//         ]);
//       } catch (e) {
//         error = 'Failed to load DCRRF';
//       }
//     }
//     if (!mounted) return;

//     final h = widget.header();
//     final latest = rows.isEmpty ? null : rows.last;
//     final rec = fetched ?? _record;

//     setState(() {
//       _record = rec;
//       _history = rows.reversed.toList();
//       _error = error;

//       // _docTitle.text = h['title'] ?? '';
//       // final code = (h['docCode'] ?? '').trim();
//       // _docCode.text = code.isNotEmpty ? code : (latest?.documentCode ?? '');

//       // if (rec != null) {
//       //   _applyRecord(rec, h);
//       // } else {
//       //   final owner = (h['owner'] ?? '').trim();
//       //   _initiator.text = owner.isNotEmpty ? owner : widget.initiatorName;
//       //   _date = DateTime.now();

//       //   if (latest == null) {
//       //     _type = DcrrfType.newDoc;
//       //     final rev = (h['revision'] ?? '').trim();
//       //     _revNo.text = rev.isNotEmpty ? rev : '0';
//       //   } else {
//       //     final lastRev = (latest.revision ?? '').trim();
//       //     final n = int.tryParse(lastRev);
//       //     _revNo.text = n == null ? lastRev : '${n + 1}';
//       //   }
//       // }
//       // _loading = false;

//       _docTitle.text = h['title'] ?? '';
//       final code = (h['docCode'] ?? '').trim();
//       _docCode.text = code.isNotEmpty ? code : (latest?.documentCode ?? '');

//       // Details/reasons come from the latest history log (read-only).
//       _details.text = (latest?.reasons ?? '').trim();

//       if (rec != null) {
//         _applyRecord(rec, h);
//       } else {
//         final owner = (h['owner'] ?? '').trim();
//         _initiator.text = owner.isNotEmpty ? owner : widget.initiatorName;
//         _date = DateTime.now();

//         if (latest == null) {
//           _type = DcrrfType.newDoc;
//           final rev = (h['revision'] ?? '').trim();
//           _revNo.text = rev.isNotEmpty ? rev : '0';
//         } else {
//           final lastRev = (latest.revision ?? '').trim();
//           final n = int.tryParse(lastRev);
//           _revNo.text =
//               n == null ? (lastRev.isEmpty ? '1' : lastRev) : '${n + 1}';
//         }
//       }
//       _loading = false;
//     });
//   }

//   void _applyRecord(PapDcrrf e, Map<String, String> h) {
//     final owner = (h['owner'] ?? '').trim();
//     _initiator.text = owner.isNotEmpty ? owner : widget.initiatorName;
//     _date = _valid(e.date) ?? DateTime.now();
//     _reference.text = e.referenceNo ?? '';
//     _manualTitle.text =
//         (e.manualTitle ?? '').isEmpty ? 'QMS-DOCUMENTS' : e.manualTitle!;
//     _revNo.text = e.revisionNo ?? '';
//     _justification.text = e.justification ?? '';
//     _denialReason.text = e.suggestionForRevision ?? '';

//     _type =
//         e.isNew == true
//             ? DcrrfType.newDoc
//             : e.isRevision == true
//             ? DcrrfType.revision
//             : e.isDeletion == true
//             ? DcrrfType.deletion
//             : null;

//     _decision =
//         e.isRequestApproved == true
//             ? DcrrfDecision.approved
//             : e.isRequestDenied == true
//             ? DcrrfDecision.denied
//             : null;

//     _actDate[_aAmended] = _valid(e.documentAmendedDate);
//     _actDate[_aHistory] = _valid(e.revisionHistoryLogUpdatedDate);
//     _actDate[_aMaster] = _valid(e.masterListUpdatedDate);
//     _actDate[_aIssued] = _valid(e.documentIssuedDate);
//   }

//   PapDcrrf _collect() {
//     final rec = _record;
//     return PapDcrrf(
//       id: rec?.id ?? 0,
//       isDeleted: false,
//       rowVersion: rec?.rowVersion,
//       policyAndProcedureId: widget.procedureId,
//       initiatorUserId: rec?.initiatorUserId ?? widget.initiatorUserId,
//       date: _date,
//       referenceNo: _reference.text.trim(),
//       manualTitle: _manualTitle.text.trim(),
//       isNew: _type == DcrrfType.newDoc,
//       isRevision: _type == DcrrfType.revision,
//       isDeletion: _type == DcrrfType.deletion,
//       revisionNo: _revNo.text.trim(),
//       justification: _justification.text.trim(),
//       isRequestDenied: _decision == DcrrfDecision.denied,
//       isRequestApproved: _decision == DcrrfDecision.approved,
//       suggestionForRevision: _denialReason.text.trim(),
//       approvedByUserId: rec?.approvedByUserId,
//       documentAmendedDate: _actDate[_aAmended],
//       revisionHistoryLogUpdatedDate: _actDate[_aHistory],
//       masterListUpdatedDate: _actDate[_aMaster],
//       documentIssuedDate: _actDate[_aIssued],
//       postingDate: rec?.postingDate,
//     );
//   }

//   Future<void> _save() async {
//     if (_saving) return;
//     if (!_formKey.currentState!.validate()) return;

//     if (_type == null) {
//       MotionToast.warning(
//         title: const Text('Required'),
//         description: const Text('Please tick New, Revision, or Deletion.'),
//         toastAlignment: Alignment.center,
//       ).show(context);
//       return;
//     }

//     if (widget.procedureId == null) {
//       MotionToast.warning(
//         title: const Text('Save the document first'),
//         description: const Text('Save the procedure before saving the DCRRF.'),
//         toastAlignment: Alignment.center,
//       ).show(context);
//       return;
//     }

//     setState(() => _saving = true);
//     try {
//       final saved = await widget.service.save(_collect());
//       if (!mounted) return;
//       setState(() {
//         _record = saved;
//         _dirty = false;
//       });
//       widget.onSaved?.call(saved);
//       MotionToast.success(
//         title: const Text('Success'),
//         description: const Text('DCRRF saved'),
//         toastAlignment: Alignment.center,
//       ).show(context);
//     } catch (e) {
//       if (!mounted) return;
//       MotionToast.error(
//         title: const Text('Failed to Save'),
//         description: Text('$e', maxLines: 3, overflow: TextOverflow.ellipsis),
//         toastAlignment: Alignment.center,
//       ).show(context);
//     } finally {
//       if (mounted) setState(() => _saving = false);
//     }
//   }

//   void _printPreview() {
//     DcrrfPrintPreview.open(
//       DcrrfPrintData(
//         initiatorName: _initiator.text.trim(),
//         date: _date,
//         referenceNo: _reference.text.trim(),
//         manualTitle: _manualTitle.text.trim(),
//         documentTitle: _docTitle.text.trim(),
//         documentCode: _docCode.text.trim(),
//         revisionNumber: _revNo.text.trim(),
//         requestType: switch (_type) {
//           DcrrfType.newDoc => DcrrfRequestType.newDoc,
//           DcrrfType.revision => DcrrfRequestType.revision,
//           DcrrfType.deletion => DcrrfRequestType.deletion,
//           null => null,
//         },
//         details: _details.text.trim(),
//         justification: _justification.text.trim(),
//         approved: switch (_decision) {
//           DcrrfDecision.approved => true,
//           DcrrfDecision.denied => false,
//           null => null,
//         },
//         denialReason: _denialReason.text.trim(),
//         actions: [
//           for (final a in _actionLabels)
//             (date: _actDate[a], signature: _sig[a]!.text.trim()),
//         ],
//         formCode: 'QP-01-F-01 Rev. 0',
//       ),
//     );
//   }

//   Future<void> _pickActionDate(String label) async {
//     final d = await showDatePicker(
//       context: context,
//       initialDate: _actDate[label] ?? DateTime.now(),
//       firstDate: DateTime(2000),
//       lastDate: DateTime(2100),
//     );
//     if (d == null) return;
//     setState(() {
//       _actDate[label] = d;
//       _dirty = true;
//     });
//   }

//   OutlineInputBorder _outline(Color c) => OutlineInputBorder(
//     borderRadius: BorderRadius.circular(8),
//     borderSide: BorderSide(color: c),
//   );

//   InputDecoration _deco({String? hint}) => InputDecoration(
//     hintText: hint,
//     hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade500),
//     isDense: true,
//     contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
//     border: _outline(Colors.grey.shade300),
//     enabledBorder: _outline(Colors.grey.shade300),
//     focusedBorder: _outline(primaryColor),
//     errorBorder: _outline(Colors.red.shade300),
//     focusedErrorBorder: _outline(Colors.red.shade400),
//     disabledBorder: _outline(Colors.grey.shade200),
//   );

//   Widget _label(String t, {bool required = false}) => Padding(
//     padding: const EdgeInsets.only(bottom: 6),
//     child: Text(
//       required ? '$t *' : t,
//       style: GoogleFonts.plusJakartaSans(
//         fontSize: 12,
//         fontWeight: FontWeight.w600,
//       ),
//     ),
//   );

//   Widget _text(
//     TextEditingController c,
//     String label, {
//     String? hint,
//     bool required = false,
//     bool readOnly = false,
//     int minLines = 1,
//     int? maxLines = 1,
//     bool Function()? requiredWhen,
//   }) {
//     final isRequired = required || requiredWhen != null;
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         _label(label, required: isRequired),
//         TextFormField(
//           controller: c,
//           readOnly: readOnly,
//           minLines: minLines,
//           maxLines: maxLines,
//           keyboardType: TextInputType.multiline,
//           onChanged: (_) => _dirty = true,
//           style: GoogleFonts.plusJakartaSans(fontSize: 12),
//           decoration: _deco(hint: hint),
//           validator: (v) {
//             final need = required || (requiredWhen?.call() ?? false);
//             return need && (v == null || v.trim().isEmpty)
//                 ? '$label is required'
//                 : null;
//           },
//         ),
//       ],
//     );
//   }

//   Widget _cols(List<Widget> children) {
//     return LayoutBuilder(
//       builder: (context, c) {
//         if (c.maxWidth < 700) {
//           return Column(
//             crossAxisAlignment: CrossAxisAlignment.stretch,
//             children: [
//               for (var i = 0; i < children.length; i++) ...[
//                 children[i],
//                 if (i != children.length - 1) const SizedBox(height: 14),
//               ],
//             ],
//           );
//         }
//         return Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             for (var i = 0; i < children.length; i++) ...[
//               Expanded(child: children[i]),
//               if (i != children.length - 1) const SizedBox(width: 16),
//             ],
//           ],
//         );
//       },
//     );
//   }

//   Widget _section(String title, {String? hint}) => Padding(
//     padding: const EdgeInsets.only(bottom: 12),
//     child: Row(
//       crossAxisAlignment: CrossAxisAlignment.baseline,
//       textBaseline: TextBaseline.alphabetic,
//       children: [
//         Text(
//           title,
//           style: GoogleFonts.plusJakartaSans(
//             fontSize: 13,
//             fontWeight: FontWeight.w800,
//             color: primaryColor,
//           ),
//         ),
//         if (hint != null) ...[
//           const SizedBox(width: 8),
//           Text(
//             hint,
//             style: const TextStyle(
//               fontSize: 11,
//               fontStyle: FontStyle.italic,
//               color: Colors.grey,
//             ),
//           ),
//         ],
//       ],
//     ),
//   );

//   Widget _divider() => Padding(
//     padding: const EdgeInsets.symmetric(vertical: 18),
//     child: Divider(height: 1, color: Colors.grey.shade200),
//   );

//   Widget _checkRow(String label, bool value, VoidCallback onTap) => InkWell(
//     onTap: onTap,
//     child: Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           SizedBox(
//             width: 24,
//             height: 24,
//             child: Checkbox(
//               value: value,
//               activeColor: primaryColor,
//               onChanged: (_) => onTap(),
//             ),
//           ),
//           const SizedBox(width: 8),
//           Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12)),
//         ],
//       ),
//     ),
//   );

//   void _setType(DcrrfType t) => setState(() {
//     _type = t;
//     _dirty = true;
//   });

//   void _setDecision(DcrrfDecision d) => setState(() {
//     _decision = d;
//     _dirty = true;
//   });

//   Widget _typeBox() => Column(
//     crossAxisAlignment: CrossAxisAlignment.start,
//     children: [
//       _label('Tick appropriate box', required: true),
//       _checkRow(
//         'New',
//         _type == DcrrfType.newDoc,
//         () => _setType(DcrrfType.newDoc),
//       ),
//       _checkRow(
//         'Revision',
//         _type == DcrrfType.revision,
//         () => _setType(DcrrfType.revision),
//       ),
//       _checkRow(
//         'Deletion',
//         _type == DcrrfType.deletion,
//         () => _setType(DcrrfType.deletion),
//       ),
//     ],
//   );

//   Widget _dateBox(String text, VoidCallback? onTap) => InkWell(
//     borderRadius: BorderRadius.circular(8),
//     onTap: onTap,
//     child: InputDecorator(
//       decoration: _deco().copyWith(
//         suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
//       ),
//       child: Text(
//         text,
//         style: GoogleFonts.plusJakartaSans(
//           fontSize: 12,
//           color: text == 'Select date' ? Colors.grey.shade500 : Colors.black87,
//         ),
//       ),
//     ),
//   );

//   Widget _historyTable() {
//     TableRow row(List<String> cells, {bool header = false}) => TableRow(
//       decoration:
//           header ? BoxDecoration(color: primaryColor.withOpacity(0.1)) : null,
//       children: [
//         for (final c in cells)
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
//             child: Text(
//               c.isEmpty ? '—' : c,
//               style: GoogleFonts.plusJakartaSans(
//                 fontSize: 11,
//                 fontWeight: header ? FontWeight.w700 : FontWeight.w500,
//                 color: header ? primaryColor : Colors.black87,
//               ),
//             ),
//           ),
//       ],
//     );

//     return Container(
//       decoration: BoxDecoration(
//         border: Border.all(color: Colors.grey.shade300),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       clipBehavior: Clip.hardEdge,
//       child: Table(
//         columnWidths: const {
//           0: FlexColumnWidth(1),
//           1: FlexColumnWidth(1.5),
//           2: FlexColumnWidth(1.8),
//           3: FlexColumnWidth(4),
//         },
//         border: TableBorder(
//           horizontalInside: BorderSide(color: Colors.grey.shade200),
//         ),
//         children: [
//           row(['Rev.', 'Date', 'Document Code', 'Reasons'], header: true),
//           for (final h in _history)
//             row([
//               h.revision ?? '',
//               h.date == null ? '' : DateFormat('MMM d, y').format(h.date!),
//               h.documentCode ?? '',
//               h.reasons ?? '',
//             ]),
//         ],
//       ),
//     );
//   }

//   Widget _approvalSection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Wrap(
//           spacing: 40,
//           children: [
//             _checkRow(
//               'Request Denied',
//               _decision == DcrrfDecision.denied,
//               () => _setDecision(DcrrfDecision.denied),
//             ),
//             _checkRow(
//               'Request Approved',
//               _decision == DcrrfDecision.approved,
//               () => _setDecision(DcrrfDecision.approved),
//             ),
//           ],
//         ),
//         const SizedBox(height: 12),
//         _text(
//           _denialReason,
//           'If denied, state reason/s or suggestion/s for revision',
//           minLines: 2,
//           maxLines: null,
//           requiredWhen: () => !_locked && _decision == DcrrfDecision.denied,
//         ),
//       ],
//     );
//   }

//   Widget _actionRows() {
//     return Column(
//       children: [
//         for (final a in _actionLabels)
//           Padding(
//             padding: const EdgeInsets.only(bottom: 10),
//             child: LayoutBuilder(
//               builder: (context, c) {
//                 final date = _dateBox(
//                   _actDate[a] == null
//                       ? 'Select date'
//                       : DateFormat('MMM d, y').format(_actDate[a]!),
//                   () => _pickActionDate(a),
//                 );
//                 final sig = TextFormField(
//                   controller: _sig[a],
//                   onChanged: (_) => _dirty = true,
//                   style: GoogleFonts.plusJakartaSans(fontSize: 12),
//                   decoration: _deco(hint: 'Signature'),
//                 );
//                 final title = Text(
//                   a,
//                   style: GoogleFonts.plusJakartaSans(
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 );
//                 if (c.maxWidth < 700) {
//                   return Column(
//                     crossAxisAlignment: CrossAxisAlignment.stretch,
//                     children: [
//                       title,
//                       const SizedBox(height: 6),
//                       date,
//                       const SizedBox(height: 6),
//                       sig,
//                     ],
//                   );
//                 }
//                 return Row(
//                   crossAxisAlignment: CrossAxisAlignment.center,
//                   children: [
//                     Expanded(flex: 3, child: title),
//                     const SizedBox(width: 12),
//                     Expanded(flex: 2, child: date),
//                     const SizedBox(width: 12),
//                     Expanded(flex: 3, child: sig),
//                   ],
//                 );
//               },
//             ),
//           ),
//       ],
//     );
//   }

//   Widget _lockable(Widget child) =>
//       _locked
//           ? Opacity(opacity: 0.5, child: IgnorePointer(child: child))
//           : child;

//   @override
//   Widget build(BuildContext context) {
//     if (_loading) {
//       return Container(
//         width: double.infinity,
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: const Center(
//           child: CircularProgressIndicator(color: primaryColor),
//         ),
//       );
//     }

//     return Container(
//       width: double.infinity,
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Column(
//         children: [
//           Expanded(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(20),
//               child: Form(
//                 key: _formKey,
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     Row(
//                       children: [
//                         Expanded(
//                           child: Text(
//                             'Document Change Request / Revision Form (DCRRF)',
//                             style: GoogleFonts.plusJakartaSans(
//                               fontSize: 14,
//                               fontWeight: FontWeight.w700,
//                             ),
//                           ),
//                         ),
//                         OutlinedButton.icon(
//                           onPressed: _printPreview,
//                           icon: const Icon(Icons.print_outlined, size: 18),
//                           label: const Text(
//                             'Print Preview',
//                             style: TextStyle(fontSize: 12),
//                           ),
//                           style: OutlinedButton.styleFrom(
//                             foregroundColor: Colors.black87,
//                             side: BorderSide(color: Colors.grey.shade300),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         const Text(
//                           'QP-01-F-01 Rev. 0',
//                           style: TextStyle(fontSize: 11, color: Colors.grey),
//                         ),
//                       ],
//                     ),
//                     if (_error != null) ...[
//                       const SizedBox(height: 8),
//                       Text(
//                         _error!,
//                         style: TextStyle(
//                           fontSize: 11,
//                           color: Colors.red.shade400,
//                         ),
//                       ),
//                     ],
//                     const SizedBox(height: 16),
//                     _cols([
//                       _text(_initiator, 'Initiator', required: true),
//                       Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           _label('Date'),
//                           _dateBox(DateFormat('MMMM d, y').format(_date), null),
//                         ],
//                       ),
//                       _text(
//                         _reference,
//                         'Reference No.',
//                         hint: 'Assigned by DCO',
//                         readOnly: _locked,
//                       ),
//                     ]),
//                     _divider(),
//                     _section('1. DETAILS OF DOCUMENT TO BE PREPARED/REVISED'),
//                     _cols([
//                       Column(
//                         crossAxisAlignment: CrossAxisAlignment.stretch,
//                         children: [
//                           _text(_manualTitle, 'Manual Title', required: true),
//                           const SizedBox(height: 14),
//                           _text(
//                             _docTitle,
//                             'Document Title',
//                             required: true,
//                             minLines: 1,
//                             maxLines: null,
//                           ),
//                           const SizedBox(height: 14),
//                           _cols([
//                             _text(_docCode, 'Document Code', required: true),
//                             _text(_revNo, 'Revision Number', required: true),
//                           ]),
//                         ],
//                       ),
//                       _typeBox(),
//                     ]),
//                     if (_history.isNotEmpty) ...[
//                       const SizedBox(height: 16),
//                       _label('Previous revisions (from History Log)'),
//                       _historyTable(),
//                     ],
//                     _divider(),
//                     _section(
//                       '2. DETAILS OF REQUEST',
//                       hint: '(Provide additional sheet if necessary)',
//                     ),

//                     // _text(
//                     //   _details,
//                     //   'Details',
//                     //   hint: 'Describe the document to be prepared/revised',
//                     //   required: true,
//                     //   minLines: 4,
//                     //   maxLines: null,
//                     // ),
//                     _text(
//                       _details,
//                       'Details',
//                       hint: 'Describe the document to be prepared/revised',
//                       required: true,
//                       readOnly: _detailsFromHistory,
//                       minLines: 4,
//                       maxLines: null,
//                     ),
//                     _divider(),
//                     _section('3. JUSTIFICATION'),
//                     _text(
//                       _justification,
//                       'Justification',
//                       hint: 'Why is this change needed?',
//                       minLines: 4,
//                       maxLines: null,
//                       requiredWhen:
//                           () => _type != null && _type != DcrrfType.newDoc,
//                     ),
//                     _divider(),
//                     _section(
//                       '4. APPROVAL',
//                       hint: '(Tick/Fill appropriate box)',
//                     ),
//                     _lockable(_approvalSection()),
//                     _divider(),
//                     _section('5. ACTION BY THE DOCUMENTS CONTROL OFFICER'),
//                     _lockable(_actionRows()),
//                     if (_locked)
//                       const Padding(
//                         padding: EdgeInsets.only(top: 4),
//                         child: Text(
//                           'Sections 4 and 5 are for the approver and Documents '
//                           'Control Officer. They unlock once this request is saved.',
//                           style: TextStyle(
//                             fontSize: 11,
//                             fontStyle: FontStyle.italic,
//                             color: Colors.grey,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             decoration: BoxDecoration(
//               border: Border(top: BorderSide(color: Colors.grey.shade200)),
//             ),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.end,
//               children: [
//                 ElevatedButton(
//                   onPressed: _saving ? null : _save,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: primaryColor,
//                     foregroundColor: Colors.white,
//                     elevation: 0,
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 24,
//                       vertical: 14,
//                     ),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                   ),
//                   child:
//                       _saving
//                           ? const SizedBox(
//                             width: 16,
//                             height: 16,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 2,
//                               color: Colors.white,
//                             ),
//                           )
//                           : const Text('Save DCRRF'),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/qms_documents/dcrrf/models/pap_dcrrf.dart';
import 'package:imis/qms_documents/dcrrf/models/pap_dcrrf_history.dart';
import 'package:imis/qms_documents/dcrrf/services/dcrrf_history_service.dart';
import 'package:imis/qms_documents/print_preview/dcrrf_print_preview.dart';
import 'package:intl/intl.dart';
import 'package:motion_toast/motion_toast.dart';

import '../../constant/permissions.dart';
import '../../utils/permission_service.dart';

enum DcrrfType { newDoc, revision, deletion }

enum DcrrfDecision { denied, approved }

class DcrrfTab extends StatefulWidget {
  final int? procedureId;
  final Map<String, String> Function() header;
  final String initiatorName;
  final String? initiatorUserId;
  final PapDcrrfService service;
  final PapDcrrf? existing;
  final void Function(PapDcrrf saved)? onSaved;

  const DcrrfTab({
    super.key,
    required this.procedureId,
    required this.header,
    required this.initiatorName,
    required this.service,
    this.initiatorUserId,
    this.existing,
    this.onSaved,
  });

  @override
  State<DcrrfTab> createState() => DcrrfTabState();
}

class DcrrfTabState extends State<DcrrfTab> {
  static const _aAmended = 'Document Amended/Prepared';
  static const _aHistory = 'Revision History Log Updated';
  static const _aMaster = 'Master list Updated';
  static const _aIssued = 'Document Issued';
  static const _actionLabels = [_aAmended, _aHistory, _aMaster, _aIssued];

  final _formKey = GlobalKey<FormState>();
  final _initiator = TextEditingController();
  final _reference = TextEditingController();
  final _manualTitle = TextEditingController(text: 'QMS-DOCUMENTS');
  final _docTitle = TextEditingController();
  final _docCode = TextEditingController();
  final _revNo = TextEditingController();
  final _details = TextEditingController();
  final _justification = TextEditingController();
  final _denialReason = TextEditingController();
  final Map<String, TextEditingController> _sig = {
    for (final a in _actionLabels) a: TextEditingController(),
  };
  final Map<String, DateTime?> _actDate = {
    for (final a in _actionLabels) a: null,
  };

  PapDcrrf? _record;
  DateTime _date = DateTime.now();
  DcrrfType? _type;
  DcrrfDecision? _decision;
  List<PapDcrrfHistoryLog> _history = [];

  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _error;

  bool get _locked => _record == null || (_record!.id ?? 0) == 0;

  bool get _canApprove => PermissionService().hasPermission(
    AppPermissions.approvalRequestPolicyAndProcedure,
  );

  // may permission at naka-save na ang DCRRF
  bool get _canAct => _canApprove && !_locked;
  bool get _detailsFromHistory => _history.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _record = widget.existing;
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
  }

  @override
  void dispose() {
    for (final c in [
      _initiator,
      _reference,
      _manualTitle,
      _docTitle,
      _docCode,
      _revNo,
      _details,
      _justification,
      _denialReason,
    ]) {
      c.dispose();
    }
    for (final c in _sig.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<PapDcrrfHistoryLog> _sorted(List<PapDcrrfHistoryLog> rows) {
    final s = [...rows];
    s.sort((a, b) {
      final c = (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0));
      return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
    });
    return s;
  }

  DateTime? _valid(DateTime? d) => (d == null || d.year < 2000) ? null : d;

  Future<void> reload() async {
    if (_dirty || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    List<PapDcrrfHistoryLog> rows = const [];
    PapDcrrf? fetched;
    String? error;
    final id = widget.procedureId;
    if (id != null) {
      try {
        final results = await Future.wait([
          widget.service.getHistory(id),
          widget.service.getByProcedureId(id),
        ]);
        final hist = results[0] as PapDcrrfHistory;
        fetched = results[1] as PapDcrrf?;
        rows = _sorted([
          for (final r
              in hist.policyAndProcedureLogList ?? const <PapDcrrfHistoryLog>[])
            if (r.isDeleted != true) r,
        ]);
      } catch (e) {
        error = 'Failed to load DCRRF';
      }
    }
    if (!mounted) return;

    final h = widget.header();
    final latest = rows.isEmpty ? null : rows.last;
    final rec = fetched ?? _record;

    setState(() {
      _record = rec;
      _history = rows.reversed.toList();
      _error = error;

      _docTitle.text = h['title'] ?? '';
      final code = (h['docCode'] ?? '').trim();
      _docCode.text = code.isNotEmpty ? code : (latest?.documentCode ?? '');

      // Details/reasons come from the latest history log (read-only).
      if (latest != null) {
        _details.text = (latest.reasons ?? '').trim();
      }

      if (rec != null) {
        _applyRecord(rec, h);
      } else {
        final owner = (h['owner'] ?? '').trim();
        _initiator.text = owner.isNotEmpty ? owner : widget.initiatorName;
        _date = DateTime.now();

        if (latest == null) {
          _type = DcrrfType.newDoc;
          final rev = (h['revision'] ?? '').trim();
          _revNo.text = rev.isNotEmpty ? rev : '0';
        } else {
          final lastRev = (latest.revision ?? '').trim();
          final n = int.tryParse(lastRev);
          _revNo.text =
              n == null ? (lastRev.isEmpty ? '1' : lastRev) : '${n + 1}';
        }
      }
      _loading = false;
    });
  }

  void _applyRecord(PapDcrrf e, Map<String, String> h) {
    final owner = (h['owner'] ?? '').trim();
    _initiator.text = owner.isNotEmpty ? owner : widget.initiatorName;
    _date = _valid(e.date) ?? DateTime.now();
    _reference.text = e.referenceNo ?? '';
    _manualTitle.text =
        (e.manualTitle ?? '').isEmpty ? 'QMS-DOCUMENTS' : e.manualTitle!;
    _revNo.text = e.revisionNo ?? '';
    _justification.text = e.justification ?? '';
    _denialReason.text = e.suggestionForRevision ?? '';

    _type =
        e.isNew == true
            ? DcrrfType.newDoc
            : e.isRevision == true
            ? DcrrfType.revision
            : e.isDeletion == true
            ? DcrrfType.deletion
            : null;

    _decision =
        e.isRequestApproved == true
            ? DcrrfDecision.approved
            : e.isRequestDenied == true
            ? DcrrfDecision.denied
            : null;

    _actDate[_aAmended] = _valid(e.documentAmendedDate);
    _actDate[_aHistory] = _valid(e.revisionHistoryLogUpdatedDate);
    _actDate[_aMaster] = _valid(e.masterListUpdatedDate);
    _actDate[_aIssued] = _valid(e.documentIssuedDate);
  }

  PapDcrrf _collect() {
    final rec = _record;
    return PapDcrrf(
      id: rec?.id ?? 0,
      isDeleted: false,
      rowVersion: rec?.rowVersion,
      policyAndProcedureId: widget.procedureId,
      initiatorUserId: rec?.initiatorUserId ?? widget.initiatorUserId,
      date: _date,
      referenceNo: _reference.text.trim(),
      manualTitle: _manualTitle.text.trim(),
      isNew: _type == DcrrfType.newDoc,
      isRevision: _type == DcrrfType.revision,
      isDeletion: _type == DcrrfType.deletion,
      revisionNo: _revNo.text.trim(),
      justification: _justification.text.trim(),
      isRequestDenied: _decision == DcrrfDecision.denied,
      isRequestApproved: _decision == DcrrfDecision.approved,
      suggestionForRevision: _denialReason.text.trim(),
      approvedByUserId: rec?.approvedByUserId,
      documentAmendedDate: _actDate[_aAmended],
      revisionHistoryLogUpdatedDate: _actDate[_aHistory],
      masterListUpdatedDate: _actDate[_aMaster],
      documentIssuedDate: _actDate[_aIssued],
      postingDate: rec?.postingDate,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    if (_type == null) {
      MotionToast.warning(
        title: const Text('Required'),
        description: const Text('Please tick New, Revision, or Deletion.'),
        toastAlignment: Alignment.center,
      ).show(context);
      return;
    }

    if (widget.procedureId == null) {
      MotionToast.warning(
        title: const Text('Save the document first'),
        description: const Text('Save the procedure before saving the DCRRF.'),
        toastAlignment: Alignment.center,
      ).show(context);
      return;
    }

    setState(() => _saving = true);
    try {
      final saved = await widget.service.save(_collect());
      if (!mounted) return;
      setState(() {
        _record = saved;
        _dirty = false;
      });
      widget.onSaved?.call(saved);
      MotionToast.success(
        title: const Text('Success'),
        description: const Text('DCRRF saved'),
        toastAlignment: Alignment.center,
      ).show(context);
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
    DcrrfPrintPreview.open(
      DcrrfPrintData(
        initiatorName: _initiator.text.trim(),
        date: _date,
        referenceNo: _reference.text.trim(),
        manualTitle: _manualTitle.text.trim(),
        documentTitle: _docTitle.text.trim(),
        documentCode: _docCode.text.trim(),
        revisionNumber: _revNo.text.trim(),
        requestType: switch (_type) {
          DcrrfType.newDoc => DcrrfRequestType.newDoc,
          DcrrfType.revision => DcrrfRequestType.revision,
          DcrrfType.deletion => DcrrfRequestType.deletion,
          null => null,
        },
        details: _details.text.trim(),
        justification: _justification.text.trim(),
        approved: switch (_decision) {
          DcrrfDecision.approved => true,
          DcrrfDecision.denied => false,
          null => null,
        },
        denialReason: _denialReason.text.trim(),
        actions: [
          for (final a in _actionLabels)
            (date: _actDate[a], signature: _sig[a]!.text.trim()),
        ],
        formCode: 'QP-01-F-01 Rev. 0',
      ),
    );
  }

  Future<void> _pickActionDate(String label) async {
    final d = await showDatePicker(
      context: context,
      initialDate: _actDate[label] ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    setState(() {
      _actDate[label] = d;
      _dirty = true;
    });
  }

  OutlineInputBorder _outline(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: c),
  );

  InputDecoration _deco({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade500),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: _outline(Colors.grey.shade300),
    enabledBorder: _outline(Colors.grey.shade300),
    focusedBorder: _outline(primaryColor),
    errorBorder: _outline(Colors.red.shade300),
    focusedErrorBorder: _outline(Colors.red.shade400),
    disabledBorder: _outline(Colors.grey.shade200),
  );

  Widget _label(String t, {bool required = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      required ? '$t *' : t,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _text(
    TextEditingController c,
    String label, {
    String? hint,
    bool required = false,
    bool readOnly = false,
    int minLines = 1,
    int? maxLines = 1,
    bool Function()? requiredWhen,
  }) {
    final isRequired = required || requiredWhen != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: isRequired),
        TextFormField(
          controller: c,
          readOnly: readOnly,
          minLines: minLines,
          maxLines: maxLines,
          keyboardType: TextInputType.multiline,
          onChanged: (_) => _dirty = true,
          style: GoogleFonts.plusJakartaSans(fontSize: 12),
          decoration: _deco(hint: hint).copyWith(
            filled: readOnly,
            fillColor: readOnly ? Colors.grey.shade100 : null,
          ),
          validator: (v) {
            final need = required || (requiredWhen?.call() ?? false);
            return need && (v == null || v.trim().isEmpty)
                ? '$label is required'
                : null;
          },
        ),
      ],
    );
  }

  Widget _cols(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 700) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1) const SizedBox(height: 14),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              Expanded(child: children[i]),
              if (i != children.length - 1) const SizedBox(width: 16),
            ],
          ],
        );
      },
    );
  }

  Widget _section(String title, {String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: primaryColor,
          ),
        ),
        if (hint != null) ...[
          const SizedBox(width: 8),
          Text(
            hint,
            style: const TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: Colors.grey,
            ),
          ),
        ],
      ],
    ),
  );

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Divider(height: 1, color: Colors.grey.shade200),
  );

  Widget _checkRow(String label, bool value, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: value,
              activeColor: primaryColor,
              onChanged: (_) => onTap(),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12)),
        ],
      ),
    ),
  );

  void _setType(DcrrfType t) => setState(() {
    _type = t;
    _dirty = true;
  });

  void _setDecision(DcrrfDecision d) => setState(() {
    _decision = d;
    _dirty = true;
  });

  Widget _typeBox() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label('Tick appropriate box', required: true),
      _checkRow(
        'New',
        _type == DcrrfType.newDoc,
        () => _setType(DcrrfType.newDoc),
      ),
      _checkRow(
        'Revision',
        _type == DcrrfType.revision,
        () => _setType(DcrrfType.revision),
      ),
      _checkRow(
        'Deletion',
        _type == DcrrfType.deletion,
        () => _setType(DcrrfType.deletion),
      ),
    ],
  );

  Widget _dateBox(String text, VoidCallback? onTap) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: InputDecorator(
      decoration: _deco().copyWith(
        suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          color: text == 'Select date' ? Colors.grey.shade500 : Colors.black87,
        ),
      ),
    ),
  );

  Widget _historyTable() {
    TableRow row(List<String> cells, {bool header = false}) => TableRow(
      decoration:
          header ? BoxDecoration(color: primaryColor.withOpacity(0.1)) : null,
      children: [
        for (final c in cells)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              c.isEmpty ? '—' : c,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: header ? FontWeight.w700 : FontWeight.w500,
                color: header ? primaryColor : Colors.black87,
              ),
            ),
          ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.hardEdge,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(1),
          1: FlexColumnWidth(1.5),
          2: FlexColumnWidth(1.8),
          3: FlexColumnWidth(4),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: Colors.grey.shade200),
        ),
        children: [
          row(['Rev.', 'Date', 'Document Code', 'Reasons'], header: true),
          for (final h in _history)
            row([
              h.revision ?? '',
              h.date == null ? '' : DateFormat('MMM d, y').format(h.date!),
              h.documentCode ?? '',
              h.reasons ?? '',
            ]),
        ],
      ),
    );
  }

  Widget _approvalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 40,
          children: [
            _checkRow(
              'Request Denied',
              _decision == DcrrfDecision.denied,
              () => _setDecision(DcrrfDecision.denied),
            ),
            _checkRow(
              'Request Approved',
              _decision == DcrrfDecision.approved,
              () => _setDecision(DcrrfDecision.approved),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _text(
          _denialReason,
          'If denied, state reason/s or suggestion/s for revision',
          minLines: 2,
          maxLines: null,
          requiredWhen: () => _canAct && _decision == DcrrfDecision.denied,
        ),
      ],
    );
  }

  Widget _actionRows() {
    return Column(
      children: [
        for (final a in _actionLabels)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LayoutBuilder(
              builder: (context, c) {
                final date = _dateBox(
                  _actDate[a] == null
                      ? 'Select date'
                      : DateFormat('MMM d, y').format(_actDate[a]!),
                  () => _pickActionDate(a),
                );
                final sig = TextFormField(
                  controller: _sig[a],
                  onChanged: (_) => _dirty = true,
                  style: GoogleFonts.plusJakartaSans(fontSize: 12),
                  decoration: _deco(hint: 'Signature'),
                );
                final title = Text(
                  a,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
                if (c.maxWidth < 700) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      title,
                      const SizedBox(height: 6),
                      date,
                      const SizedBox(height: 6),
                      sig,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 3, child: title),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: date),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: sig),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _lockable(Widget child) =>
      _canAct
          ? child
          : ExcludeFocus(
            child: Opacity(opacity: 0.5, child: IgnorePointer(child: child)),
          );

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: primaryColor),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Document Change Request / Revision Form (DCRRF)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _printPreview,
                          icon: const Icon(
                            Icons.content_paste_search,
                            size: 18,
                          ),
                          label: const Text(
                            'Print Preview',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.black87,
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'QP-01-F-01 Rev. 0',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.red.shade400,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _cols([
                      _text(_initiator, 'Initiator', required: true),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Date'),
                          _dateBox(DateFormat('MMMM d, y').format(_date), null),
                        ],
                      ),
                      _text(
                        _reference,
                        'Reference No.',
                        hint: 'Assigned by DCO',
                        readOnly: _locked,
                      ),
                    ]),
                    _divider(),
                    _section('1. DETAILS OF DOCUMENT TO BE PREPARED/REVISED'),
                    _cols([
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _text(_manualTitle, 'Manual Title', required: true),
                          const SizedBox(height: 14),
                          _text(
                            _docTitle,
                            'Document Title',
                            required: true,
                            minLines: 1,
                            maxLines: null,
                          ),
                          const SizedBox(height: 14),
                          _cols([
                            _text(_docCode, 'Document Code', required: true),
                            _text(_revNo, 'Revision Number', required: true),
                          ]),
                        ],
                      ),
                      _typeBox(),
                    ]),
                    // if (_history.isNotEmpty) ...[
                    //   const SizedBox(height: 16),
                    //   _label('Previous revisions (from History Log)'),
                    //   _historyTable(),
                    // ],
                    _divider(),
                    _section(
                      '2. DETAILS OF REQUEST',
                      hint: '(Provide additional sheet if necessary)',
                    ),
                    _text(
                      _details,
                      'Details',
                      hint: 'Describe the document to be prepared/revised',
                      required: true,
                      readOnly: _detailsFromHistory,
                      minLines: 4,
                      maxLines: null,
                    ),
                    _divider(),
                    _section('3. JUSTIFICATION'),
                    _text(
                      _justification,
                      'Justification',
                      hint: 'Why is this change needed?',
                      minLines: 4,
                      maxLines: null,
                      requiredWhen:
                          () => _type != null && _type != DcrrfType.newDoc,
                    ),
                    _divider(),
                    _section(
                      '4. APPROVAL',
                      hint: '(Tick/Fill appropriate box)',
                    ),
                    _lockable(_approvalSection()),
                    _divider(),
                    _section('5. ACTION BY THE DOCUMENTS CONTROL OFFICER'),
                    _lockable(_actionRows()),
                    if (!_canAct)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _canApprove
                              ? 'Sections 4 and 5 unlock once this request is saved.'
                              : 'You do not have permission to edit Sections 4 and 5.',
                          style: const TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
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
                          : const Text('Save DCRRF'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
