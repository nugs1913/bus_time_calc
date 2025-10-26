import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'dart:math' as math;

class GyeonggiBusService {
  final Dio dio;
  final Logger logger;

  // 경기도 버스 API 기본 설정
  static const String busStationBaseUrl = 'https://openapi.gg.go.kr/BusStation';
  static const String busArrivalBaseUrl = 'https://openapi.gg.go.kr/BusArrival';

  String apiKey = ''; // 공공데이터포탈에서 발급받은 API 키 입력

  GyeonggiBusService({
    Dio? dio,
    Logger? logger,
  })  : dio = dio ?? Dio(),
        logger = logger ?? Logger();

  /// 버스 정류소 정보 조회
  /// - SIGUN_NM: 시군명 (예: "성남시")
  /// - SIGUN_CD: 시군코드 (선택)
  /// - pIndex: 페이지 번호 (기본값: 1)
  /// - pSize: 페이지 크기 (기본값: 100)
  Future<BusStationResponse> getBusStations({
    String? sigunNm,
    String? sigunCd,
    int pIndex = 1,
    int pSize = 100,
  }) async {
    try {
      final params = {
        'Key': apiKey,
        'Type': 'json', // json 형식으로 요청
        'pIndex': pIndex,
        'pSize': pSize,
      };

      if (sigunNm != null) {
        params['SIGUN_NM'] = sigunNm;
      }
      if (sigunCd != null) {
        params['SIGUN_CD'] = sigunCd;
      }

      final response = await dio.get(
        busStationBaseUrl,
        queryParameters: params,
      );

      logger.i('Bus Stations Response: ${response.statusCode}');

      return BusStationResponse.fromJson(response.data);
    } on DioException catch (e) {
      logger.e('DioException in getBusStations: ${e.message}');
      rethrow;
    } catch (e) {
      logger.e('Exception in getBusStations: $e');
      rethrow;
    }
  }

  /// 정류소 ID로 버스 도착 정보 조회
  /// - stationId: 정류소 ID
  Future<BusArrivalResponse> getBusArrival({
    required String stationId,
  }) async {
    try {
      final params = {
        'serviceKey': apiKey,
        'stationId': stationId,
        'numOfRows': 100,
        '_type': 'json',
      };

      final response = await dio.get(
        busArrivalBaseUrl,
        queryParameters: params,
      );

      logger.i('Bus Arrival Response: ${response.statusCode}');

      return BusArrivalResponse.fromJson(response.data);
    } on DioException catch (e) {
      logger.e('DioException in getBusArrival: ${e.message}');
      rethrow;
    } catch (e) {
      logger.e('Exception in getBusArrival: $e');
      rethrow;
    }
  }

  /// 좌표로 가장 가까운 정류소 찾기
  /// - latitude: 위도
  /// - longitude: 경도
  /// - radiusM: 검색 반경 (미터)
  Future<List<BusStation>> getNearestStations({
    required double latitude,
    required double longitude,
    int radiusM = 500,
  }) async {
    try {
      // 경기도의 모든 정류소를 가져온 후 거리 계산
      final response = await getBusStations(pSize: 1000);

      final stations = response.busStationList ?? [];

      // 거리 계산 및 정렬
      final nearbyStations = stations
          .map((station) {
            final distance = _calculateDistance(
              latitude,
              longitude,
              station.wgs84Lat ?? 0,
              station.wgs84Logt ?? 0,
            );
            return MapEntry(station, distance);
          })
          .where((entry) => entry.value <= radiusM)
          .toList()
        ..sort((a, b) => a.value.compareTo(b.value));

      return nearbyStations.map((e) => e.key).toList();
    } catch (e) {
      logger.e('Exception in getNearestStations: $e');
      rethrow;
    }
  }

  /// Haversine 공식으로 두 지점 간의 거리 계산 (미터 단위)
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = (math.sin(dLat / 2) * math.sin(dLat / 2)) +
        (math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2));
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadiusKm * c * 1000; // 미터 단위로 반환
  }

  double _toRadians(double degrees) {
    return degrees * (3.14159265359 / 180);
  }
}

// ======================== 모델 클래스 ========================

class BusStationResponse {
  final int? listTotalCount;
  final String? code;
  final String? message;
  final String? apiVersion;
  final List<BusStation>? busStationList;

  BusStationResponse({
    this.listTotalCount,
    this.code,
    this.message,
    this.apiVersion,
    this.busStationList,
  });

  factory BusStationResponse.fromJson(Map<String, dynamic> json) {
    return BusStationResponse(
      listTotalCount: json['LIST_TOTAL_COUNT'] as int?,
      code: json['CODE'] as String?,
      message: json['MESSAGE'] as String?,
      apiVersion: json['API_VERSION'] as String?,
      busStationList: (json['BusStationList'] as List<dynamic>?)
          ?.map((e) => BusStation.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BusStation {
  final String? sigunNm;
  final String? sigunCd;
  final String? stationNmInfo;
  final String? engStationNmInfo;
  final String? stationId;
  final String? stationManageNo;
  final String? stationDivNm;
  final String? jurisdInstNm;
  final String? locplcLoc;
  final double? wgs84Lat;
  final double? wgs84Logt;

  BusStation({
    this.sigunNm,
    this.sigunCd,
    this.stationNmInfo,
    this.engStationNmInfo,
    this.stationId,
    this.stationManageNo,
    this.stationDivNm,
    this.jurisdInstNm,
    this.locplcLoc,
    this.wgs84Lat,
    this.wgs84Logt,
  });

  factory BusStation.fromJson(Map<String, dynamic> json) {
    return BusStation(
      sigunNm: json['SIGUN_NM'] as String?,
      sigunCd: json['SIGUN_CD'] as String?,
      stationNmInfo: json['STATION_NM_INFO'] as String?,
      engStationNmInfo: json['ENG_STATION_NM_INFO'] as String?,
      stationId: json['STATION_ID'] as String?,
      stationManageNo: json['STATION_MANAGE_NO'] as String?,
      stationDivNm: json['STATION_DIV_NM'] as String?,
      jurisdInstNm: json['JURISD_INST_NM'] as String?,
      locplcLoc: json['LOCPLC_LOC'] as String?,
      wgs84Lat: _parseDouble(json['WGS84_LAT']),
      wgs84Logt: _parseDouble(json['WGS84_LOGT']),
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class BusArrivalResponse {
  final String? resultCode;
  final String? resultMsg;
  final List<BusArrival>? busArrivalList;

  BusArrivalResponse({
    this.resultCode,
    this.resultMsg,
    this.busArrivalList,
  });

  factory BusArrivalResponse.fromJson(Map<String, dynamic> json) {
    return BusArrivalResponse(
      resultCode: json['resultCode'] as String?,
      resultMsg: json['resultMsg'] as String?,
      busArrivalList: (json['busArrivalList'] as List<dynamic>?)
          ?.map((e) => BusArrival.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BusArrival {
  final String? busNumber;
  final int? arrivalTime1; // 예상 도착 시간 1 (초)
  final int? arrivalTime2; // 예상 도착 시간 2 (초)
  final String? busType; // 버스 타입

  BusArrival({
    this.busNumber,
    this.arrivalTime1,
    this.arrivalTime2,
    this.busType,
  });

  factory BusArrival.fromJson(Map<String, dynamic> json) {
    return BusArrival(
      busNumber: json['busNumber'] as String? ?? json['BUS_NUMBER'] as String?,
      arrivalTime1:
          json['arrivalTime1'] as int? ?? json['ARRIVAL_TIME1'] as int?,
      arrivalTime2:
          json['arrivalTime2'] as int? ?? json['ARRIVAL_TIME2'] as int?,
      busType: json['busType'] as String? ?? json['BUS_TYPE'] as String?,
    );
  }

  /// 예상 대기 시간 (분)
  int getWaitingTimeMinutes() {
    if (arrivalTime1 != null && arrivalTime1! > 0) {
      return (arrivalTime1! / 60).ceil();
    }
    return 0;
  }
}
