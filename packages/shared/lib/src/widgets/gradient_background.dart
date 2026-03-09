import 'dart:ui';
import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Base dark background
        Container(
          color: const Color(0xFF111827), // Darker Grey/Black
        ),
        
        // Blobs
        Positioned(
          top: -100,
          left: -50,
          child: _buildBlob(Colors.purpleAccent.withOpacity(0.4)),
        ),
        Positioned(
          top: 100,
          right: -100,
          child: _buildBlob(Colors.blueAccent.withOpacity(0.4)),
        ),
        Positioned(
          bottom: -100,
          left: 50,
          child: _buildBlob(Colors.pinkAccent.withOpacity(0.3)),
        ),

        // Blur Mesh
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
            child: Container(color: Colors.transparent),
          ),
        ),

        // Content
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _buildBlob(Color color) {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: color,
            blurRadius: 100,
            spreadRadius: 50,
          ),
        ],
      ),
    );
  }
}
