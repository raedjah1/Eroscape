import 'package:flutter/material.dart';
import 'dart:async';

class HomeHashtagButton extends StatefulWidget {
  final String hashtag;
  final VoidCallback onPressed;
  final Function(String)? onDelete;
  final bool isSelected;
  final double paddingVertical;
  final double paddingHorizontal;
  final double borderRadius;
  final double shadowBlurRadius;
  final double shadowSpreadRadius;
  final Offset shadowOffset;
  final bool enableDelete;
  final bool forceDisableDelete;

  const HomeHashtagButton({
    super.key,
    required this.hashtag,
    required this.onPressed,
    this.onDelete,
    this.isSelected = false,
    this.paddingVertical = 6.0,
    this.paddingHorizontal = 12.0,
    this.borderRadius = 20.0,
    this.shadowBlurRadius = 0.2,
    this.shadowSpreadRadius = 0.2,
    this.shadowOffset = const Offset(0, 0),
    this.enableDelete = true,
    this.forceDisableDelete = false,
  });

  @override
  State<HomeHashtagButton> createState() => _HomeHashtagButtonState();
}

class _HomeHashtagButtonState extends State<HomeHashtagButton> with TickerProviderStateMixin {
  bool _showDeleteButton = false;
  late AnimationController _wiggleController;
  late Animation<double> _wiggleAnimation;

  // Tooltip controller and timer
  OverlayEntry? _tooltipOverlay;
  Timer? _tooltipTimer;

  @override
  void initState() {
    super.initState();
    // Create a continuously looping wiggle controller with proper timing
    _wiggleController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    // Create a wiggle animation that resembles iPhone's delete mode
    // Using a sine curve for smoother back and forth motion
    _wiggleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 0.06),
        weight: 25.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.06, end: -0.06),
        weight: 50.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -0.06, end: 0.0),
        weight: 25.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _wiggleController,
        // Use easeInOut for smoother motion at the extremes
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _wiggleController.dispose();
    _hideTooltip();
    _tooltipTimer?.cancel();
    super.dispose();
  }

  bool get _canDelete {
    return widget.enableDelete && 
           widget.onDelete != null && 
           !widget.forceDisableDelete;
  }

  void _toggleDeleteMode() {
    if (!_canDelete) {
      if (widget.forceDisableDelete) {
        _showMinimumInterestsTooltip();
      }
      return;
    }
    
    setState(() {
      _showDeleteButton = !_showDeleteButton;
      if (_showDeleteButton) {
        // For continuous wiggling, repeat the animation
        _wiggleController.repeat();
      } else {
        _wiggleController.stop();
        _wiggleController.reset();
      }
    });
  }

  void _showMinimumInterestsTooltip() {
    // Remove any existing tooltip
    _hideTooltip();
    
    // Get the RenderBox of the current widget
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    
    // Create a new tooltip overlay
    _tooltipOverlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: position.dy - 40, // Position above the button
          left: position.dx,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 2,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Text(
                'Minimum 4 interests required',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      },
    );
    
    // Add the overlay to the Overlay
    Overlay.of(context).insert(_tooltipOverlay!);
    
    // Auto-dismiss after 2 seconds
    _tooltipTimer = Timer(const Duration(seconds: 2), _hideTooltip);
  }
  
  void _hideTooltip() {
    _tooltipOverlay?.remove();
    _tooltipOverlay = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor =
        widget.isSelected ? theme.colorScheme.primary : theme.colorScheme.surface;
    final textColor =
        widget.isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: _showDeleteButton ? null : widget.onPressed,
      onLongPress: _toggleDeleteMode,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The main hashtag button with wiggle animation
          AnimatedBuilder(
            animation: _wiggleAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _showDeleteButton ? _wiggleAnimation.value : 0,
                child: child,
              );
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: widget.paddingHorizontal,
                vertical: widget.paddingVertical,
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(
                  color: theme.colorScheme.primary.withOpacity(0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.2),
                    spreadRadius: widget.shadowSpreadRadius,
                    blurRadius: widget.shadowBlurRadius,
                    offset: widget.shadowOffset,
                  ),
                ],
              ),
              child: Text(
                '#${widget.hashtag}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          
          // Delete button that appears when long-pressed
          if (_showDeleteButton && _canDelete)
            Positioned(
              top: -10,
              right: -10,
              child: GestureDetector(
                onTap: () {
                  widget.onDelete?.call(widget.hashtag);
                  setState(() {
                    _showDeleteButton = false;
                    _wiggleController.stop();
                    _wiggleController.reset();
                  });
                },
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colorScheme.surface,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 2,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.close,
                      size: 14,
                      color: theme.colorScheme.onError,
                    ),
                  ),
                ),
              ),
            ),
            
          // Cancel button to exit delete mode
          if (_showDeleteButton)
            Positioned(
              bottom: -widget.paddingVertical * 4,
              right: 0,
              left: 0,
              child: GestureDetector(
                onTap: _toggleDeleteMode,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 1,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
