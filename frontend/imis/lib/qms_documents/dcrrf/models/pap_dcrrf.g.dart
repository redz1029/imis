// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pap_dcrrf.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PapDcrrf _$PapDcrrfFromJson(Map<String, dynamic> json) => PapDcrrf(
  id: (json['id'] as num?)?.toInt(),
  isDeleted: json['isDeleted'] as bool?,
  rowVersion: json['rowVersion'] as String?,
  policyAndProcedureId: (json['policyAndProcedureId'] as num?)?.toInt(),
  initiatorUserId: json['initiatorUserId'] as String?,
  date: json['date'] == null ? null : DateTime.parse(json['date'] as String),
  referenceNo: json['referenceNo'] as String?,
  manualTitle: json['manualTitle'] as String?,
  isNew: json['isNew'] as bool?,
  isRevision: json['isRevision'] as bool?,
  isDeletion: json['isDeletion'] as bool?,
  revisionNo: json['revisionNo'] as String?,
  justification: json['justification'] as String?,
  isRequestDenied: json['isRequestDenied'] as bool?,
  isRequestApproved: json['isRequestApproved'] as bool?,
  suggestionForRevision: json['suggestionForRevision'] as String?,
  approvedByUserId: json['approvedByUserId'] as String?,
  documentAmendedDate:
      json['documentAmendedDate'] == null
          ? null
          : DateTime.parse(json['documentAmendedDate'] as String),
  revisionHistoryLogUpdatedDate:
      json['revisionHistoryLogUpdatedDate'] == null
          ? null
          : DateTime.parse(json['revisionHistoryLogUpdatedDate'] as String),
  masterListUpdatedDate:
      json['masterListUpdatedDate'] == null
          ? null
          : DateTime.parse(json['masterListUpdatedDate'] as String),
  documentIssuedDate:
      json['documentIssuedDate'] == null
          ? null
          : DateTime.parse(json['documentIssuedDate'] as String),
  postingDate:
      json['postingDate'] == null
          ? null
          : DateTime.parse(json['postingDate'] as String),
);

Map<String, dynamic> _$PapDcrrfToJson(PapDcrrf instance) => <String, dynamic>{
  'id': instance.id,
  'isDeleted': instance.isDeleted,
  'rowVersion': instance.rowVersion,
  'policyAndProcedureId': instance.policyAndProcedureId,
  'initiatorUserId': instance.initiatorUserId,
  'date': instance.date?.toIso8601String(),
  'referenceNo': instance.referenceNo,
  'manualTitle': instance.manualTitle,
  'isNew': instance.isNew,
  'isRevision': instance.isRevision,
  'isDeletion': instance.isDeletion,
  'revisionNo': instance.revisionNo,
  'justification': instance.justification,
  'isRequestDenied': instance.isRequestDenied,
  'isRequestApproved': instance.isRequestApproved,
  'suggestionForRevision': instance.suggestionForRevision,
  'approvedByUserId': instance.approvedByUserId,
  'documentAmendedDate': instance.documentAmendedDate?.toIso8601String(),
  'revisionHistoryLogUpdatedDate':
      instance.revisionHistoryLogUpdatedDate?.toIso8601String(),
  'masterListUpdatedDate': instance.masterListUpdatedDate?.toIso8601String(),
  'documentIssuedDate': instance.documentIssuedDate?.toIso8601String(),
  'postingDate': instance.postingDate?.toIso8601String(),
};
