import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Privacy Policy',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Non arcu risus quis varius quam quisque. Id venenatis a condimentum vitae sapien pellentesque. Diam donec adipiscing tristique risus. Id aliquet risus feugiat in ante metus dictum. Eget nullam non nisi est sit amet. Tristique sollicitudin nibh sit amet commodo nulla facilisi. Malesuada bibendum arcu vitae elementum curabitur vitae nunc sed velit. Duis convallis convallis tellus id. Sed viverra ipsum nunc aliquet. Sit amet nulla facilisi morbi tempus iaculis urna. Nisi quis eleifend quam adipiscing vitae proin sagittis nisl. Ante in nibh mauris cursus mattis molestie a iaculis at. Lorem ipsum dolor sit amet consectetur adipiscing elit.',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 16),
            const Text(
              'Interdum varius sit amet mattis. Morbi leo urna molestie at. Egestas dui id ornare arcu odio ut sem. Tristique et egestas quis ipsum suspendisse ultrices gravida. Nunc aliquet bibendum enim facilisis gravida neque convallis. Feugiat vivamus at augue eget arcu. Sagittis nisl rhoncus mattis rhoncus urna neque viverra. Risus ultricies tristique nulla aliquet enim tortor. Pharetra sit amet aliquam id diam maecenas ultricies mi. Sit amet venenatis urna cursus. Enim nulla aliquet porttitor lacus. Placerat duis ultricies lacus sed. Pellentesque sit amet porttitor eget dolor morbi non. Tempus iaculis urna id volutpat lacus laoreet. Elit duis tristique sollicitudin nibh sit amet. Facilisi morbi tempus iaculis urna id volutpat lacus. Cras semper auctor neque vitae tempus quam pellentesque. Mollis nunc sed id semper risus. Diam sollicitudin tempor id eu nisl. Tincidunt augue interdum velit euismod in pellentesque massa.',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

