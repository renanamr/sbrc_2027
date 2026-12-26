import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../domain/entities/deputado.dart';
import 'deputados_details_bloc.dart';
import '../../../../utils/deputado_details_state.dart';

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
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Recarregar chamada',
            onPressed: () {
              bloc.carregar(widget.deputado);
            },
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            tooltip: 'Trocar biblioteca de cache',
            onPressed: _switchCacheStrategy,
          ),
        ],
      ),
      body: StreamBuilder<DeputadoDetailsState>(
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
