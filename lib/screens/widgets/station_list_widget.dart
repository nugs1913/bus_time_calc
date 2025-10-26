// lib/screens/widgets/station_list_widget.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/route_provider.dart';
import '../../services/gyeonggi_bus_service.dart';

class StationListWidget extends StatelessWidget {
  final List<BusStation> stations;

  const StationListWidget({
    Key? key,
    required this.stations,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '정류소 목록 (${stations.length}개)',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stations.length,
          itemBuilder: (context, index) {
            final station = stations[index];
            return _buildStationCard(context, station);
          },
        ),
      ],
    );
  }

  Widget _buildStationCard(BuildContext context, BusStation station) {
    return Consumer<RouteProvider>(
      builder: (context, provider, _) {
        final isStartSelected =
            provider.selectedStartStationId == station.stationId;
        final isEndSelected =
            provider.selectedEndStationId == station.stationId;

        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            onTap: () => _showStationOptions(context, station, provider),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 정류소명
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          station.stationNmInfo ?? '-',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isStartSelected)
                        Chip(
                          label:
                              const Text('출발역', style: TextStyle(fontSize: 10)),
                          backgroundColor: Colors.blue[100],
                        ),
                      if (isEndSelected)
                        Chip(
                          label:
                              const Text('도착역', style: TextStyle(fontSize: 10)),
                          backgroundColor: Colors.red[100],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // 위치 정보
                  if (station.locplcLoc != null)
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            station.locplcLoc ?? '-',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),

                  // 좌표 정보
                  Row(
                    children: [
                      Text(
                        '위도: ${station.wgs84Lat?.toStringAsFixed(4) ?? '-'}',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '경도: ${station.wgs84Logt?.toStringAsFixed(4) ?? '-'}',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // 선택 버튼
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            provider.selectStartStation(station);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('출발역: ${station.stationNmInfo}'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('출발역'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isStartSelected
                                ? Colors.blue[50]
                                : Colors.transparent,
                            foregroundColor: Colors.blue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            provider.selectEndStation(station);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('도착역: ${station.stationNmInfo}'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('도착역'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isEndSelected
                                ? Colors.red[50]
                                : Colors.transparent,
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showStationOptions(
    BuildContext context,
    BusStation station,
    RouteProvider provider,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                station.stationNmInfo ?? '-',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.location_on),
                title: const Text('출발역으로 선택'),
                onTap: () {
                  provider.selectStartStation(station);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('도착역으로 선택'),
                onTap: () {
                  provider.selectEndStation(station);
                  Navigator.pop(context);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.directions_bus),
                title: const Text('버스 도착 정보'),
                onTap: () async {
                  Navigator.pop(context);
                  if (station.stationId != null) {
                    await provider.getBusArrivalInfo(station.stationId!);
                    if (context.mounted) {
                      _showBusArrivalDialog(context, provider);
                    }
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showBusArrivalDialog(BuildContext context, RouteProvider provider) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('버스 도착 정보'),
          content: SizedBox(
            width: double.maxFinite,
            child:
                provider.busArrivals != null && provider.busArrivals!.isNotEmpty
                    ? ListView.builder(
                        shrinkWrap: true,
                        itemCount: provider.busArrivals!.length,
                        itemBuilder: (context, index) {
                          final bus = provider.busArrivals![index];
                          return ListTile(
                            title: Text(bus.busNumber ?? '-'),
                            subtitle: Text(
                              '${bus.getWaitingTimeMinutes()}분 후 도착',
                            ),
                            trailing: Text(bus.busType ?? '-'),
                          );
                        },
                      )
                    : const Center(
                        child: Text('도착 예정 버스가 없습니다'),
                      ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('닫기'),
            ),
          ],
        );
      },
    );
  }
}
