import 'package:imis/qms_documents/pap_overall_document_distribution/models/overall_document_distribution_list.dart';
import 'package:json_annotation/json_annotation.dart';
part 'pap_overall_document_distribution.g.dart';

@JsonSerializable()
class PapOverAllDocucmentDistribution {
  int? id;
  bool isDeleted;
  String? rowVersion;
  int? policyAndProcedureId;
  String? policyAndProcedureTitle;
  DateTime? postingDate;
  bool? isControlledCopy;
  bool? isMasterCopy;
  List<OverAllDocumentDistributionList>? overAllDocumentDistributionList;

  PapOverAllDocucmentDistribution({
    this.id,
    required this.isDeleted,
    this.rowVersion,
    this.policyAndProcedureId,
    this.policyAndProcedureTitle,
    this.postingDate,
    this.isControlledCopy,
    this.isMasterCopy,
    this.overAllDocumentDistributionList,
  });
  factory PapOverAllDocucmentDistribution.fromJson(Map<String, dynamic> json) =>
      _$PapOverAllDocucmentDistributionFromJson(json);

  Map<String, dynamic> toJson() =>
      _$PapOverAllDocucmentDistributionToJson(this);
}
