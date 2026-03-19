import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../constants/colors.dart';

Widget buildPlaceImage(String imagePath,
    {double? width, double? height, BoxFit fit = BoxFit.cover}) {
  if (imagePath.startsWith('assets/')) {
    return Image.asset(
      imagePath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (ctx, err, stack) => buildErrorImage(width, height),
    );
  } else {
    return CachedNetworkImage(
      imageUrl: imagePath,
      width: width,
      height: height,
      fit: fit,
      placeholder: (context, url) => Container(
        width: width,
        height: height,
        color: Colors.grey[200],
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: customBlue),
        ),
      ),
      errorWidget: (context, url, error) => buildErrorImage(width, height),
    );
  }
}

Widget buildErrorImage(double? width, double? height) {
  return Container(
    width: width,
    height: height,
    color: Colors.grey[300],
    child: const Icon(Icons.broken_image, color: Colors.grey),
  );
}
