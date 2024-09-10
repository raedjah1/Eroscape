import 'dart:math';

class DashMpd {
  final List<String> _videoUrls = [];
  final String _template = '''
<?xml version="1.0" encoding="UTF-8"?>
<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" profiles="urn:mpeg:dash:profile:isoff-live:2011" type="static" mediaPresentationDuration="PT{duration}S" minBufferTime="PT4S">
  <Period id="0" start="PT0S">
    <AdaptationSet id="0" contentType="video" segmentAlignment="true" bitstreamSwitching="true">
      <Representation id="0" mimeType="video/mp4" codecs="avc1.640028" bandwidth="800000" width="1280" height="720" frameRate="30/1">
        <SegmentTemplate timescale="90000" initialization="init-stream\$Number\$.m4s" media="chunk-stream\$Number\$-\$Time\$.m4s" startNumber="1">
          <SegmentTimeline>
{segments}
          </SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
  </Period>
</MPD>
''';

  void addVideo(String url) {
    _videoUrls.add(url);
  }

  void removeLastVideo() {
    if (_videoUrls.isNotEmpty) {
      _videoUrls.removeLast();
    }
  }

  String generateMpd() {
    double totalDuration = 0;
    String segments = '';
    int startTime = 0;

    for (int i = 0; i < _videoUrls.length; i++) {
      // In a real implementation, you'd get the actual duration of each video
      // For this example, we'll use a random duration between 10 and 30 seconds
      int duration = Random().nextInt(20) + 10;
      totalDuration += duration;

      segments += '            <S t="${startTime * 90000}" d="${duration * 90000}" r="0"/>\n';
      startTime += duration;
    }

    return _template
        .replaceAll('{duration}', totalDuration.toString())
        .replaceAll('{segments}', segments.trimRight());
  }
}