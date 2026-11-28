import 'package:flutter/material.dart';

class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final double velocity; // pixels per second
  final double blankSpace;

  const MarqueeText({
    super.key,
    required this.text,
    this.style,
    this.velocity = 35.0,
    this.blankSpace = 40.0,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  late final ScrollController _scrollController;
  bool _isScrolling = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScrolling());
  }

  void _startScrolling() async {
    if (_isScrolling) return;
    _isScrolling = true;

    while (mounted) {
      if (!_scrollController.hasClients) {
        await Future.delayed(const Duration(milliseconds: 200));
        continue;
      }
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent > 0) {
        final duration = Duration(
          milliseconds: (maxExtent / widget.velocity * 1000).toInt().clamp(1000, 30000),
        );
        if (!_scrollController.hasClients || !mounted) break;
        await _scrollController.animateTo(
          maxExtent,
          duration: duration,
          curve: Curves.linear,
        );
        await Future.delayed(const Duration(milliseconds: 1500));
        if (!_scrollController.hasClients || !mounted) break;
        _scrollController.jumpTo(0);
        await Future.delayed(const Duration(milliseconds: 800));
      } else {
        await Future.delayed(const Duration(seconds: 1));
      }
    }
  }

  @override
  void dispose() {
    _isScrolling = false;
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.only(right: widget.blankSpace),
        child: Text(widget.text, style: widget.style),
      ),
    );
  }
}
