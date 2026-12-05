import 'package:flutter/material.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/qms_documents/models/pap_signatory.dart';

class ProcedureStatusCell extends StatelessWidget {
  final bool isDraft;
  final List<PapSignatory> signatories;

  const ProcedureStatusCell({
    super.key,
    required this.isDraft,
    required this.signatories,
  });

  bool _isSigned(PapSignatory s) =>
      s.dateSigned != null && s.dateSigned!.year > 1900;

  @override
  Widget build(BuildContext context) {
    final active =
        signatories.where((s) => s.isDeleted != true).toList()
          ..sort((a, b) => (a.orderLevel ?? 0).compareTo(b.orderLevel ?? 0));
    final unsigned = active.where((s) => !_isSigned(s)).toList();

    final status =
        isDraft
            ? 'Draft'
            : (active.isEmpty || unsigned.isNotEmpty)
            ? 'Pending'
            : 'Approved';

    final color = switch (status) {
      'Approved' => kSuccess,
      'Pending' => Colors.orange.shade600,
      _ => Colors.grey.shade600,
    };

    final nextName =
        status == 'Pending' && unsigned.isNotEmpty
            ? (unsigned.first.signatoryName ?? '').replaceAll('..', '.').trim()
            : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color:
                isDraft ? Colors.grey.shade200 : color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                status,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isDraft ? FontWeight.w500 : FontWeight.w600,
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
    );
  }
}
