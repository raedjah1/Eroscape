import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';

class SubscriptionPriceBottomSheet extends StatefulWidget {
  final double minPrice;
  final double maxPrice;
  final Function(double) onConfirmPrice;

  const SubscriptionPriceBottomSheet({
    super.key,
    required this.minPrice,
    required this.maxPrice,
    required this.onConfirmPrice,
  });

  @override
  _SubscriptionPriceBottomSheetState createState() =>
      _SubscriptionPriceBottomSheetState();
}

class _SubscriptionPriceBottomSheetState
    extends State<SubscriptionPriceBottomSheet> {
  late double _currentPrice;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentPrice = _roundTo99Cents((widget.minPrice + widget.maxPrice) / 2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 24),
          _buildDescription(theme),
          const SizedBox(height: 32),
          _buildSliderWithTooltip(theme),
          const SizedBox(height: 16),
          _buildPriceRange(theme),
          const SizedBox(height: 40),
          _buildConfirmButton(theme),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withOpacity(0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            'Set Your Premium Price',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 24,
          child: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _buildDescription(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            height: 1.5,
            fontFamily: AppFonts.gilroyMedium,
          ),
          children: [
            const TextSpan(text: 'Premium subscribers will get '),
            TextSpan(
              text: 'unlimited access ',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const TextSpan(
                text:
                    'to all your content including Visions, Live Streams and Events.\n'),
            TextSpan(
              text: 'Billed monthly',
              style: TextStyle(
                fontFamily: AppFonts.gilroyBold,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _roundTo99Cents(double value) {
    return (value.round() - 0.01).clamp(widget.minPrice, widget.maxPrice);
  }

  Widget _buildSliderWithTooltip(ThemeData theme) {
    return Column(
      children: [
        _buildPriceTooltip(theme),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: theme.colorScheme.primary,
            inactiveTrackColor: theme.colorScheme.onSurface.withOpacity(0.1),
            thumbColor: theme.colorScheme.primary,
            overlayColor: theme.colorScheme.primary.withOpacity(0.2),
            trackHeight: 6,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 12,
              elevation: 4,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
          ),
          child: Slider(
            min: widget.minPrice,
            max: widget.maxPrice,
            value: _currentPrice,
            divisions: ((widget.maxPrice - widget.minPrice) / 1).round(),
            onChanged: (value) {
              setState(() {
                _currentPrice = _roundTo99Cents(value);
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPriceTooltip(ThemeData theme) {
    return Container(
      height: 60,
      alignment: Alignment(
          ((_currentPrice - widget.minPrice) /
                      (widget.maxPrice - widget.minPrice)) *
                  2 -
              1,
          0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              '\$${_currentPrice.toStringAsFixed(2)}',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
          ),
          CustomPaint(
            size: const Size(16, 8),
            painter: ArrowPainter(color: theme.colorScheme.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRange(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '\$${widget.minPrice.toStringAsFixed(2)}',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: AppFonts.gilroyBold,
          ),
        ),
        Text(
          '\$${widget.maxPrice.toStringAsFixed(2)}',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: AppFonts.gilroyBold,
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmButton(ThemeData theme) {
    return ElevatedButton(
      onPressed: _isLoading
          ? null
          : () async {
              setState(() => _isLoading = true);
              await widget.onConfirmPrice(_currentPrice);
              setState(() => _isLoading = false);
              if (mounted) Navigator.of(context).pop();
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 0,
      ),
      child: _isLoading
          ? SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor:
                    AlwaysStoppedAnimation<Color>(theme.colorScheme.onPrimary),
              ),
            )
          : Text(
              'Confirm Price',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
    );
  }
}

class ArrowPainter extends CustomPainter {
  final Color color;

  ArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
