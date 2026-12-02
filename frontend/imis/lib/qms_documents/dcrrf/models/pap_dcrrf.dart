import 'package:json_annotation/json_annotation.dart';

part 'pap_dcrrf.g.dart';

@JsonSerializable()
class PapDcrrf {
  int? id;

  bool? isDeleted;

  String? rowVersion;

  int? policyAndProcedureId;

  String? initiatorUserId;

  DateTime? date;

  String? referenceNo;

  String? manualTitle;

  bool? isNew;

  bool? isRevision;

  bool? isDeletion;

  String? revisionNo;

  String? justification;

  bool? isRequestDenied;

  bool? isRequestApproved;

  String? suggestionForRevision;

  String? approvedByUserId;

  DateTime? documentAmendedDate;

  DateTime? revisionHistoryLogUpdatedDate;

  DateTime? masterListUpdatedDate;

  DateTime? documentIssuedDate;

  DateTime? postingDate;

  PapDcrrf({
    this.id,
    this.isDeleted,
    this.rowVersion,
    this.policyAndProcedureId,
    this.initiatorUserId,
    this.date,
    this.referenceNo,
    this.manualTitle,
    this.isNew,
    this.isRevision,
    this.isDeletion,
    this.revisionNo,
    this.justification,
    this.isRequestDenied,
    this.isRequestApproved,
    this.suggestionForRevision,
    this.approvedByUserId,
    this.documentAmendedDate,
    this.revisionHistoryLogUpdatedDate,
    this.masterListUpdatedDate,
    this.documentIssuedDate,
    this.postingDate,
  });

  factory PapDcrrf.fromJson(Map<String, dynamic> json) =>
      _$PapDcrrfFromJson(json);

  Map<String, dynamic> toJson() => _$PapDcrrfToJson(this);
}
