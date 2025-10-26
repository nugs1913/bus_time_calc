// lib/providers/route_provider.dart

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import '../services/gyeonggi_bus_service.dart';
import '../services/naver_map_service.dart';
import '../services/transfer_calculator_service.dart';

class RouteProvider extends ChangeNotifier {
  final GyeonggiBusService busService;
  final NaverMapService mapService;
  final TransferCalculatorService calculatorService;
  final Logger logger;

  // 상태 변수
  List<BusStation>? stations;
  List<BusArrival>? busArrivals;
  RouteResponse? currentRoute;
  List<TransferCalculation>? transfers;

  bool isLoading = false;
  String? errorMessage;

  // 사용자 입력
  String? selectedStartStationId;
  String? selectedEndStationId;
  BusStation? selectedStartStation;
  BusStation? selectedEndStation;

  RouteProvider({
    required this.busService,
    required this.mapService,
    required this.calculatorService,
    required this.logger,
  });

  /// 시군명으로 정류소 검색
  Future<void> searchStations(String sigunName) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await busService.getBusStations(sigunNm: sigunName);

      if (response.code == '000') {
        // 정상 처리
        stations = response.busStationList ?? [];
        logger.i('정류소 검색 완료: ${stations?.length}개');
      } else {
        errorMessage = response.message ?? '정류소 검색 실패';
        logger.w('API Error: ${response.code} - ${response.message}');
      }
    } catch (e) {
      errorMessage = '정류소 검색 중 오류: $e';
      logger.e('Exception in searchStations: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// 좌표 기반 가까운 정류소 검색
  Future<void> searchNearestStations({
    required double latitude,
    required double longitude,
    int radiusM = 500,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      stations = await busService.getNearestStations(
        latitude: latitude,
        longitude: longitude,
        radiusM: radiusM,
      );
      logger.i('가까운 정류소 검색 완료: ${stations?.length}개');
    } catch (e) {
      errorMessage = '가까운 정류소 검색 중 오류: $e';
      logger.e('Exception in searchNearestStations: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// 정류소 선택 (출발지)
  void selectStartStation(BusStation station) {
    selectedStartStation = station;
    selectedStartStationId = station.stationId;
    logger.i('출발역 선택: ${station.stationNmInfo} (${station.stationId})');
    notifyListeners();
  }

  /// 정류소 선택 (도착지)
  void selectEndStation(BusStation station) {
    selectedEndStation = station;
    selectedEndStationId = station.stationId;
    logger.i('도착역 선택: ${station.stationNmInfo} (${station.stationId})');
    notifyListeners();
  }

  /// 선택된 정류소에서 버스 도착 정보 조회
  Future<void> getBusArrivalInfo(String stationId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await busService.getBusArrival(stationId: stationId);

      if (response.resultCode == '0') {
        // 정상 처리
        busArrivals = response.busArrivalList ?? [];
        logger.i('버스 도착 정보 조회 완료: ${busArrivals?.length}대');
      } else {
        errorMessage = response.resultMsg ?? '버스 정보 조회 실패';
        logger.w(
            'Bus Arrival Error: ${response.resultCode} - ${response.resultMsg}');
      }
    } catch (e) {
      errorMessage = '버스 정보 조회 중 오류: $e';
      logger.e('Exception in getBusArrivalInfo: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// 경로 계산 및 환승 정보 생성
  Future<void> calculateRoute() async {
    if (selectedStartStation == null || selectedEndStation == null) {
      errorMessage = '출발지와 도착지를 선택해주세요';
      notifyListeners();
      return;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final startLat = selectedStartStation!.wgs84Lat ?? 0;
      final startLng = selectedStartStation!.wgs84Logt ?? 0;
      final endLat = selectedEndStation!.wgs84Lat ?? 0;
      final endLng = selectedEndStation!.wgs84Logt ?? 0;

      // 네이버 지도에서 경로 검색
      currentRoute = await mapService.getRoute(
        startX: startLng,
        startY: startLat,
        goalX: endLng,
        goalY: endLat,
      );

      if (currentRoute?.isSuccess ?? false) {
        logger.i('경로 계산 완료');
        // 추후 환승 정보 처리
      } else {
        errorMessage = '경로 계산 실패';
      }
    } catch (e) {
      errorMessage = '경로 계산 중 오류: $e';
      logger.e('Exception in calculateRoute: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// 환승 대기 시간 계산
  Future<void> calculateTransferWaitingTime(
    String startStation,
    String endStation,
    BusInfo currentBus,
    BusInfo nextBus,
  ) async {
    try {
      final transfer = await calculatorService.calculateTransferWaitingTime(
        startStation: startStation,
        endStation: endStation,
        currentBusInfo: currentBus,
        nextBusInfo: nextBus,
      );

      if (transfer != null) {
        transfers = [transfer];
        logger.i('환승 대기 시간 계산 완료: ${transfer.waitingTimeMinutes}분');
      }
    } catch (e) {
      errorMessage = '환승 계산 중 오류: $e';
      logger.e('Exception in calculateTransferWaitingTime: $e');
    } finally {
      notifyListeners();
    }
  }

  /// 네이버 지도 URL 생성
  String? getNaverMapUrl() {
    if (selectedStartStation == null || selectedEndStation == null) {
      return null;
    }

    final startLat = selectedStartStation!.wgs84Lat ?? 0;
    final startLng = selectedStartStation!.wgs84Logt ?? 0;
    final endLat = selectedEndStation!.wgs84Lat ?? 0;
    final endLng = selectedEndStation!.wgs84Logt ?? 0;

    return mapService.generateNaverMapUrl(
      startX: startLng,
      startY: startLat,
      goalX: endLng,
      goalY: endLat,
      startName: selectedStartStation?.stationNmInfo,
      goalName: selectedEndStation?.stationNmInfo,
    );
  }

  /// 초기화
  void reset() {
    stations = null;
    busArrivals = null;
    currentRoute = null;
    transfers = null;
    selectedStartStationId = null;
    selectedEndStationId = null;
    selectedStartStation = null;
    selectedEndStation = null;
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }
}
