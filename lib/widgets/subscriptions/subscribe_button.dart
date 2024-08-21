import 'package:flutter/material.dart';

class SubscribeButton extends StatefulWidget {
  final VoidCallback onSubscribe;

  const SubscribeButton({Key? key, required this.onSubscribe}) : super(key: key);

  @override
  _SubscribeButtonState createState() => _SubscribeButtonState();
}

class _SubscribeButtonState extends State<SubscribeButton> {
  bool _isSubscribed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: _isSubscribed
          ? ElevatedButton(
        onPressed: () {
          setState(() {
            _isSubscribed = !_isSubscribed;
          });
          widget.onSubscribe();
        },
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(160, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          backgroundColor: primaryColor,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check, color: Colors.white, size: 20.0),
            SizedBox(width: 8),
            Text(
              'SUBSCRIBED',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      )
          : OutlinedButton(
        onPressed: () {
          setState(() {
            _isSubscribed = !_isSubscribed;
          });
          widget.onSubscribe();
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: primaryColor, width: 2),
          minimumSize: const Size(160, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.subscriptions, color: primaryColor, size: 20.0),
            const SizedBox(width: 8),
            Text(
              'SUBSCRIBE',
              style: TextStyle(
                fontSize: 16,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


