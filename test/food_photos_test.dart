import 'dart:convert';

import 'package:crossgym/data/food_photos.dart';
import 'package:crossgym/data/nutrition.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('page titles: overrides and defaults', () {
    expect(wikiTitleFor('Dolma (stuffed vine leaves)'), 'Dolma');
    expect(wikiTitleFor('Banana'), 'Banana');
    expect(wikiTitleFor('Rice, cooked'), 'Rice');
    expect(wikiTitleFor('Cookie / biscuit'), 'Cookie');
    expect(wikiTitleFor('Pizza, cheese'), 'Pizza');
  });

  test('every override belongs to a real food', () {
    final names = kFoods.map((f) => f.name).toSet();
    for (final k in kFoodWiki.keys) {
      expect(names.contains(k), isTrue, reason: k);
    }
  });

  test('parses a Wikipedia summary with a picture', () {
    final body = jsonEncode({
      'type': 'standard',
      'thumbnail': {'source': 'https://upload.wikimedia.org/x.jpg'},
      'content_urls': {
        'desktop': {'page': 'https://en.wikipedia.org/wiki/Dolma'}
      },
    });
    final p = FoodPhotoService.parseSummary(body)!;
    expect(p.url, 'https://upload.wikimedia.org/x.jpg');
    expect(p.page, endsWith('/Dolma'));
  });

  test('no picture, disambiguation and junk give null', () {
    expect(FoodPhotoService.parseSummary('{"type":"standard"}'), isNull);
    expect(
        FoodPhotoService.parseSummary(
            '{"type":"disambiguation","thumbnail":{"source":"https://a/b.jpg"}}'),
        isNull);
    expect(FoodPhotoService.parseSummary('not json'), isNull);
    expect(
        FoodPhotoService.parseSummary(
            '{"type":"standard","thumbnail":{"source":"http://a/b.jpg"}}'),
        isNull);
  });

  test('lookup fetches once per page, and failures give null', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (request.url.path.endsWith('/Dolma')) {
        return http.Response(
            jsonEncode({
              'type': 'standard',
              'thumbnail': {'source': 'https://upload.wikimedia.org/d.jpg'},
            }),
            200);
      }
      return http.Response('', 404);
    });
    final s = FoodPhotoService(client: client);
    final a = await s.lookup('Dolma (stuffed vine leaves)');
    final b = await s.lookup('Dolma (stuffed vine leaves)');
    expect(a!.url, contains('d.jpg'));
    expect(b, isNotNull);
    expect(calls, 1);
    expect(await s.lookup('Gaz (nougat)'), isNull);
    expect(await FoodPhotoService().lookup('Banana'), isNull);
  });
}
