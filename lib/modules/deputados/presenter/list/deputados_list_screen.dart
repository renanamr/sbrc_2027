import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../../../services/cache/cache_client_interface.dart';
import '../../domain/entities/deputado.dart';
import '../../infra/models/benchmark_result.dart';
import '../widget/deputado_card.dart';
import 'deputados_list_bloc.dart';

class DeputadosListScreen extends StatefulWidget {
  final DeputadosBloc bloc;

  const DeputadosListScreen({
    super.key,
    required this.bloc,
  });

  @override
  State<DeputadosListScreen> createState() => _DeputadosListScreenState();
}

class _DeputadosListScreenState extends State<DeputadosListScreen> {
  @override
  void initState() {
    super.initState();
    widget.bloc.carregar();
  }

  @override
  void dispose() {
    widget.bloc.dispose();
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
                      ? 'Benchmark: API'
                      : 'Benchmark: Cache',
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
                    ? 'Será feita a chamada diretamente para a API, medindo o tempo da requisição + criptografia e salvamento no cache.'
                    : 'Será feita a busca lendo diretamente do cache, medindo o tempo de leitura e descriptografia.',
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
      final result = await widget.bloc.executarBenchmark(
        isApiTest: isApiTest,
        quantidade: quantidade,
      );

      if (mounted) {
        _showBenchmarkResultDialog(result);
      }
    }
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
          initialChildSize: 0.6,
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
                              'Resultado do Benchmark',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              result.isApiTest
                                  ? 'API (Com Criptografia e Escrita)'
                                  : 'Cache (Com Descriptografia e Leitura)',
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
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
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
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Média',
                          value: '${result.tempoMedio.toStringAsFixed(1)} ms',
                          icon: Icons.speed_rounded,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MetricCard(
                          title: 'Mais Rápido',
                          value: '${result.tempoMinimo} ms',
                          icon: Icons.flash_on_rounded,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MetricCard(
                          title: 'Mais Demorou',
                          value: '${result.tempoMaximo} ms',
                          icon: Icons.timer_rounded,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Histórico de Execuções (${result.timesInMs.length} requisições):',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: result.timesInMs.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final time = result.timesInMs[index];
                        final isMax = time == result.tempoMaximo && result.timesInMs.length > 1;
                        final isMin = time == result.tempoMinimo && result.timesInMs.length > 1;

                        Color? badgeColor;
                        String badgeText = '';
                        if (isMin) {
                          badgeColor = Colors.green.shade100;
                          badgeText = 'Mais rápido';
                        } else if (isMax) {
                          badgeColor = Colors.orange.shade100;
                          badgeText = 'Mais demorou';
                        }

                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          leading: CircleAvatar(
                            radius: 12,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          title: Text('Requisição #${index + 1}'),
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
                              Text(
                                '$time ms',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fechar'),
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
              'Deputados',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Cache: ${widget.bloc.activeStrategyName}',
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
          StreamBuilder<List<Deputado>>(
            stream: widget.bloc.deputados,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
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
                          'Erro ao carregar dados: ${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => widget.bloc.carregar(),
                          child: const Text('Tentar Novamente'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final deputados = snapshot.data!;

              return RefreshIndicator(
                onRefresh: () async {
                  widget.bloc.carregar();
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: deputados.length,
                  itemBuilder: (context, index) {
                    return DeputadoCard(
                      deputado: deputados[index],
                      onTap: () {
                        Modular.to.pushNamed(
                          '/deputados/details',
                          arguments: deputados[index],
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
          StreamBuilder<BenchmarkProgress?>(
            stream: widget.bloc.benchmarkProgress,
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

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
