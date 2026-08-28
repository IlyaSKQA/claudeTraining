/// Постраничный запрос: номер страницы (с 1) и размер страницы.
class PageRequest {
  const PageRequest({required this.page, required this.pageSize});

  final int page;
  final int pageSize;

  int get offset => (page - 1) * pageSize;

  /// Разбирает ?page=&pageSize= с защитой от некорректных значений.
  factory PageRequest.fromQuery(
    Map<String, String> query, {
    int defaultPageSize = 10,
  }) {
    var page = int.tryParse(query['page'] ?? '') ?? 1;
    var pageSize = int.tryParse(query['pageSize'] ?? '') ?? defaultPageSize;
    if (page < 1) page = 1;
    if (pageSize < 1) pageSize = defaultPageSize;
    if (pageSize > 200) pageSize = 200;
    return PageRequest(page: page, pageSize: pageSize);
  }
}

/// Одна страница результатов + сведения для навигации.
Map<String, Object?> pageResponse({
  required List<Map<String, Object?>> items,
  required PageRequest request,
  required int totalItems,
}) {
  final totalPages =
      totalItems == 0 ? 0 : ((totalItems + request.pageSize - 1) ~/ request.pageSize);
  return <String, Object?>{
    'items': items,
    'page': request.page,
    'pageSize': request.pageSize,
    'totalItems': totalItems,
    'totalPages': totalPages,
  };
}
