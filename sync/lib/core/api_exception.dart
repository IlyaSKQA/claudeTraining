class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.url});
  final String message;
  final int? statusCode;
  final String? url;

  @override
  String toString() =>
      'ApiException($statusCode): $message${url == null ? '' : ' [$url]'}';
}
