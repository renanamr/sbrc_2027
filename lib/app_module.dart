import 'package:flutter_modular/flutter_modular.dart';
import 'modules/cache_selection/cache_selection_screen.dart';
import 'modules/deputados/deputados_module.dart';
import 'services/cache/cache_manager_service.dart';

class AppModule extends Module {
  @override
  void binds(Injector i) {
    i.addSingleton<CacheManagerService>(CacheManagerService.new);
  }

  @override
  void exportedBinds(Injector i) {
    i.addSingleton<CacheManagerService>(CacheManagerService.new);
  }

  @override
  void routes(RouteManager r) {
    r.child('/', child: (context) => const CacheSelectionScreen());
    r.module('/deputados', module: DeputadosModule());
  }
}
