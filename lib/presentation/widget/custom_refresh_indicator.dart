import 'package:flutter/material.dart';
import 'package:icoc/presentation/widget/loading.dart';

//to refresh when loading stack
class CustomRefreshIndicator extends StatefulWidget {
  final Function onRefresh;
  const CustomRefreshIndicator(
      {super.key, required this.onRefresh, this.child});
  final Widget? child;

  @override
  State<CustomRefreshIndicator> createState() => _CustomRefreshIndicatorState();
}

class _CustomRefreshIndicatorState extends State<CustomRefreshIndicator> {
  double opacity = 1;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragDown: (details) {
        if (mounted) {
          setState(() {
            opacity = 0;
          });
        }
      },
      child: Container(
        height: MediaQuery.of(context).size.height,
        child: RefreshIndicator.adaptive(
          child: ListView(
            children: [
              Opacity(opacity: opacity, child: const Loading()),
              widget.child ?? const SizedBox(),
            ],
          ),
          onRefresh: () async {
            Future.delayed(const Duration(milliseconds: 500)).then((value) {
              if (mounted) {
                setState(() {
                  opacity = 1;
                });
              }
            });
            return await widget.onRefresh();
          },
        ),
      ),
    );
  }
}
