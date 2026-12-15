import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class PortalSkeleton extends StatefulWidget {
  const PortalSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 18,
    this.borderRadius = AppRadius.sm,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<PortalSkeleton> createState() => _PortalSkeletonState();
}

class _PortalSkeletonState extends State<PortalSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(widget.borderRadius),
    );

    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: MediaQuery.disableAnimationsOf(context)
            ? Container(
                width: widget.width,
                height: widget.height,
                decoration: shape,
              )
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final offset = -1.5 + 3 * _controller.value;
                  return ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment(offset, 0),
                      end: Alignment(offset + 1, 0),
                      colors: [
                        scheme.surfaceContainerHighest,
                        scheme.surface,
                        scheme.surfaceContainerHighest,
                      ],
                    ).createShader(bounds),
                    child: child,
                  );
                },
                child: Container(
                  width: widget.width,
                  height: widget.height,
                  decoration: shape,
                ),
              ),
      ),
    );
  }
}
