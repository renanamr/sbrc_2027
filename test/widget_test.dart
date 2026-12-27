import 'package:flutter_test/flutter_test.dart';
import 'package:sbrc_2027/modules/deputados/infra/models/benchmark_result.dart';
import 'package:sbrc_2027/services/cache/cache_client_interface.dart';
import 'package:sbrc_2027/services/pdf/pdf_report_service.dart';

void main() {
  test('Test PdfReportService PDF generation', () async {
    final result = BenchmarkResult(
      strategyType: CacheStrategyType.dioCacheInterceptor,
      isApiTest: true,
      totalRequests: 3,
      items: [
        BenchmarkItemResult(index: 1, timeInUs: 150000, payloadSizeBytes: 145000),
        BenchmarkItemResult(index: 2, timeInUs: 45000, payloadSizeBytes: 145000),
        BenchmarkItemResult(index: 3, timeInUs: 42000, payloadSizeBytes: 145000),
      ],
    );

    final pdfBytes = await PdfReportService.generateBenchmarkPdf(result);
    expect(pdfBytes.length, greaterThan(100));
  });
}
