# Foods and photos

- The food list (`lib/data/food_catalog.dart`) has about 170 foods, 40 of them Kurdish
  and Iraqi. Values are approximate, per 100 g.
- Portions: weight (grams), plate (small / regular / large) for dishes, and quantity
  for countable foods and drinks.
- Photos: the app asks Wikipedia for each food's page picture when the food is shown
  (`lib/data/food_photos.dart`). Pictures come from Wikipedia and Wikimedia Commons under
  their own free licenses. The request goes from the user's browser to Wikipedia. If a
  food has no page, or the user is offline, the emoji is shown.
- Users can add their own photo for any food (tap the camera in the portion sheet).
  Own photos are saved on the device per account (small 128 px pictures, 40 at most).
