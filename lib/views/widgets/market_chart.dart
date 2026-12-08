import 'package:flutter/material.dart';
import 'package:hhmmobile/views/widgets/sparkline.dart';

class MarketChart extends StatelessWidget {
  const MarketChart({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
        child: Sparkline(
          prices: [],
        ));
  }
}

//
class _LineChart extends StatelessWidget {
  const _LineChart({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container();
  }
}
