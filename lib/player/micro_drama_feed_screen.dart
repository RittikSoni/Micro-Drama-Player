import 'package:flutter/material.dart';

import 'demo_video_sources.dart';
import 'episode_feed_page.dart';

class MicroDramaFeedScreen extends StatefulWidget {
  const MicroDramaFeedScreen({super.key});

  @override
  State<MicroDramaFeedScreen> createState() => _MicroDramaFeedScreenState();
}

class _MicroDramaFeedScreenState extends State<MicroDramaFeedScreen> {
  final PageController _pageController = PageController();

  int _activeIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          physics: const PageScrollPhysics(parent: ClampingScrollPhysics()),
          allowImplicitScrolling: true,
          onPageChanged: (i) => setState(() => _activeIndex = i),
          itemCount: kDemoVerticalFeedUrls.length,
          itemBuilder: (context, index) => EpisodeFeedPage(
            key: ValueKey(kDemoVerticalFeedUrls[index]),
            videoUrl: kDemoVerticalFeedUrls[index],
            isActive: index == _activeIndex,
          ),
        ),
      ),
    );
  }
}
