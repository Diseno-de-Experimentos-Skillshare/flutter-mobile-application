import 'package:dio/dio.dart';
import 'package:firebase_performance/firebase_performance.dart';

class PerformanceInterceptor extends Interceptor {
  final Map<RequestOptions, HttpMetric> _metrics = {};

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      // Extraemos el método HTTP
      HttpMethod httpMethod = HttpMethod.values.firstWhere(
        (m) => m.name.toUpperCase() == options.method.toUpperCase(),
        orElse: () => HttpMethod.Get,
      );

      // Iniciamos la métrica
      final metric = FirebasePerformance.instance.newHttpMetric(
        options.uri.toString(),
        httpMethod,
      );
      
      await metric.start();
      _metrics[options] = metric;
    } catch (_) {
      // Si falla la inicialización de la métrica, dejamos que la petición continúe
    }
    return super.onRequest(options, handler);
  }

  @override
  Future<void> onResponse(Response response, ResponseInterceptorHandler handler) async {
    final metric = _metrics[response.requestOptions];
    if (metric != null) {
      metric.httpResponseCode = response.statusCode;
      await metric.stop();
      _metrics.remove(response.requestOptions);
    }
    return super.onResponse(response, handler);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final metric = _metrics[err.requestOptions];
    if (metric != null) {
      metric.httpResponseCode = err.response?.statusCode;
      await metric.stop();
      _metrics.remove(err.requestOptions);
    }
    return super.onError(err, handler);
  }
}
