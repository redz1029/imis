import 'package:dio/dio.dart';
import 'package:imis/qms_documents/dcrrf/models/pap_dcrrf.dart';
import 'package:imis/qms_documents/dcrrf/models/pap_dcrrf_history.dart';
import 'package:imis/utils/api_endpoint.dart';
import 'package:imis/utils/http_util.dart';

class PapDcrrfService {
  final Dio dio;

  PapDcrrfService(this.dio);

  Future<PapDcrrfHistory> getHistory(int procedureId) async {
    final url = '${ApiEndpoint().policyAndProcedureDCRRF}/history/$procedureId';
    try {
      final response = await AuthenticatedRequest.get(dio, url);
      final data = response.data;
      if (data is Map<String, dynamic>) return PapDcrrfHistory.fromJson(data);
      return PapDcrrfHistory(policyAndProcedureLogList: []);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return PapDcrrfHistory(policyAndProcedureLogList: []);
      }
      throw Exception(
        'Failed to load DCRRF history (${e.response?.statusCode})',
      );
    }
  }

  Future<PapDcrrf> save(PapDcrrf d) async {
    final procedureId = d.policyAndProcedureId;
    if (procedureId == null || procedureId == 0) {
      throw Exception('Save the procedure first before saving the DCRRF.');
    }

    final url = '${ApiEndpoint().policyAndProcedureDCRRF}/$procedureId';

    final body = Map<String, dynamic>.from(d.toJson());
    body['id'] = d.id ?? 0;
    if ((d.rowVersion ?? '').isEmpty) body.remove('rowVersion');

    try {
      final response = await AuthenticatedRequest.put(dio, url, data: body);

      final code = response.statusCode ?? 0;
      if (code < 200 || code >= 300) {
        throw Exception('Failed to save DCRRF. (status $code)');
      }

      final data = response.data;
      if (data is Map<String, dynamic>) return PapDcrrf.fromJson(data);
      return d;
    } on DioException catch (e) {
      throw Exception(
        'Save failed (${e.response?.statusCode}): ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<PapDcrrf?> getByProcedureId(int procedureId) async {
    final url = '${ApiEndpoint().policyAndProcedureDCRRF}/$procedureId';
    try {
      final response = await AuthenticatedRequest.get(dio, url);
      final code = response.statusCode ?? 0;
      if (code == 204 || code == 404) return null;
      if (code < 200 || code >= 300) {
        throw Exception('Failed to load DCRRF. (status $code)');
      }

      final data = response.data;
      if (data is! Map<String, dynamic>) return null;

      final d = PapDcrrf.fromJson(data);
      return (d.id == null || d.id == 0) ? null : d;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw Exception(
        'Failed to load DCRRF (${e.response?.statusCode}): '
        '${e.response?.data ?? e.message}',
      );
    }
  }
}
