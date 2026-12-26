// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../../services/cache/cache_client_interface.dart';
import '../../services/cache/cache_manager_service.dart';

class CacheSelectionScreen extends StatefulWidget {
  const CacheSelectionScreen({super.key});

  @override
  State<CacheSelectionScreen> createState() => _CacheSelectionScreenState();
}

class _CacheSelectionScreenState extends State<CacheSelectionScreen> {
  CacheStrategyType _selectedType = CacheStrategyType.dioCacheInterceptor;
  bool _isLoading = false;

  final Map<CacheStrategyType, IconData> _icons = {
    CacheStrategyType.dioCacheInterceptor: Icons.swap_horiz_rounded,
    CacheStrategyType.flutterCacheManager: Icons.folder_zip_rounded,
    CacheStrategyType.flutterSecureHttpCache: Icons.security_rounded,
  };

  final Map<CacheStrategyType, String> _badgeLabels = {
    CacheStrategyType.dioCacheInterceptor: 'Dio Interceptor + File/MemStore',
    CacheStrategyType.flutterCacheManager: 'CacheManager + FileStore Isolado',
    CacheStrategyType.flutterSecureHttpCache: 'Secure Cache + Crypto SQLite',
  };

  Future<void> _applySelection() async {
    setState(() {
      _isLoading = true;
    });

    final cacheService = Modular.get<CacheManagerService>();

    try {
      await cacheService.selectStrategy(_selectedType);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Estratégia "${_selectedType.displayName}" ativada! Todo o cache anterior foi limpo.',
            ),
            backgroundColor: Colors.green.shade700,
            duration: const Duration(seconds: 3),
          ),
        );
        Modular.to.navigate('/deputados');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao selecionar estratégia: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Benchmark de Cache'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cleaning_services_rounded,
                        color: theme.colorScheme.primary,
                        size: 32,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ambiente de Teste Isolado',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ao selecionar uma biblioteca, todo o cache de todas as 3 estruturas será apagado completamente.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Escolha a biblioteca de cache:',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: CacheStrategyType.values.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final strategy = CacheStrategyType.values[index];
                    final isSelected = strategy == _selectedType;

                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedType = strategy;
                        });
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                          color: isSelected
                              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.2)
                              : theme.cardColor,
                        ),
                        child: Row(
                          children: [
                            Radio<CacheStrategyType>(
                              value: strategy,
                              groupValue: _selectedType,
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedType = value;
                                  });
                                }
                              },
                            ),
                            Icon(
                              _icons[strategy],
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : Colors.grey.shade600,
                              size: 28,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strategy.displayName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    strategy.description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      _badgeLabels[strategy] ?? '',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isLoading ? null : _applySelection,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text('Limpando Caches e Iniciando...'),
                        ],
                      )
                    : const Text(
                        'Confirmar e Iniciar Aplicação',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
