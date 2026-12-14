import 'package:dio/dio.dart';
import 'package:imis/qms_documents/pap_overall_document_distribution/models/pap_overall_document_distribution.dart';
import 'package:imis/utils/api_endpoint.dart';
import 'package:imis/utils/http_util.dart';

class OverallDocumentDistrubutionListService {
  final Dio dio;

  OverallDocumentDistrubutionListService(this.dio);

  String get _base =>
      ApiEndpoint().policyAndProcedureOverAllDocumentDistribution;

  Future<PapOverAllDocucmentDistribution?> getByProcedureId(
    int procedureId,
  ) async {
    final url = '$_base/$procedureId';
    try {
      final response = await AuthenticatedRequest.get(dio, url);

      if (response.statusCode == 404 || response.statusCode == 204) {
        return null;
      }
      if (response.statusCode != 200) {
        throw Exception('Failed to load distribution list.');
      }

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return PapOverAllDocucmentDistribution.fromJson(data);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw Exception('Load failed');
    }
  }

  Future<PapOverAllDocucmentDistribution> save(
    PapOverAllDocucmentDistribution doc,
  ) async {
    final body = Map<String, dynamic>.from(doc.toJson());
    body['id'] = doc.id ?? 0;
    if ((doc.rowVersion ?? '').isEmpty) body.remove('rowVersion');

    try {
      final response = await AuthenticatedRequest.post(dio, _base, data: body);

      final code = response.statusCode ?? 0;
      if (code < 200 || code >= 300) {
        throw Exception('Failed to save distribution list');
      }

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return PapOverAllDocucmentDistribution.fromJson(data);
      }
      return doc;
    } on DioException {
      throw Exception('Save failed');
    }
  }
}
