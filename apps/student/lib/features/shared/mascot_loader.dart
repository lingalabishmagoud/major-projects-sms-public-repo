import 'package:flutter/material.dart';

class MascotLoader extends StatefulWidget {
  final Widget child;
  final VoidCallback onFinish;

  const MascotLoader({super.key, required this.child, required this.onFinish});

  @override
  State<MascotLoader> createState() => _MascotLoaderState();
}

class _MascotLoaderState extends State<MascotLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.5).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.6, curve: Curves.elasticOut)),
    );

    _rotateAnimation = Tween<double>(begin: 0.0, end: 2.0 * 3.14159).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.8, curve: Curves.easeInOut)),
    );

    _controller.forward().then((_) {
       widget.onFinish();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        widget.child,
        // Overlay
        Container(
          color: Colors.black54, // Dim background
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Transform.rotate(
                    angle: _rotateAnimation.value,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Colors.cyanAccent, Colors.purpleAccent],
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.cyanAccent, blurRadius: 20, spreadRadius: 5),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.rocket_launch, size: 50, color: Colors.white),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// A helper to easily wrap navigation
void navigateWithMascot(BuildContext context, Widget targetPage) {
  // Simple hack: Show dialog then navigate
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 800),
        onEnd: () {
          Navigator.pop(context); // Close dialog
          Navigator.push(context, MaterialPageRoute(builder: (c) => targetPage));
        },
        builder: (context, value, child) {
          return Transform.scale(
            scale: value,
            child: Transform.rotate(
              angle: value * 6.28,
              child: Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                   shape: BoxShape.circle,
                   gradient: LinearGradient(colors: [Colors.cyan, Colors.purple]),
                   boxShadow: [BoxShadow(color: Colors.cyan, blurRadius: 20)],
                ),
                child: const Icon(Icons.rocket, color: Colors.white, size: 50),
              ),
            ),
          );
        },
      ),
    ),
  );
}
