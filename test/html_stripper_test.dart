import 'package:test/test.dart';

import 'package:space_cli/src/formatting/html_stripper.dart';

void main() {
  group('stripHtml', () {
    test('removes simple tags', () {
      expect(stripHtml('<b>bold</b>'), 'bold');
    });

    test('removes nested tags', () {
      expect(stripHtml('<div><p>Hello <b>World</b></p></div>'), 'Hello World');
    });

    test('decodes common entities', () {
      expect(stripHtml('&amp; &lt; &gt; &quot;'), '& < > "');
    });

    test('decodes numeric entities', () {
      expect(stripHtml('&#65;&#66;'), 'AB');
    });

    test('collapses whitespace', () {
      expect(stripHtml('Hello   \n  World'), 'Hello World');
    });

    test('handles empty string', () {
      expect(stripHtml(''), '');
    });

    test('handles plain text', () {
      expect(stripHtml('No tags here'), 'No tags here');
    });

    test('handles nbsp', () {
      expect(stripHtml('word&nbsp;word'), 'word word');
    });
  });
}
