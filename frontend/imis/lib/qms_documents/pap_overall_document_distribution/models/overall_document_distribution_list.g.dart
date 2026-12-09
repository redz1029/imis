// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'overall_document_distribution_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OverAllDocumentDistributionList _$OverAllDocumentDistributionListFromJson(
  Map<String, dynamic> json,
) => OverAllDocumentDistributionList(
  id: (json['id'] as num?)?.toInt(),
  isDeleted: json['isDeleted'] as bool,
  policyAndProcedureOverAllDocumentsDistributionId:
      (json['policyAndProcedureOverAllDocumentsDistributionId'] as num?)
          ?.toInt(),
  copyHolderUserId: json['copyHolderUserId'] as String?,
  officeId: (json['officeId'] as num?)?.toInt(),
  issuanceDate:
      json['issuanceDate'] == null
          ? null
          : DateTime.parse(json['issuanceDate'] as String),
  issuanceRevision: json['issuanceRevision'] as String?,
  retrievalDate:
      json['retrievalDate'] == null
          ? null
          : DateTime.parse(json['retrievalDate'] as String),
  vretrievalRevision: json['vretrievalRevision'] as String?,
)..rowVersion = json['rowVersion'] as String?;

Map<String, dynamic> _$OverAllDocumentDistributionListToJson(
  OverAllDocumentDistributionList instance,
) => <String, dynamic>{
  'id': instance.id,
  'isDeleted': instance.isDeleted,
  'rowVersion': instance.rowVersion,
  'policyAndProcedureOverAllDocumentsDistributionId':
      instance.policyAndProcedureOverAllDocumentsDistributionId,
  'copyHolderUserId': instance.copyHolderUserId,
  'officeId': instance.officeId,
  'issuanceDate': instance.issuanceDate?.toIso8601String(),
  'issuanceRevision': instance.issuanceRevision,
  'retrievalDate': instance.retrievalDate?.toIso8601String(),
  'vretrievalRevision': instance.vretrievalRevision,
};
