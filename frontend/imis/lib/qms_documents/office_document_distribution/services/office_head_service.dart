import 'package:dio/dio.dart';
import 'package:imis/utils/api_endpoint.dart';
import 'package:imis/utils/http_util.dart';

class OfficeHead {
  final String userId;
  final int? officeId;
  final String fullName;
  final String? position;

  const OfficeHead({
    required this.userId,
    required this.fullName,
    this.officeId,
    this.position,
  });

  factory OfficeHead.fromJson(Map<String, dynamic> j) => OfficeHead(
    userId: (j['userId'] ?? '').toString(),
    officeId: j['officeId'] as int?,
    fullName: (j['fullName'] ?? '').toString().trim(),
    position: j['position'] as String?,
  );
}

class OfficeHeadService {
  final Dio dio;
  OfficeHeadService(this.dio);

  Future<OfficeHead?> getOfficeHead(int officeId) async {
    final url =
        '${ApiEndpoint().policyAndProcedureOfficeDocumentDistribution}'
        '/office/$officeId/head';
    try {
      final response = await AuthenticatedRequest.get(dio, url);

      final code = response.statusCode ?? 0;
      if (code == 404 || code == 204) return null;
      if (code < 200 || code >= 300) {
        throw Exception('Failed to load office head. (status $code)');
      }

      final data = response.data;
      if (data is! Map<String, dynamic>) return null;

      final h = OfficeHead.fromJson(data);
      return h.userId.isEmpty ? null : h;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw Exception(
        'Load failed (${e.response?.statusCode}): '
        '${e.response?.data ?? e.message}',
      );
    }
  }
}
