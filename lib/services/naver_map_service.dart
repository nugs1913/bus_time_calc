// lib/services/naver_map_service.dart

import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

class NaverMapService {
  final Dio dio;
  final Logger logger;

  static const String directionsUrl =
      'https://naveropenapi.apigw.ntruss.com/map-direction/v1/driving';
  static const String geocodingUrl =
      'https://naveropenapi.apigw.ntruss.com/map-geocode/v2/geocode';

  String clientId = ''; // 네이버 클라이언트 ID
  String clientSecret = ''; // 네이버 클라이언트 Secret

  NaverMapService({
    Dio? dio,
    Logger? logger,
  })  : dio = dio ?? Dio(),
        logger = logger ?? Logger();

  /// 경로 검색 (운전 경로)
  /// - startName: 출발지 이름 (선택)
  /// - startX: 출발지 경도
  /// - startY: 출발지 위도
  /// - goalX: 도착지 경도
  /// - goalY: 도착지 위도
  Future<RouteResponse?> getRoute({
    required double startX,
    required double startY,
    required double goalX,
    required double goalY,
    String? startName,
    String? goalName,
  }) async {
    try {
      final params = {
        'start': '$startX,$startY',
        'goal': '$goalX,$goalY',
        'option': 'trafast', // 빠른 길
      };

      final headers = {
        'X-NCP-APIGW-API-KEY-ID': clientId,
        'X-NCP-APIGW-API-KEY': clientSecret,
      };

      final response = await dio.get(
        directionsUrl,
        queryParameters: params,
        options: Options(headers: headers),
      );

      logger.i('Naver Route Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        return RouteResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      logger.e('DioException in getRoute: ${e.message}');
      rethrow;
    } catch (e) {
      logger.e('Exception in getRoute: $e');
      rethrow;
    }
  }

  /// 좌표를 주소로 변환 (역지오코딩)
  Future<String?> reverseGeocode({
    required double longitude,
    required double latitude,
  }) async {
    try {
      final params = {
        'coords': '$longitude,$latitude',
        'output': 'json',
      };

      final headers = {
        'X-NCP-APIGW-API-KEY-ID': clientId,
        'X-NCP-APIGW-API-KEY': clientSecret,
      };

      final response = await dio.get(
        geocodingUrl,
        queryParameters: params,
        options: Options(headers: headers),
      );

      logger.i('Reverse Geocoding Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['results'] != null && (data['results'] as List).isNotEmpty) {
          final result = data['results'][0];
          return result['address']['jibunAddress'] ??
              result['address']['roadAddress'];
        }
      }
      return null;
    } on DioException catch (e) {
      logger.e('DioException in reverseGeocode: ${e.message}');
      return null;
    } catch (e) {
      logger.e('Exception in reverseGeocode: $e');
      return null;
    }
  }

  /// 네이버 지도 앱으로 경로 안내 URL 생성
  String generateNaverMapUrl({
    required double startX,
    required double startY,
    required double goalX,
    required double goalY,
    String? startName,
    String? goalName,
  }) {
    final start = startName ?? '$startY,$startX';
    final goal = goalName ?? '$goalY,$goalX';

    return 'naver://map/directions?start=$startX,$startY&goal=$goalX,$goalY&appname=bus_transfer_calculator';
  }

  /// 웹 브라우저에서 경로 보기 URL
  String generateWebMapUrl({
    required double startX,
    required double startY,
    required double goalX,
    required double goalY,
  }) {
    return 'https://map.naver.com/index.nhn?menu=route&pathType=1&start=$startX,$startY&goal=$goalX,$goalY';
  }
}

// ======================== 모델 클래스 ========================

class RouteResponse {
  final String? code;
  final String? message;
  final RouteData? route;

  RouteResponse({
    this.code,
    this.message,
    this.route,
  });

  factory RouteResponse.fromJson(Map<String, dynamic> json) {
    return RouteResponse(
      code: json['code'].toString(),
      message: json['message'] as String?,
      route: json['route'] != null
          ? RouteData.fromJson(json['route'] as Map<String, dynamic>)
          : null,
    );
  }

  bool get isSuccess => code == '0';
}

class RouteData {
  final List<RoutePathData>? paths;
  final Map<String, dynamic>? summary;

  RouteData({
    this.paths,
    this.summary,
  });

  factory RouteData.fromJson(Map<String, dynamic> json) {
    return RouteData(
      paths: (json['traoptimal'] as List<dynamic>?)
          ?.map((e) => RoutePathData.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: json['summary'] as Map<String, dynamic>?,
    );
  }

  /// 총 이동 거리 (미터)
  int getTotalDistance() {
    final summary = this.summary;
    if (summary != null && summary['distance'] != null) {
      return summary['distance'] as int;
    }
    return 0;
  }

  /// 총 소요 시간 (초)
  int getTotalTime() {
    final summary = this.summary;
    if (summary != null && summary['duration'] != null) {
      return summary['duration'] as int;
    }
    return 0;
  }

  /// 총 소요 시간 (분)
  int getTotalTimeMinutes() {
    return (getTotalTime() / 60).ceil();
  }

  /// 총 소요 시간 포매팅 (시:분)
  String getFormattedTotalTime() {
    final seconds = getTotalTime();
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;

    if (hours > 0) {
      return '$hours시간 $minutes분';
    }
    return '$minutes분';
  }
}

class RoutePathData {
  final List<List<double>>? guides;
  final int? distance;
  final int? duration;

  RoutePathData({
    this.guides,
    this.distance,
    this.duration,
  });

  factory RoutePathData.fromJson(Map<String, dynamic> json) {
    return RoutePathData(
      guides: (json['guide'] as List<dynamic>?)
          ?.map((e) => [e['x'] as double, e['y'] as double])
          .toList(),
      distance: json['distance'] as int?,
      duration: json['duration'] as int?,
    );
  }
}

/// 경로 내 환승 정보
class TransferPoint {
  final double latitude; // 위도
  final double longitude; // 경도
  final String? stationName; // 정류소 이름
  final String? stationId; // 정류소 ID
  final int arrivalTimeSeconds; // 도착 예상 시간 (초)
  final String departingBusNumber; // 출발 버스 번호
  final String nextBusNumber; // 다음 버스 번호
  final int waitingTimeMinutes; // 대기 시간 (분)

  TransferPoint({
    required this.latitude,
    required this.longitude,
    this.stationName,
    this.stationId,
    required this.arrivalTimeSeconds,
    required this.departingBusNumber,
    required this.nextBusNumber,
    required this.waitingTimeMinutes,
  });

  String getFormattedArrivalTime() {
    final minutes = (arrivalTimeSeconds / 60).ceil();
    return '$minutes분';
  }
}

/// 전체 경로 정보 (버스 환승 포함)
class BusRouteInfo {
  final List<RouteLeg>? legs; // 경로 구간 정보
  final int totalTimeSeconds; // 총 소요 시간 (초)
  final int totalWaitingTimeSeconds; // 총 대기 시간 (초)
  final List<TransferPoint>? transferPoints; // 환승 지점

  BusRouteInfo({
    this.legs,
    required this.totalTimeSeconds,
    this.totalWaitingTimeSeconds = 0,
    this.transferPoints,
  });

  /// 환승 대기 시간 포함 총 시간 (분)
  int getTotalTimeWithWaitingMinutes() {
    return ((totalTimeSeconds + (totalWaitingTimeSeconds ?? 0)) / 60).ceil();
  }

  String getFormattedTotalTime() {
    final seconds = totalTimeSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;

    if (hours > 0) {
      return '$hours시간 $minutes분';
    }
    return '$minutes분';
  }

  String getFormattedWaitingTime() {
    final seconds = totalWaitingTimeSeconds ?? 0;
    final minutes = (seconds / 60).ceil();
    return '$minutes분';
  }
}

class RouteLeg {
  final String? busNumber;
  final String? startStationName;
  final String? endStationName;
  final int durationSeconds;
  final int distanceMeters;

  RouteLeg({
    this.busNumber,
    this.startStationName,
    this.endStationName,
    required this.durationSeconds,
    required this.distanceMeters,
  });

  String getFormattedDuration() {
    final minutes = (durationSeconds / 60).ceil();
    return '$minutes분';
  }

  String getFormattedDistance() {
    if (distanceMeters >= 1000) {
      return '${(distanceMeters / 1000).toStringAsFixed(1)}km';
    }
    return '${distanceMeters}m';
  }
}
