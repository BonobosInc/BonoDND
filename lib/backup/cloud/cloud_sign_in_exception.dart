enum CloudSignInFailure {
  canceled,
  reauthRequired,
  configuration,
  failed,
}

class CloudSignInException implements Exception {
  final CloudSignInFailure failure;
  final String? details;

  const CloudSignInException(this.failure, {this.details});

  @override
  String toString() => 'CloudSignInException(${failure.name}): $details';
}
