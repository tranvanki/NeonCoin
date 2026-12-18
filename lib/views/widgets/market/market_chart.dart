import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:hhmmobile/views/widgets/sparkline.dart';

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
  const MarketChart({super.key});

  @override
  _MarketChartState createState() => _MarketChartState();
}

class _MarketChartState extends State<MarketChart> {
  @override
  Widget build(BuildContext context) {
    return Container();
  }
}

//
class _LineChart extends StatelessWidget {
  const _LineChart({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: LineChart(LineChartData()),
    );
  }
}

///unfollow a channel
///Future <void> unFollow() async{
/////Buoc 1: Goi API va doi ket qua}
