import 'url_strategy_helper_stub.dart'
    if (dart.library.js_interop) 'url_strategy_helper_web.dart' as impl;

/// Mengaktifkan clean URL tanpa hash (`#`) pada target Flutter Web.
/// Pada platform mobile/desktop menjadi no-op.
void configureAppUrlStrategy() => impl.configureAppUrlStrategyImpl();
