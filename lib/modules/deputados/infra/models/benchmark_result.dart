import 'dart:math' as math;
import '../../../../services/cache/cache_client_interface.dart';

class BenchmarkProgress {
  final int current;
  final int total;
  final bool isApiTest;

  BenchmarkProgress({
    required this.current,
    required this.total,
    required this.isApiTest,
  });
}

class BenchmarkResult {
  final CacheStrategyType strategyType;
  final bool isApiTest;
  final int totalRequests;
  final List<int> timesInMs;

  BenchmarkResult({
    required this.strategyType,
    required this.isApiTest,
    required this.totalRequests,
    required this.timesInMs,
  });

  int get tempoMinimo => timesInMs.isEmpty ? 0 : timesInMs.reduce(math.min);
  int get tempoMaximo => timesInMs.isEmpty ? 0 : timesInMs.reduce(math.max);
  double get tempoMedio =>
      timesInMs.isEmpty ? 0 : timesInMs.reduce((a, b) => a + b) / timesInMs.length;
}
