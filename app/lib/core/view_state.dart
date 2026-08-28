enum ViewStatus { loading, data, empty, error }

/// Minimal async UI state. Keeps screens free of try/catch boilerplate.
class ViewState<T> {
  const ViewState._(this.status, {this.data, this.message});

  final ViewStatus status;
  final T? data;
  final String? message;

  factory ViewState.loading() => ViewState._(ViewStatus.loading);
  factory ViewState.data(T data) => ViewState._(ViewStatus.data, data: data);
  factory ViewState.empty(String message) =>
      ViewState._(ViewStatus.empty, message: message);
  factory ViewState.error(String message) =>
      ViewState._(ViewStatus.error, message: message);
}
