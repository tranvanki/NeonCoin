import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hhmmobile/app/di/service_locator.dart';
import 'package:hhmmobile/core/network/api_client.dart';
import 'package:hhmmobile/data/model/crypto/market_price_point.dart';
import 'package:hhmmobile/data/repository/market_repository.dart';

class KlinePoint {
  KlinePoint({
    required this.openTime,
    required this.open,
    required this.close,
    required this.volume,
  });
  final int openTime;
  final double open;
  final double close;
  final double volume;
}

class MarketChart extends StatefulWidget {
  const MarketChart({super.key, required this.coinId});

  final String coinId;

  @override
  State<MarketChart> createState() => _MarketChartState();
}

class _MarketChartState extends State<MarketChart> {
  ApiCancelToken? _cancelToken;
  List<MarketPricePoint> _points = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadChart();
  }

  @override
  void didUpdateWidget(covariant MarketChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coinId != widget.coinId) {
      _loadChart();
    }
  }

  Future<void> _loadChart() async {
    _cancelToken?.cancel();
    final cancelToken = ApiCancelToken();
    _cancelToken = cancelToken;

    setState(() {
      _loading = true;
      _error = null;
      _points = const [];
    });

    final result = await sl<MarketRepository>().getMarketChart(
      widget.coinId,
      cancelToken: cancelToken,
    );
    if (!mounted || cancelToken.isCancelled) return;

    setState(() {
      _loading = false;
      final points = result.dataOrNull;
      if (points != null) {
        _points = points;
      } else {
        _error = result.failureOrNull?.message ?? 'Không tải được biểu đồ.';
      }
    });
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const chartHeight = 220.0;
    if (_loading) {
      return const SizedBox(
        height: chartHeight,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final error = _error;
    if (error != null) {
      return SizedBox(
        height: chartHeight,
        child: Center(child: Text(error, textAlign: TextAlign.center)),
      );
    }

    if (_points.length < 2) {
      return const SizedBox(
        height: chartHeight,
        child: Center(child: Text('Chưa có đủ dữ liệu biểu đồ.')),
      );
    }

    final prices = _points.map((point) => point.price).toList();
    final minPrice = prices.reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.reduce((a, b) => a > b ? a : b);
    final priceRange = maxPrice - minPrice;
    final padding =
        priceRange == 0 ? minPrice.abs() * 0.05 + 1e-8 : priceRange * 0.1;
    final spots = [
      for (var index = 0; index < prices.length; index++)
        FlSpot(index.toDouble(), prices[index]),
    ];
    final color = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Biến động 7 ngày', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 12),
        SizedBox(
          height: chartHeight,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (spots.length - 1).toDouble(),
              minY: minPrice - padding,
              maxY: maxPrice + padding,
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: color,
                  barWidth: 2,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: color.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
