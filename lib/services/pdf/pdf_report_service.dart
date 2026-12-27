import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../modules/deputados/infra/models/benchmark_result.dart';
import '../../services/cache/cache_client_interface.dart';

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    final kb = bytes / 1024.0;
    return '${kb.toStringAsFixed(2)} KB';
  }
  final mb = bytes / (1024.0 * 1024.0);
  return '${mb.toStringAsFixed(2)} MB';
}

String formatTimeMacroPdf(double us) {
  if (us < 1000) {
    return '${us.toStringAsFixed(0)} us';
  }
  final ms = us / 1000.0;
  if (ms < 1000) {
    return '${ms.toStringAsFixed(2)} ms';
  }
  final sec = ms / 1000.0;
  return '${sec.toStringAsFixed(2)} s';
}

class PdfReportService {
  static Future<Uint8List> generateBenchmarkPdf(BenchmarkResult result) async {
    final pdf = pw.Document();

    final tipoTexto = result.isApiTest
        ? 'API (Requisicao de Rede + Criptografia AES-GCM e Escrita)'
        : 'Cache (Leitura de Disco + Descriptografia AES-GCM)';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Cabeçalho
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.blueGrey800,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Relatorio de Benchmark de Cache',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Estrategia: ${result.strategyType.displayName}',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 13,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Modo: $tipoTexto',
                    style: pw.TextStyle(
                      color: PdfColors.grey300,
                      fontSize: 11,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Data: ${DateTime.now().toLocal().toString().split('.')[0]}',
                    style: pw.TextStyle(
                      color: PdfColors.grey400,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Resumo das Métricas
            pw.Text(
              'Resumo Geral das Metricas',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
              cellAlignment: pw.Alignment.centerLeft,
              headers: ['Metrica', 'Valor Macro', 'Valor Exato / Detalhado'],
              data: [
                [
                  'Tempo Medio',
                  formatTimeMacroPdf(result.tempoMedioUs),
                  '${result.tempoMedioUs.toStringAsFixed(2)} us (${result.tempoMedioMs.toStringAsFixed(4)} ms)',
                ],
                [
                  'Minimo (Mais Rapida)',
                  formatTimeMacroPdf(result.tempoMinimoUs.toDouble()),
                  '${result.tempoMinimoUs} us (${result.tempoMinimoMs.toStringAsFixed(4)} ms)',
                ],
                [
                  'Maximo (Mais Demorada)',
                  formatTimeMacroPdf(result.tempoMaximoUs.toDouble()),
                  '${result.tempoMaximoUs} us (${result.tempoMaximoMs.toStringAsFixed(4)} ms)',
                ],
                [
                  'Tamanho Medio da Carga',
                  formatBytes(result.mediaSizeBytes.round()),
                  '${result.mediaSizeBytes.round()} Bytes',
                ],
                [
                  'Total de Requisicoes',
                  '${result.totalRequests}',
                  '${result.totalRequests} execucoes sequenciais',
                ],
              ],
            ),
            pw.SizedBox(height: 20),

            // Historico Completo
            pw.Text(
              'Historico de Requisicoes Individuais',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellAlignment: pw.Alignment.centerLeft,
              headers: [
                'Item #',
                'Tempo (us)',
                'Tempo (ms)',
                'Tamanho (Bytes)',
                'Tamanho Formatado',
              ],
              data: result.items.map((item) {
                final isMin = item.timeInUs == result.tempoMinimoUs && result.items.length > 1;
                final isMax = item.timeInUs == result.tempoMaximoUs && result.items.length > 1;
                String tag = '';
                if (isMin) tag = ' (Mais rapida)';
                if (isMax) tag = ' (Mais demorada)';

                return [
                  'Requisicao #${item.index}$tag',
                  '${item.timeInUs} us',
                  '${item.timeInMs.toStringAsFixed(3)} ms',
                  '${item.payloadSizeBytes} B',
                  formatBytes(item.payloadSizeBytes),
                ];
              }).toList(),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> downloadOrSharePdf(
    BenchmarkResult result, {
    required String filename,
  }) async {
    final pdfBytes = await generateBenchmarkPdf(result);
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: filename,
    );
  }
}
