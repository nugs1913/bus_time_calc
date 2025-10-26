// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/route_provider.dart';
import 'widgets/search_widget.dart';
import 'widgets/station_list_widget.dart';
import 'widgets/route_result_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('경기 버스 환승 계산기'),
        elevation: 2,
        shadowColor: Colors.black12,
      ),
      body: Consumer<RouteProvider>(
        builder: (context, routeProvider, _) {
          return Column(
            children: [
              // 탭 바
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(icon: Icon(Icons.search), text: '경로 검색'),
                  Tab(icon: Icon(Icons.directions_bus), text: '결과'),
                ],
              ),
              // 탭 내용
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // 검색 탭
                    _buildSearchTab(context, routeProvider),
                    // 결과 탭
                    _buildResultTab(context, routeProvider),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchTab(BuildContext context, RouteProvider provider) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 검색 위젯
            const SearchWidget(),
            const SizedBox(height: 24),

            // 출발역 선택
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_on, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          '출발역',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (provider.selectedStartStation != null)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          provider.selectedStartStation!.stationNmInfo ?? '-',
                          style: const TextStyle(fontSize: 14),
                        ),
                      )
                    else
                      const Text('정류소를 선택해주세요'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 도착역 선택
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_on_outlined, color: Colors.red),
                        SizedBox(width: 8),
                        Text(
                          '도착역',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (provider.selectedEndStation != null)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          provider.selectedEndStation!.stationNmInfo ?? '-',
                          style: const TextStyle(fontSize: 14),
                        ),
                      )
                    else
                      const Text('정류소를 선택해주세요'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 정류소 목록
            if (provider.stations != null && provider.stations!.isNotEmpty)
              StationListWidget(stations: provider.stations ?? [])
            else if (provider.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (provider.errorMessage != null)
              _buildErrorWidget(provider.errorMessage!)
            else
              const Center(
                child: Text('도시 또는 지역을 검색해주세요'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultTab(BuildContext context, RouteProvider provider) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 경로 계산 버튼
            ElevatedButton.icon(
              onPressed: provider.selectedStartStation != null &&
                      provider.selectedEndStation != null
                  ? () => provider.calculateRoute()
                  : null,
              icon: const Icon(Icons.calculate),
              label: const Text('경로 계산'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: Colors.blue[600],
              ),
            ),
            const SizedBox(height: 16),

            // 로딩 상태
            if (provider.isLoading)
              const Center(child: CircularProgressIndicator())
            // 에러 메시지
            else if (provider.errorMessage != null)
              _buildErrorWidget(provider.errorMessage!)
            // 결과 표시
            else if (provider.currentRoute != null)
              RouteResultWidget(route: provider.currentRoute!)
            else
              const Center(
                child: Text('출발지와 도착지를 선택한 후 경로를 계산해주세요'),
              ),

            const SizedBox(height: 24),

            // 네이버 지도 링크
            if (provider.getNaverMapUrl() != null)
              ElevatedButton.icon(
                onPressed: () => _openNaverMap(context, provider),
                icon: const Icon(Icons.map),
                label: const Text('네이버 지도에서 보기'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: Colors.green[600],
                ),
              ),

            const SizedBox(height: 16),

            // 초기화 버튼
            OutlinedButton.icon(
              onPressed: () => provider.reset(),
              icon: const Icon(Icons.refresh),
              label: const Text('초기화'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[50],
        border: Border.all(color: Colors.red[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red[700]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.red[700]),
            ),
          ),
        ],
      ),
    );
  }

  void _openNaverMap(BuildContext context, RouteProvider provider) {
    final url = provider.getNaverMapUrl();
    if (url != null) {
      // URL 런처를 사용하여 네이버 지도 앱 또는 웹 브라우저로 열기
      // import 'package:url_launcher/url_launcher.dart';
      // launchUrl(Uri.parse(url));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('네이버 지도 열기: $url'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
