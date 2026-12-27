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

class BenchmarkItemResult {
  final int index;
  final int timeInUs; // Tempo em microsegundos
  final int payloadSizeBytes; // Tamanho em bytes

  BenchmarkItemResult({
    required this.index,
    required this.timeInUs,
    required this.payloadSizeBytes,
  });

  double get timeInMs => timeInUs / 1000.0;
}

class BenchmarkResult {
  final CacheStrategyType strategyType;
  final bool isApiTest;
  final int totalRequests;
  final List<BenchmarkItemResult> items;

  BenchmarkResult({
    required this.strategyType,
    required this.isApiTest,
    required this.totalRequests,
    required this.items,
  });

  List<int> get timesInUs => items.map((e) => e.timeInUs).toList();

  int get tempoMinimoUs => timesInUs.isEmpty ? 0 : timesInUs.reduce(math.min);
  int get tempoMaximoUs => timesInUs.isEmpty ? 0 : timesInUs.reduce(math.max);
  double get tempoMedioUs =>
      timesInUs.isEmpty ? 0 : timesInUs.reduce((a, b) => a + b) / timesInUs.length;

  double get tempoMinimoMs => tempoMinimoUs / 1000.0;
  double get tempoMaximoMs => tempoMaximoUs / 1000.0;
  double get tempoMedioMs => tempoMedioUs / 1000.0;

  int get totalSizeBytes =>
      items.isEmpty ? 0 : items.fold(0, (sum, item) => sum + item.payloadSizeBytes);

  double get mediaSizeBytes =>
      items.isEmpty ? 0 : totalSizeBytes / items.length;
}
