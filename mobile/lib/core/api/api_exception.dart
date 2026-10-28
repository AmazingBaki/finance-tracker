import 'package:dio/dio.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  rateLimit,
  server,
  unknown,
}

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.type = ApiErrorType.unknown,
    this.validationErrors,
  });

  final String message;
  final int? statusCode;
  final ApiErrorType type;
  final Map<String, List<String>>? validationErrors;

  bool get isConnectionError =>
      type == ApiErrorType.network || type == ApiErrorType.timeout;
  bool get canRetry =>
      isConnectionError ||
      type == ApiErrorType.server ||
      type == ApiErrorType.rateLimit;

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final rawData = error.response?.data;

    // Check for connection and timeout errors
    if (error.type == DioExceptionType.connectionError) {
      return const ApiException(
        'Отсутствует подключение к интернету или сервер недоступен.',
        type: ApiErrorType.network,
      );
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        'Превышено время ожидания ответа от сервера. Пожалуйста, повторите попытку.',
        type: ApiErrorType.timeout,
      );
    }

    if (error.type == DioExceptionType.cancel) {
      return const ApiException(
        'Запрос был отменён.',
        type: ApiErrorType.unknown,
      );
    }

    // Check if response is raw HTML (e.g., Nginx 502/504 error page)
    if (rawData is String) {
      final trimmed = rawData.trim();
      if (trimmed.startsWith('<!DOCTYPE') ||
          trimmed.startsWith('<html') ||
          trimmed.contains('<html>')) {
        final serverMsg = status != null
            ? 'Ошибка сервера (код $status).'
            : 'Сервер временно недоступен.';
        return ApiException(
          '$serverMsg Пожалуйста, повторите позже.',
          statusCode: status,
          type: ApiErrorType.server,
        );
      }
    }

    // Check JSON response
    if (rawData is Map<String, dynamic>) {
      // 1. Validation errors (HTTP 422)
      final rawErrors = rawData['errors'];
      if (rawErrors is Map) {
        final Map<String, List<String>> parsedErrors = {};
        for (final entry in rawErrors.entries) {
          final val = entry.value;
          if (val is List) {
            parsedErrors[entry.key.toString()] = val
                .map((e) => e.toString())
                .toList();
          } else if (val != null) {
            parsedErrors[entry.key.toString()] = [val.toString()];
          }
        }

        final firstMessage = parsedErrors.values.expand((e) => e).firstOrNull;
        return ApiException(
          firstMessage ??
              rawData['message']?.toString() ??
              'Ошибка валидации данных.',
          statusCode: status,
          type: ApiErrorType.validation,
          validationErrors: parsedErrors,
        );
      }

      // 2. Custom server error message
      if (rawData['message'] != null &&
          rawData['message'].toString().isNotEmpty) {
        return ApiException(
          rawData['message'].toString(),
          statusCode: status,
          type: _typeFromStatus(status),
        );
      }
    }

    // Fallback based on HTTP status code
    if (status != null) {
      return ApiException(
        switch (status) {
          400 => 'Некорректный запрос к серверу.',
          401 => 'Сессия истекла. Войдите в приложение снова.',
          403 => 'Недостаточно прав для выполнения действия.',
          404 => 'Запрошенные данные не найдены.',
          409 => 'Конфликт данных. Запись была изменена на другом устройстве.',
          422 => 'Проверьте правильность заполнения полей.',
          429 => 'Слишком много запросов. Подождите минуту и повторите.',
          >= 500 => 'Сервер временно недоступен. Ведутся технические работы.',
          _ => 'Произошла непредвиденная ошибка (код $status).',
        },
        statusCode: status,
        type: _typeFromStatus(status),
      );
    }

    return const ApiException(
      'Не удалось связаться с сервером. Проверьте интернет и повторите.',
      type: ApiErrorType.network,
    );
  }

  static ApiErrorType _typeFromStatus(int? status) {
    if (status == null) return ApiErrorType.unknown;
    return switch (status) {
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      422 => ApiErrorType.validation,
      429 => ApiErrorType.rateLimit,
      >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };
  }

  @override
  String toString() => message;
}
