import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../../../services/cache/cache_client_interface.dart';
import '../../../../services/pdf/pdf_report_service.dart';
import '../../domain/entities/deputado.dart';
import '../../infra/models/benchmark_result.dart';
import 'deputados_details_bloc.dart';
import '../../../../utils/deputado_details_state.dart';

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    final kb = bytes / 1024.0;
    return '${kb.toStringAsFixed(2)} KB';
  }
  final mb = bytes / (1024.0 * 1024.0);
  return '${mb.toStringAsFixed(2)} MB';
}

String formatTimeMacro(double us) {
  if (us < 1000) {
    return '${us.toStringAsFixed(0)} µs';
  }
  final ms = us / 1000.0;
  if (ms < 1000) {
    return '${ms.toStringAsFixed(2)} ms';
  }
  final sec = ms / 1000.0;
  return '${sec.toStringAsFixed(2)} s';
}

class DeputadoDetailsScreen extends StatefulWidget {
  final Deputado deputado;
  final DeputadoDetailsBloc? bloc;

  const DeputadoDetailsScreen({
    super.key,
    required this.deputado,
    this.bloc,
  });

  @override
  State<DeputadoDetailsScreen> createState() =>
      _DeputadoDetailsScreenState();
}

class _DeputadoDetailsScreenState extends State<DeputadoDetailsScreen> {
  late final DeputadoDetailsBloc bloc;

  @override
  void initState() {
    super.initState();

    bloc = widget.bloc ?? Modular.get<DeputadoDetailsBloc>();
    bloc.carregar(widget.deputado);
  }

  @override
  void dispose() {
    bloc.dispose();
    super.dispose();
  }

  void _switchCacheStrategy() {
    Modular.to.navigate('/');
  }

  Future<void> _openBenchmarkDialog({required bool isApiTest}) async {
    final controller = TextEditingController(text: '5');

    final quantidade = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                isApiTest ? Icons.cloud_download_rounded : Icons.storage_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isApiTest
                      ? 'Benchmark Detalhes: API'
                      : 'Benchmark Detalhes: Cache',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isApiTest
                    ? 'Será feita a chamada diretamente para a API de detalhes, medindo o tempo de requisição de rede + criptografia e gravação no cache.'
                    : 'Será feita a busca lendo diretamente do cache de detalhes, medindo o tempo de leitura do disco e descriptografia.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantidade de requisições',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final val = int.tryParse(controller.text);
                if (val != null && val > 0) {
                  Navigator.of(context).pop(val);
                }
              },
              child: const Text('Iniciar Teste'),
            ),
          ],
        );
      },
    );

    if (quantidade != null && quantidade > 0 && mounted) {
      final result = await bloc.executarBenchmark(
        deputado: widget.deputado,
        isApiTest: isApiTest,
        quantidade: quantidade,
      );

      if (mounted) {
        _showBenchmarkResultDialog(result);
      }
    }
  }

  void _showPrecisionDetailsDialog({
    required String titulo,
    required double us,
    required int payloadBytes,
    required BenchmarkResult result,
  }) {
    final ms = us / 1000.0;
    final sec = ms / 1000.0;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.analytics_rounded, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Valores Exatos com Alta Precisão:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _DetailRow(label: 'Microsegundos (µs):', value: '${us.toStringAsFixed(2)} µs'),
              _DetailRow(label: 'Milissegundos (ms):', value: '${ms.toStringAsFixed(4)} ms'),
              _DetailRow(label: 'Segundos (s):', value: '${sec.toStringAsFixed(6)} s'),
              const Divider(height: 24),
              _DetailRow(label: 'Tamanho em Bytes:', value: '$payloadBytes Bytes'),
              _DetailRow(label: 'Tamanho Formatado:', value: formatBytes(payloadBytes)),
              const Divider(height: 24),
              _DetailRow(label: 'Estratégia:', value: result.strategyType.displayName),
              _DetailRow(
                label: 'Operação:',
                value: result.isApiTest
                    ? 'API (Busca de Rede + Criptografia AES-GCM e Escrita)'
                    : 'Cache (Leitura de Disco + Descriptografia AES-GCM)',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  void _showBenchmarkResultDialog(BenchmarkResult result) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        result.isApiTest
                            ? Icons.cloud_done_rounded
                            : Icons.sd_storage_rounded,
                        color: theme.colorScheme.primary,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Resultado do Benchmark (Detalhes)',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              result.isApiTest
                                  ? 'API (Busca + Criptografia & Escrita)'
                                  : 'Cache (Leitura + Descriptografia)',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Estratégia:',
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          result.strategyType.displayName,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '💡 Clique em qualquer card abaixo para ver o valor exato:',
                    style: theme.textTheme.labelSmall?.copyWith(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Média',
                          value: formatTimeMacro(result.tempoMedioUs),
                          subtitle: formatBytes(result.mediaSizeBytes.round()),
                          icon: Icons.speed_rounded,
                          color: Colors.blue,
                          onTap: () {
                            _showPrecisionDetailsDialog(
                              titulo: 'Métricas Médias',
                              us: result.tempoMedioUs,
                              payloadBytes: result.mediaSizeBytes.round(),
                              result: result,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MetricCard(
                          title: 'Mais Rápida',
                          value: formatTimeMacro(result.tempoMinimoUs.toDouble()),
                          subtitle: formatBytes(result.items.isEmpty ? 0 : result.items.reduce((a, b) => a.timeInUs < b.timeInUs ? a : b).payloadSizeBytes),
                          icon: Icons.flash_on_rounded,
                          color: Colors.green,
                          onTap: () {
                            final minItem = result.items.reduce((a, b) => a.timeInUs < b.timeInUs ? a : b);
                            _showPrecisionDetailsDialog(
                              titulo: 'Requisição Mais Rápida (#${minItem.index})',
                              us: minItem.timeInUs.toDouble(),
                              payloadBytes: minItem.payloadSizeBytes,
                              result: result,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _MetricCard(
                          title: 'Mais Demorou',
                          value: formatTimeMacro(result.tempoMaximoUs.toDouble()),
                          subtitle: formatBytes(result.items.isEmpty ? 0 : result.items.reduce((a, b) => a.timeInUs > b.timeInUs ? a : b).payloadSizeBytes),
                          icon: Icons.timer_rounded,
                          color: Colors.orange.shade800,
                          onTap: () {
                            final maxItem = result.items.reduce((a, b) => a.timeInUs > b.timeInUs ? a : b);
                            _showPrecisionDetailsDialog(
                              titulo: 'Requisição Mais Demorada (#${maxItem.index})',
                              us: maxItem.timeInUs.toDouble(),
                              payloadBytes: maxItem.payloadSizeBytes,
                              result: result,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Histórico das ${result.items.length} Requisições:',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: result.items.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = result.items[index];
                        final isMax = item.timeInUs == result.tempoMaximoUs && result.items.length > 1;
                        final isMin = item.timeInUs == result.tempoMinimoUs && result.items.length > 1;

                        Color? badgeColor;
                        String badgeText = '';
                        if (isMin) {
                          badgeColor = Colors.green.shade100;
                          badgeText = 'Mais rápida';
                        } else if (isMax) {
                          badgeColor = Colors.orange.shade100;
                          badgeText = 'Mais demorou';
                        }

                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          onTap: () {
                            _showPrecisionDetailsDialog(
                              titulo: 'Requisição #${item.index}',
                              us: item.timeInUs.toDouble(),
                              payloadBytes: item.payloadSizeBytes,
                              result: result,
                            );
                          },
                          leading: CircleAvatar(
                            radius: 12,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              '${item.index}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          title: Text('Requisição #${item.index}'),
                          subtitle: Text(
                            'Carga: ${formatBytes(item.payloadSizeBytes)}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (badgeText.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: badgeColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    badgeText,
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatTimeMacro(item.timeInUs.toDouble()),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const Text(
                                    'Toque p/ detalhes',
                                    style: TextStyle(fontSize: 9, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Fechar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                          ),
                          onPressed: () async {
                            final strategyCleanName = result.strategyType.name;
                            await PdfReportService.downloadOrSharePdf(
                              result,
                              filename: 'relatorio_benchmark_detalhes_$strategyCleanName.pdf',
                            );
                          },
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text('Baixar PDF'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detalhes do deputado',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Cache: ${bloc.activeStrategyName}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.storage_rounded),
            tooltip: 'Benchmark: Recarregar do Cache',
            onPressed: () => _openBenchmarkDialog(isApiTest: false),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_download_rounded),
            tooltip: 'Benchmark: Requisitar da API',
            onPressed: () => _openBenchmarkDialog(isApiTest: true),
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            tooltip: 'Trocar biblioteca de cache',
            onPressed: _switchCacheStrategy,
          ),
        ],
      ),
      body: Stack(
        children: [
          StreamBuilder<DeputadoDetailsState>(
            stream: bloc.state,
            builder: (context, snapshot) {
              final state = snapshot.data;

              if (state == null ||
                  state.status == DeputadoDetailsStatus.initial ||
                  state.status == DeputadoDetailsStatus.loading) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (state.status == DeputadoDetailsStatus.error) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Colors.red,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Não foi possível carregar os dados.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => bloc.carregar(widget.deputado),
                          child: const Text('Tentar Novamente'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final deputado = state.deputado!;

              return RefreshIndicator(
                onRefresh: () async {
                  bloc.carregar(widget.deputado);
                },
                child: _DetalhesContent(
                  deputado: deputado,
                ),
              );
            },
          ),
          StreamBuilder<BenchmarkProgress?>(
            stream: bloc.benchmarkProgress,
            builder: (context, snapshot) {
              final progress = snapshot.data;
              if (progress == null) return const SizedBox.shrink();

              return Container(
                color: Colors.black54,
                child: Center(
                  child: Card(
                    margin: const EdgeInsets.all(32),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 20),
                          Text(
                            progress.isApiTest
                                ? 'Executando Benchmark de API...'
                                : 'Executando Benchmark de Cache...',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Requisição ${progress.current} de ${progress.total}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DetalhesContent extends StatelessWidget {
  final Deputado deputado;

  const _DetalhesContent({
    required this.deputado,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CabecalhoDeputado(
            deputado: deputado,
          ),
          const SizedBox(height: 24),
          _InformacaoCard(
            titulo: 'Informações parlamentares',
            children: [
              _InfoItem(
                titulo: 'Partido',
                valor: deputado.siglaPartido,
              ),
              _InfoItem(
                titulo: 'UF',
                valor: deputado.siglaUf,
              ),
              _InfoItem(
                titulo: 'ID',
                valor: deputado.id.toString(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InformacaoCard(
            titulo: 'Contato',
            children: [
              _InfoItem(
                titulo: 'E-mail',
                valor: deputado.email,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CabecalhoDeputado extends StatelessWidget {
  final Deputado deputado;

  const _CabecalhoDeputado({
    required this.deputado,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 70,
          backgroundImage: NetworkImage(
            deputado.uriFoto,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          deputado.nome,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          '${deputado.siglaPartido} • ${deputado.siglaUf}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _InformacaoCard extends StatelessWidget {
  final String titulo;
  final List<Widget> children;

  const _InformacaoCard({
    required this.titulo,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String titulo;
  final String valor;

  const _InfoItem({
    required this.titulo,
    required this.valor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
