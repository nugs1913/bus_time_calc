// lib/screens/widgets/route_result_widget.dart

import 'package:flutter/material.dart';
import '../../services/naver_map_service.dart';

class RouteResultWidget extends StatelessWidget {
  final RouteResponse route;

  const RouteResultWidget({
    Key? key,
    required this.route,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!route.isSuccess || route.route == null) {
      return Center(
        child: Column(
          children: [
            Icon(Icons.error_outline, color: Colors.red[300], size: 48),
            const SizedBox(height: 16),
            const Text('경로 정보를 불러올 수 없습니다'),
          ],
        ),
      );
    }

    final routeData = route.route!;
    final totalDistance = routeData.getTotalDistance();
    final totalTime = routeData.getTotalTime();
    final formattedTime = routeData.getFormattedTotalTime();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 경로 요약 카드
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '경로 정보',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.schedule,
                        title: '소요 시간',
                        value: formattedTime,
                      ),
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.straighten,
                        title: '거리',
                        value: _formatDistance(totalDistance),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 경로 상세 정보
        if (routeData.paths != null && routeData.paths!.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '경로 상세',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: routeData.paths!.length,
                itemBuilder: (context, index) {
                  final path = routeData.paths![index];
                  return _buildPathCard(index, path);
                },
              ),
            ],
          )
        else
          const Center(
            child: Text('경로 상세 정보가 없습니다'),
          ),

        const SizedBox(height: 16),

        // 환승 정보 섹션
        Card(
          elevation: 1,
          color: Colors.amber[50],
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.amber[700]),
                    const SizedBox(width: 8),
                    const Text(
                      '환승 안내',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  '상세 경로에서 환승 지점을 확인하고,\n'
                  '각 정류소의 버스 도착 정보를 조회하여\n'
                  '대기 시간을 계산할 수 있습니다.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue, size: 28),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildPathCard(int index, RoutePathData path) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.blue[600],
                  foregroundColor: Colors.white,
                  child: Text('${index + 1}'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '경로 ${index + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '거리: ${_formatDistance(path.distance ?? 0)} | '
                        '시간: ${_formatDuration(path.duration ?? 0)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (path.guides != null && path.guides!.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '경로점: ${path.guides!.length}개',
                  style: TextStyle(fontSize: 11, color: Colors.blue[700]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDistance(int meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)}km';
    }
    return '${meters}m';
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds / 60).ceil();
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return '$hours시간 $mins분';
    }
    return '$minutes분';
  }
}
