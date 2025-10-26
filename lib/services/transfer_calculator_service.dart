// lib/services/transfer_calculator_service.dart

import 'package:logger/logger.dart';
import 'naver_map_service.dart';

class TransferCalculatorService {
  final Logger logger;

  TransferCalculatorService({Logger? logger}) : logger = logger ?? Logger();

  /// 환승 지점과 대기 시간 계산
  /// - startStation: 출발 정류소
  /// - endStation: 도착 정류소
  /// - currentBusInfo: 현재 타고 있는 버스 정보
  /// - nextBusInfo: 다음에 탈 버스 정보
  /// - transferTimeSeconds: 환승 소요 시간 (기본값: 3분)
  Future<TransferCalculation?> calculateTransferWaitingTime({
    required String startStation,
    required String endStation,
    required BusInfo currentBusInfo,
    required BusInfo nextBusInfo,
    int transferTimeSeconds = 180, // 3분
  }) async {
    try {
      // 현재 버스의 도착 시간
      final currentBusArrivalTime = currentBusInfo.arrivalTimeSeconds;

      // 환승 지점 도착 후 이동 시간
      final arrivalAtTransferPoint =
          currentBusArrivalTime + transferTimeSeconds;

      // 다음 버스의 첫 번째 예상 도착 시간
      final nextBusFirstArrival = nextBusInfo.arrivalTimeSeconds;

      // 대기 시간 계산
      int waitingTimeSeconds = 0;
      if (nextBusFirstArrival > arrivalAtTransferPoint) {
        waitingTimeSeconds = nextBusFirstArrival - arrivalAtTransferPoint;
      }

      final waitingTimeMinutes = (waitingTimeSeconds / 60).ceil();

      logger.i(
        'Transfer Calculation: '
        'Current bus arrival: $currentBusArrivalTime, '
        'Transfer time: $transferTimeSeconds, '
        'Arrival at transfer: $arrivalAtTransferPoint, '
        'Next bus arrival: $nextBusFirstArrival, '
        'Waiting time: $waitingTimeSeconds seconds ($waitingTimeMinutes minutes)',
      );

      return TransferCalculation(
        startStationName: startStation,
        endStationName: endStation,
        currentBusNumber: currentBusInfo.busNumber,
        nextBusNumber: nextBusInfo.busNumber,
        currentBusArrivalTimeSeconds: currentBusArrivalTime,
        transferTimeSeconds: transferTimeSeconds,
        arrivalAtTransferPointSeconds: arrivalAtTransferPoint,
        nextBusArrivalTimeSeconds: nextBusFirstArrival,
        waitingTimeSeconds: waitingTimeSeconds,
        waitingTimeMinutes: waitingTimeMinutes,
      );
    } catch (e) {
      logger.e('Exception in calculateTransferWaitingTime: $e');
      return null;
    }
  }

  /// 다중 환승 루트 계산
  /// - legs: 각 버스 구간 정보
  Future<List<TransferCalculation>?> calculateMultipleTransfers({
    required List<TransferLeg> legs,
    int transferTimeSeconds = 180,
  }) async {
    try {
      if (legs.length < 2) {
        logger.w('Not enough legs for transfer calculation');
        return [];
      }

      final transfers = <TransferCalculation>[];
      int cumulativeTimeSeconds = 0;

      for (int i = 0; i < legs.length - 1; i++) {
        final currentLeg = legs[i];
        final nextLeg = legs[i + 1];

        cumulativeTimeSeconds += currentLeg.durationSeconds;
        final arrivalAtTransfer = cumulativeTimeSeconds + transferTimeSeconds;

        // 다음 버스 도착 시간
        final nextBusArrival =
            arrivalAtTransfer + (nextLeg.waitTimeBeforeSeconds ?? 0);

        final waitingTime = nextBusArrival - arrivalAtTransfer;
        final waitingTimeMinutes = (waitingTime / 60).ceil();

        transfers.add(
          TransferCalculation(
            startStationName: currentLeg.endStationName,
            endStationName: nextLeg.startStationName,
            currentBusNumber: currentLeg.busNumber,
            nextBusNumber: nextLeg.busNumber,
            currentBusArrivalTimeSeconds: cumulativeTimeSeconds,
            transferTimeSeconds: transferTimeSeconds,
            arrivalAtTransferPointSeconds: arrivalAtTransfer,
            nextBusArrivalTimeSeconds: nextBusArrival,
            waitingTimeSeconds: waitingTime,
            waitingTimeMinutes: waitingTimeMinutes,
          ),
        );

        cumulativeTimeSeconds = nextBusArrival;
      }

      return transfers;
    } catch (e) {
      logger.e('Exception in calculateMultipleTransfers: $e');
      return null;
    }
  }

  /// 총 소요 시간 계산 (이동 시간 + 환승 대기 시간)
  int calculateTotalTime({
    required int routeTravelTimeSeconds,
    required List<int> transferWaitingTimesSeconds,
  }) {
    int total = routeTravelTimeSeconds;
    for (final waitTime in transferWaitingTimesSeconds) {
      total += waitTime;
    }
    return total;
  }

  /// 총 소요 시간 포매팅
  String formatTotalTime(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    final parts = <String>[];
    if (hours > 0) parts.add('${hours}시간');
    if (minutes > 0) parts.add('${minutes}분');
    if (secs > 0 && hours == 0) parts.add('${secs}초');

    return parts.join(' ');
  }

  /// 현재 시간을 기준으로 버스 도착까지 남은 시간
  String getRelativeArrivalTime(int arrivalTimeSeconds) {
    final now = DateTime.now();
    final arrivalTime = now.add(Duration(seconds: arrivalTimeSeconds));
    final minutes = (arrivalTimeSeconds / 60).ceil();

    return '$minutes분 후 (${arrivalTime.hour}:${arrivalTime.minute.toString().padLeft(2, '0')})';
  }

  /// 환승 가능 여부 판정
  /// - waitingTimeMinutes: 대기 시간 (분)
  /// - maxWaitTimeMinutes: 최대 대기 가능 시간 (분, 기본값: 15분)
  bool isTransferFeasible({
    required int waitingTimeMinutes,
    int maxWaitTimeMinutes = 15,
  }) {
    return waitingTimeMinutes <= maxWaitTimeMinutes;
  }
}

// ======================== 모델 클래스 ========================

class BusInfo {
  final String busNumber;
  final int arrivalTimeSeconds; // 예상 도착 시간 (초)
  final String? busType; // 버스 타입 (일반, 광역 등)
  final int? capacity; // 버스 정원
  final int? currentPassengers; // 현재 탑승객 수

  BusInfo({
    required this.busNumber,
    required this.arrivalTimeSeconds,
    this.busType,
    this.capacity,
    this.currentPassengers,
  });

  String getFormattedArrivalTime() {
    final minutes = (arrivalTimeSeconds / 60).ceil();
    return '$minutes분 후';
  }

  double? getOccupancyRate() {
    if (capacity != null && currentPassengers != null) {
      return currentPassengers! / capacity!;
    }
    return null;
  }
}

class TransferCalculation {
  final String startStationName;
  final String endStationName;
  final String currentBusNumber;
  final String nextBusNumber;
  final int currentBusArrivalTimeSeconds;
  final int transferTimeSeconds;
  final int arrivalAtTransferPointSeconds;
  final int nextBusArrivalTimeSeconds;
  final int waitingTimeSeconds;
  final int waitingTimeMinutes;

  TransferCalculation({
    required this.startStationName,
    required this.endStationName,
    required this.currentBusNumber,
    required this.nextBusNumber,
    required this.currentBusArrivalTimeSeconds,
    required this.transferTimeSeconds,
    required this.arrivalAtTransferPointSeconds,
    required this.nextBusArrivalTimeSeconds,
    required this.waitingTimeSeconds,
    required this.waitingTimeMinutes,
  });

  String getSummary() {
    return '$startStationName 에서 $currentBusNumber (${_formatTime(currentBusArrivalTimeSeconds)} 도착)에서 하차\n'
        '→ $transferTimeSeconds초 이동\n'
        '→ $endStationName 에서 $waitingTimeMinutes분 대기\n'
        '→ $nextBusNumber (${_formatTime(nextBusArrivalTimeSeconds)} 도착) 승차';
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  String getQualityIndicator() {
    if (waitingTimeMinutes <= 2) return '★★★★★ 최고 (거의 기다리지 않음)';
    if (waitingTimeMinutes <= 5) return '★★★★☆ 좋음';
    if (waitingTimeMinutes <= 10) return '★★★☆☆ 보통';
    if (waitingTimeMinutes <= 15) return '★★☆☆☆ 나쁨';
    return '★☆☆☆☆ 매우 나쁨 (오래 기다려야 함)';
  }
}

class TransferLeg {
  final String busNumber;
  final String startStationName;
  final String endStationName;
  final int durationSeconds; // 버스 탑승 시간
  final int? waitTimeBeforeSeconds; // 이 버스를 타기 위한 대기 시간

  TransferLeg({
    required this.busNumber,
    required this.startStationName,
    required this.endStationName,
    required this.durationSeconds,
    this.waitTimeBeforeSeconds,
  });

  String getFormattedDuration() {
    final minutes = (durationSeconds / 60).ceil();
    return '$minutes분';
  }
}

/// 환승 경로 분석 결과
class RouteAnalysis {
  final List<TransferCalculation> transfers;
  final int totalTravelTimeSeconds;
  final int totalWaitingTimeSeconds;
  final int totalTimeSeconds;
  final double averageWaitingTimeMinutes;
  final int maxWaitingTimeMinutes;
  final bool isReasonable; // 합리적인 환승인지 판정 (최대 대기 15분 이하)

  RouteAnalysis({
    required this.transfers,
    required this.totalTravelTimeSeconds,
    required this.totalWaitingTimeSeconds,
    required this.totalTimeSeconds,
    required this.averageWaitingTimeMinutes,
    required this.maxWaitingTimeMinutes,
    required this.isReasonable,
  });

  factory RouteAnalysis.fromTransfers(List<TransferCalculation> transfers) {
    final totalWaiting = transfers.fold(
      0,
      (sum, transfer) => sum + transfer.waitingTimeSeconds,
    );
    final maxWaiting = transfers.fold(
      0,
      (max, transfer) =>
          transfer.waitingTimeMinutes > max ? transfer.waitingTimeMinutes : max,
    );
    final avgWaiting =
        transfers.isNotEmpty ? totalWaiting / transfers.length / 60 : 0.0;

    final totalTime =
        transfers.isNotEmpty ? transfers.last.nextBusArrivalTimeSeconds : 0;

    return RouteAnalysis(
      transfers: transfers,
      totalTravelTimeSeconds: totalTime,
      totalWaitingTimeSeconds: totalWaiting,
      totalTimeSeconds: totalTime,
      averageWaitingTimeMinutes: avgWaiting,
      maxWaitingTimeMinutes: maxWaiting,
      isReasonable: maxWaiting <= 15,
    );
  }

  String getAnalysisSummary() {
    return '총 소요 시간: ${_formatSeconds(totalTimeSeconds)}\n'
        '이동 시간: ${_formatSeconds(totalTravelTimeSeconds)}\n'
        '대기 시간: ${_formatSeconds(totalWaitingTimeSeconds)}\n'
        '평균 대기: ${averageWaitingTimeMinutes.toStringAsFixed(1)}분\n'
        '최대 대기: $maxWaitingTimeMinutes분\n'
        '환승 횟수: ${transfers.length}회\n'
        '평가: ${isReasonable ? '✓ 합리적' : '✗ 대기 시간이 김'}';
  }

  String _formatSeconds(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '$hours시간 $minutes분';
    }
    return '$minutes분';
  }
}
