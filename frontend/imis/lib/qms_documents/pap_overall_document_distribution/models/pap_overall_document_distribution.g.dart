// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pap_overall_document_distribution.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PapOverAllDocucmentDistribution _$PapOverAllDocucmentDistributionFromJson(
  Map<String, dynamic> json,
) => PapOverAllDocucmentDistribution(
  id: (json['id'] as num?)?.toInt(),
  isDeleted: json['isDeleted'] as bool,
  rowVersion: json['rowVersion'] as String?,
  policyAndProcedureId: (json['policyAndProcedureId'] as num?)?.toInt(),
  policyAndProcedureTitle: json['policyAndProcedureTitle'] as String?,
  postingDate:
      json['postingDate'] == null
          ? null
          : DateTime.parse(json['postingDate'] as String),
  isControlledCopy: json['isControlledCopy'] as bool?,
  isMasterCopy: json['isMasterCopy'] as bool?,
  overAllDocumentDistributionList:
      (json['overAllDocumentDistributionList'] as List<dynamic>?)
          ?.map(
            (e) => OverAllDocumentDistributionList.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(),
);

Map<String, dynamic> _$PapOverAllDocucmentDistributionToJson(
  PapOverAllDocucmentDistribution instance,
) => <String, dynamic>{
  'id': instance.id,
  'isDeleted': instance.isDeleted,
  'rowVersion': instance.rowVersion,
  'policyAndProcedureId': instance.policyAndProcedureId,
  'policyAndProcedureTitle': instance.policyAndProcedureTitle,
  'postingDate': instance.postingDate?.toIso8601String(),
  'isControlledCopy': instance.isControlledCopy,
  'isMasterCopy': instance.isMasterCopy,
  'overAllDocumentDistributionList': instance.overAllDocumentDistributionList,
};
