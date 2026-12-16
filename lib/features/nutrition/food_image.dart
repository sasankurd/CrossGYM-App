import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../data/app_state.dart';
import '../../data/food_photos.dart';

/// An emoji on a soft tile. The fallback when a food has no photo.
class FoodPicture extends StatelessWidget {
  const FoodPicture(this.emoji, {super.key, this.size = 40});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.container,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Text(emoji, style: TextStyle(fontSize: size * 0.55)),
      );
}

/// A food's photo: the person's own picture first, then the Wikipedia
/// picture, then the emoji.
class FoodImage extends StatefulWidget {
  const FoodImage({
    super.key,
    required this.foodName,
    required this.emoji,
    this.size = 40,
  });

  final String foodName;
  final String emoji;
  final double size;

  @override
  State<FoodImage> createState() => _FoodImageState();
}

class _FoodImageState extends State<FoodImage> {
  late Future<FoodPhoto?> _photo =
      FoodPhotoService.instance.lookup(widget.foodName);

  @override
  void didUpdateWidget(FoodImage old) {
    super.didUpdateWidget(old);
    if (old.foodName != widget.foodName) {
      _photo = FoodPhotoService.instance.lookup(widget.foodName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final fallback = FoodPicture(widget.emoji, size: size);
    final own = AppScope.of(context).foodPhotoOf(widget.foodName);
    Widget framed(Widget child) => ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.3),
          child: SizedBox(width: size, height: size, child: child),
        );
    if (own != null) {
      return framed(Image.memory(own, fit: BoxFit.cover, gaplessPlayback: true));
    }
    return FutureBuilder<FoodPhoto?>(
      future: _photo,
      builder: (context, snap) {
        final photo = snap.data;
        if (photo == null) return fallback;
        return framed(Image.network(
          photo.url,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => fallback,
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : fallback,
        ));
      },
    );
  }
}
