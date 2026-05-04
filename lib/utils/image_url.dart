import 'dart:convert';

import 'package:flutter/material.dart';

const String _backendBaseUrl =
    'https://backend-projectakhir-122089089856.us-central1.run.app';

String normalizeImageUrl(
  dynamic rawUrl, {
  String fallback = 'https://via.placeholder.com/300x180.png?text=No+Image',
}) {
  var url = (rawUrl ?? '').toString().trim();
  if (url.isEmpty) return fallback;

  if (url.startsWith('data:image/')) {
    return url;
  }

  if (url.startsWith('/')) {
    return '$_backendBaseUrl${Uri.encodeFull(url)}';
  }

  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    if (url.startsWith('//')) {
      url = 'https:$url';
    } else {
      url = 'https://$url';
    }
  }

  final parsed = Uri.tryParse(url);
  if (parsed != null &&
      (parsed.host == 'localhost' || parsed.host == '127.0.0.1')) {
    return '$_backendBaseUrl${Uri.encodeFull(parsed.path)}';
  }

  return Uri.encodeFull(url);
}

Widget buildVehicleImage(
  dynamic rawUrl, {
  required double height,
  required double width,
  BoxFit fit = BoxFit.cover,
  BorderRadius? borderRadius,
  Widget? fallback,
}) {
  final fallbackWidget =
      fallback ??
      Container(
        height: height,
        width: width,
        color: const Color(0xFFEAF2FF),
        alignment: Alignment.center,
        child: const Icon(
          Icons.directions_car,
          color: Color(0xFF1F6FEB),
          size: 42,
        ),
      );

  final url = (rawUrl ?? '').toString().trim();
  Widget imageWidget;

  if (url.startsWith('data:image/')) {
    final commaIndex = url.indexOf(',');
    if (commaIndex != -1) {
      final base64Part = url.substring(commaIndex + 1);
      try {
        imageWidget = Image.memory(
          base64Decode(base64Part),
          height: height,
          width: width,
          fit: fit,
        );
      } catch (_) {
        imageWidget = fallbackWidget;
      }
    } else {
      imageWidget = fallbackWidget;
    }
  } else {
    imageWidget = Image.network(
      normalizeImageUrl(url),
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => fallbackWidget,
    );
  }

  if (borderRadius != null) {
    return ClipRRect(borderRadius: borderRadius, child: imageWidget);
  }

  return imageWidget;
}
