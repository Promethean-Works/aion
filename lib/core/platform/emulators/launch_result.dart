sealed class LaunchResult {
  const LaunchResult();
}

class Launched extends LaunchResult {
  const Launched();
}

class LaunchNotInstalled extends LaunchResult {
  const LaunchNotInstalled();
}

class LaunchFailed extends LaunchResult {
  const LaunchFailed(this.reason);
  final String reason;
}
