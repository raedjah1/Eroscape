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
  _SubscriptionPriceBottomSheetState createState() => _SubscriptionPriceBottomSheetState();
}

class _SubscriptionPriceBottomSheetState extends State<SubscriptionPriceBottomSheet> {
  late double _currentPrice;

  @override
  void initState() {
    super.initState();
    _currentPrice = _roundTo99Cents((widget.minPrice + widget.maxPrice) / 2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 16),
          _buildDescription(theme),
          const SizedBox(height: 24),
          _buildSliderWithTooltip(theme),
          const SizedBox(height: 8),
          _buildPriceRange(theme),
          const SizedBox(height: 32),
          _buildConfirmButton(theme),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'PREMIUM SUBSCRIPTION PRICE',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _buildDescription(ThemeData theme) {
    return RichText(
      text: TextSpan(
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontFamily: 'GilroyRegular',
        ),
        children: const [
          TextSpan(text: 'Premium subscribers will have full access to Visions, Live Streams and Events. Subscriptions are priced '),
          TextSpan(
            text: 'per month',
            style: TextStyle(fontFamily: 'GilroyBold'),
          ),
        ],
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
            inactiveTrackColor: theme.colorScheme.onSurface.withOpacity(0.3),
            thumbColor: theme.colorScheme.primary,
            overlayColor: theme.colorScheme.primary.withOpacity(0.3),
            trackHeight: 8,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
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
      height: 50,
      alignment: Alignment(
        ((_currentPrice - widget.minPrice) / (widget.maxPrice - widget.minPrice)) * 2 - 1,
        0
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '\$${_currentPrice.toStringAsFixed(2)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontSize: 18,
                fontFamily: AppFonts.gilroySemiBold,
              ),
            ),
          ),
          CustomPaint(
            size: const Size(15, 15),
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
          'Min: \$${widget.minPrice.toStringAsFixed(2)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: 'GilroyMedium',
          ),
        ),
        Text(
          'Max: \$${widget.maxPrice.toStringAsFixed(2)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: 'GilroyMedium',
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmButton(theme) {
    return InkWell(
      onTap: () {
        widget.onConfirmPrice(_currentPrice);
        Navigator.of(context).pop();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Confirm Price',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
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