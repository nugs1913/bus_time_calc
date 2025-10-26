// lib/screens/widgets/search_widget.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/route_provider.dart';

class SearchWidget extends StatefulWidget {
  const SearchWidget({Key? key}) : super(key: key);

  @override
  State<SearchWidget> createState() => _SearchWidgetState();
}

class _SearchWidgetState extends State<SearchWidget> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _gyeonggiCities = [
    '수원시',
    '성남시',
    '안양시',
    '부천시',
    '광명시',
    '평택시',
    '동두천시',
    '안산시',
    '고양시',
    '과천시',
    '구리시',
    '남양주시',
    '오산시',
    '시흥시',
    '군포시',
    '의왕시',
    '하남시',
    '여주시',
    '이천시',
    '용인시',
    '파주시',
    '김포시',
    '양주시',
    '포천시',
    '가평군',
    '연천군',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 검색 입력 필드
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: '시 또는 지역명 입력 (예: 수원시, 성남시)',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onChanged: (value) => setState(() {}),
          onSubmitted: (value) {
            if (value.isNotEmpty) {
              context.read<RouteProvider>().searchStations(value);
            }
          },
        ),
        const SizedBox(height: 12),

        // 검색 버튼
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _searchController.text.isNotEmpty
                ? () => context
                    .read<RouteProvider>()
                    .searchStations(_searchController.text)
                : null,
            icon: const Icon(Icons.search),
            label: const Text('검색'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 주요 도시 빠른 선택
        const Text(
          '주요 도시',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _gyeonggiCities.take(8).map((city) {
            return ActionChip(
              label: Text(city),
              onPressed: () {
                _searchController.text = city;
                context.read<RouteProvider>().searchStations(city);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
