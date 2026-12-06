import 'package:rhttp/rhttp.dart';
import 'package:toneharbor/init/initialized.dart';
import 'package:toneharbor/utils/base_utils.dart';

/// 云音乐 API 请求统一入口：配置了 API_TOKEN 时自动附加 Authorization。
class CloudMusicHttp {
  const CloudMusicHttp();

  HttpHeaders? _headers() {
    final token = (SharedPreferencesUtils.getCloudMusicApiToken() ?? '').trim();
    if (token.isEmpty) return null;
    return HttpHeaders.rawMap({'Authorization': 'Bearer $token'});
  }

  Future<dynamic> get(
    String url, {
    Map<String, String>? query,
    dynamic cancelToken,
  }) {
    return httpClientWrapper.get(
      url,
      query: query,
      headers: _headers(),
      cancelToken: cancelToken,
    );
  }

  Future<dynamic> post(
    String url, {
    Map<String, String>? query,
    dynamic cancelToken,
  }) {
    return httpClientWrapper.post(
      url,
      query: query,
      headers: _headers(),
      cancelToken: cancelToken,
    );
  }
}

const cloudMusicHttp = CloudMusicHttp();
