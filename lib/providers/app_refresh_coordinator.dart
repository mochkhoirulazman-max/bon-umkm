class AppRefreshCoordinator {
  const AppRefreshCoordinator({required this.refreshAll});

  final Future<void> Function() refreshAll;
}
