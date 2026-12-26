# Estrutura de Cache Extensível e Seleção de Bibliotecas

Esta proposta refatora a camada de dados e cache da aplicação para remover o cache manual legado em SQLite (sqflite) e implementar uma arquitetura de cache extensível com suporte a 3 bibliotecas distintas:
1. **`dio_cache_interceptor`**
2. **`flutter_cache_manager`**
3. **`flutter_secure_http_cache`** (já inclusa no projeto)

Ao abrir a aplicação, uma tela inicial permitirá selecionar a biblioteca desejada para o teste. Ao efetuar a seleção de qualquer estratégia, os caches de **todas** as 3 estruturas serão completamente limpos antes da navegação para evitar misturar dados. Cada biblioteca utilizará seu próprio diretório/banco de dados isolado.

## User Review Required

> [!IMPORTANT]
> A implementação atual de cache em SQLite (`sqflite` via `DatabaseService` e `DeputadosLocalDataSource`) será completamente removida. O cache agora ocorrerá de forma transparente na camada HTTP através da estratégia selecionada pelo usuário.

> [!NOTE]
> Adicionaremos as dependências `dio_cache_interceptor`, `flutter_cache_manager` e `path_provider` no `pubspec.yaml`.

## Open Questions

Nenhuma pergunta pendente. O comportamento desejado está claro.

## Proposed Changes

---

### Dependências & Projeto Base

#### [MODIFY] [pubspec.yaml](file:///Users/renanrocha/StudioProjects/sbrc_2027/pubspec.yaml)
- Adicionar `dio_cache_interceptor`, `flutter_cache_manager` e `path_provider`.

---

### Camada de Serviços de Cache Extensível

#### [NEW] [cache_client_interface.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/services/cache/cache_client_interface.dart)
- Definir a interface `ICacheClient` com métodos comuns:
  - `String get name`
  - `CacheStrategyType get type`
  - `Future<dynamic> getJson(String url)`
  - `Future<void> clearCache()`

#### [NEW] [dio_cache_client.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/services/cache/dio_cache_client.dart)
- Implementação de `ICacheClient` usando `Dio` + `dio_cache_interceptor` com um `FileCacheStore` / `MemCacheStore` em um subdiretório isolado (`/dio_cache_store/`).

#### [NEW] [flutter_cache_manager_client.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/services/cache/flutter_cache_manager_client.dart)
- Implementação de `ICacheClient` utilizando `CacheManager` com chave e diretório de armazenamento dedicados (`flutter_cache_manager_store`).

#### [NEW] [flutter_secure_http_cache_client.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/services/cache/flutter_secure_http_cache_client.dart)
- Implementação de `ICacheClient` utilizando a biblioteca `FlutterSecureHttpCache`.

#### [NEW] [cache_manager_service.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/services/cache/cache_manager_service.dart)
- Gerenciador central de cache registrado no Flutter Modular.
- Mantém a instância do cliente ativo (`ICacheClient activeClient`).
- Método `selectStrategy(CacheStrategyType strategy)`: executa `clearCache()` em todas as 3 bibliotecas simultaneamente antes de definir a nova estratégia ativa.

---

### Interface do Usuário (Seleção de Estratégia)

#### [NEW] [cache_selection_screen.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/cache_selection/cache_selection_screen.dart)
- Tela exibida ao abrir o app para o usuário escolher entre Dio Cache Interceptor, Flutter Cache Manager e Flutter Secure HTTP Cache.
- Mostra detalhes visuais sobre a estratégia selecionada e executa a limpeza geral de cache ao prosseguir.

#### [MODIFY] [deputados_list_screen.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/deputados/presenter/list/deputados_list_screen.dart)
- Exibe o nome da biblioteca de cache ativa na AppBar.
- Adiciona um botão/ação na AppBar para permitir alternar a biblioteca a qualquer momento (redirecionando para a tela de seleção).

---

### Refatoração da Camada de Deputados e Injeção de Dependências

#### [MODIFY] [deputados_remote_datasource.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/deputados/external/datasources/deputados_remote_datasource.dart)
- Refatorar para utilizar o `CacheManagerService` / `ICacheClient` ativo para realizar as requisições HTTP (`/deputados` e `/deputados/{id}`).

#### [MODIFY] [deputados_repository_impl.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/deputados/infra/repositories/deputados_repository_impl.dart)
- Remover dependência de `IDeputadosLocalDataSource`. A busca e o retorno do cache ocorrem diretamente via `remoteDataSource` / `ICacheClient`.

#### [MODIFY] [deputados_module.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/deputados/deputados_module.dart)
- Atualizar bindings para remover `DeputadosLocalDataSource` e injetar `CacheManagerService`.

#### [MODIFY] [app_module.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/app_module.dart)
- Registrar `CacheManagerService` e configurar as rotas `/` (`CacheSelectionScreen`) e `/deputados` (`DeputadosModule`).

#### [DELETE] [database_service.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/services/database_service.dart)
- Removido completamente (sqflite antigo).

#### [DELETE] [deputados_local_datasource.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/deputados/external/datasources/deputados_local_datasource.dart)
- Removido completamente.

#### [DELETE] [interface_deputados_local_datasource.dart](file:///Users/renanrocha/StudioProjects/sbrc_2027/lib/modules/deputados/infra/datasources/interface_deputados_local_datasource.dart)
- Removido completamente.

---

## Verification Plan

### Automated Tests
- Executar `flutter test` e `flutter analyze` via `run_shell_command` para garantir que não existam erros de compilação ou linter.

### Manual Verification
- Iniciar a aplicação no dispositivo/emulador Android.
- Selecionar a 1ª biblioteca (`Dio Cache Interceptor`), listar os deputados e abrir um detalhe.
- Alternar para a 2ª biblioteca (`Flutter Cache Manager`), confirmar que os caches anteriores foram apagados e testar a requisição.
- Alternar para a 3ª biblioteca (`Flutter Secure HTTP Cache`), confirmar que os caches foram limpos e validar o funcionamento.
