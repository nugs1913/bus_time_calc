// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:logger/logger.dart';
import 'services/gyeonggi_bus_service.dart';
import 'services/naver_map_service.dart';
import 'services/transfer_calculator_service.dart';
import 'providers/route_provider.dart';
import 'screens/home_screen.dart';

void main() {
  // 로거 초기화
  final logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  logger.i('앱 시작...');

  runApp(
    MultiProvider(
      providers: [
        // 서비스 프로바이더
        Provider<Logger>(create: (_) => logger),
        Provider<GyeonggiBusService>(
          create: (context) => GyeonggiBusService(
            logger: context.read<Logger>(),
          )..apiKey = 'YOUR_GYEONGGI_BUS_API_KEY', // 여기에 API 키 입력
        ),
        Provider<NaverMapService>(
          create: (context) => NaverMapService(
            logger: context.read<Logger>(),
          )
            ..clientId = 'YOUR_NAVER_CLIENT_ID' // 여기에 클라이언트 ID 입력
            ..clientSecret = 'YOUR_NAVER_CLIENT_SECRET', // 여기에 클라이언트 시크릿 입력
        ),
        Provider<TransferCalculatorService>(
          create: (context) => TransferCalculatorService(
            logger: context.read<Logger>(),
          ),
        ),
        // 상태 관리 프로바이더
        ChangeNotifierProvider<RouteProvider>(
          create: (context) => RouteProvider(
            busService: context.read<GyeonggiBusService>(),
            mapService: context.read<NaverMapService>(),
            calculatorService: context.read<TransferCalculatorService>(),
            logger: context.read<Logger>(),
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '경기 버스 환승 계산기',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Colors.blue[600],
        ),
      ),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
