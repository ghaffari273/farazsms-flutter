/// Exceptions thrown by the Faraz SMS client.
library;

/// Base class for all Faraz SMS errors.
class FarazSmsException implements Exception {
  final String message;

  const FarazSmsException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when the client is misconfigured or call input is invalid.
class FarazSmsConfigurationException extends FarazSmsException {
  const FarazSmsConfigurationException(super.message);
}

/// Thrown when the API returns an HTTP error or `status: "error"`.
class FarazSmsApiException extends FarazSmsException {
  /// HTTP status code.
  final int statusCode;

  /// Decoded response body, when available.
  final dynamic response;

  const FarazSmsApiException(
    super.message, {
    required this.statusCode,
    this.response,
  });

  @override
  String toString() => 'FarazSmsApiException($statusCode): $message';
}

/// Thrown when the request fails at the network level or times out.
class FarazSmsNetworkException extends FarazSmsException {
  final Object? cause;

  const FarazSmsNetworkException(super.message, {this.cause});
}
