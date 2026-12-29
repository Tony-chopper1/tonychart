import 'package:flutter/material.dart';
import 'package:tonychart/ui/core/glass_surface.dart';

/// Soft pastel mesh canvas matching the liquid-glass reference aesthetic.
class ChatWallpaper extends StatelessWidget {
  const ChatWallpaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ChatMeshCanvas(child: child);
}
