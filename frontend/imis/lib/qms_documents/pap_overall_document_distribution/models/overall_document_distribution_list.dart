import 'package:json_annotation/json_annotation.dart';

part 'overall_document_distribution_list.g.dart';

@JsonSerializable()
class OverAllDocumentDistributionList {
  int? id;
  bool isDeleted;
  String? rowVersion;
  int? policyAndProcedureOverAllDocumentsDistributionId;
  String? copyHolderUserId;
  int? officeId;
  DateTime? issuanceDate;
  String? issuanceRevision;
  DateTime? retrievalDate;
  String? vretrievalRevision;

  OverAllDocumentDistributionList({
    this.id,
    required this.isDeleted,
    this.policyAndProcedureOverAllDocumentsDistributionId,
    this.copyHolderUserId,
    this.officeId,
    this.issuanceDate,
    this.issuanceRevision,
    this.retrievalDate,
    this.vretrievalRevision,
  });

  factory OverAllDocumentDistributionList.fromJson(Map<String, dynamic> json) =>
      _$OverAllDocumentDistributionListFromJson(json);

  Map<String, dynamic> toJson() =>
      _$OverAllDocumentDistributionListToJson(this);
}
