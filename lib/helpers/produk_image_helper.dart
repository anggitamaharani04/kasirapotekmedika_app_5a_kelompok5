import 'dart:convert';

import 'package:flutter/material.dart';

class ProdukImageHelper {
  /// Mapping aset lokal bawaan berdasarkan kode produk agar tidak tertimpa URL lama.
  static const Map<String, String> _asetLokalDefault = {
    'OBT-023': 'assets/images/omron_tensi.png',
    'OBT-025': 'assets/images/hansaplast_kain_elastis.png',
  };

  static String slugify(String teks) {
    return teks
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  /// Menormalkan berbagai variasi path aset lokal agar sesuai dengan key AssetManifest Flutter Web.
  static String normalizeAssetPath(String path) {
    var normalized = path.trim().replaceAll('\\', '/');
    while (normalized.startsWith('./') || normalized.startsWith('/')) {
      if (normalized.startsWith('./')) {
        normalized = normalized.substring(2);
      } else {
        normalized = normalized.substring(1);
      }
    }
    while (normalized.startsWith('assets/assets/')) {
      normalized = normalized.substring('assets/'.length);
    }
    if (normalized.startsWith('images/')) {
      normalized = 'assets/$normalized';
    } else if (!normalized.contains('/') &&
        RegExp(
          r'\.(png|jpe?g|webp|gif)$',
          caseSensitive: false,
        ).hasMatch(normalized)) {
      normalized = 'assets/images/$normalized';
    }
    return normalized;
  }

  static bool isLocalAssetPath(String path) {
    final normalized = normalizeAssetPath(path);
    return normalized.startsWith('assets/');
  }

  static String? defaultAssetForKode(String? kodeProduk) {
    final kode = (kodeProduk ?? '').trim().toUpperCase();
    return _asetLokalDefault[kode];
  }

  static String resolvePath({
    String? gambarUrl,
    String? kodeProduk,
    String? namaProduk,
    String ekstensi = 'png',
  }) {
    final raw = (gambarUrl ?? '').trim();
    final asetDefault = defaultAssetForKode(kodeProduk);

    if (raw.startsWith('data:image')) {
      return raw;
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      // Pastikan produk beraset lokal tidak tertimpa link URL lama dari DB/cache.
      return asetDefault ?? raw;
    }

    if (raw.isNotEmpty) {
      final normalized = normalizeAssetPath(raw);
      if (normalized.startsWith('assets/')) {
        return normalized;
      }
      return raw;
    }

    if (asetDefault != null) {
      return asetDefault;
    }

    return '';
  }

  static Widget buildImage({
    String? gambarUrl,
    String? kodeProduk,
    String? namaProduk,
    String ekstensi = 'png',
    BoxFit fit = BoxFit.cover,
    double? width,
    double? height,
    Widget? fallbackWidget,
  }) {
    final path = resolvePath(
      gambarUrl: gambarUrl,
      kodeProduk: kodeProduk,
      namaProduk: namaProduk,
      ekstensi: ekstensi,
    );

    Widget fallback() {
      if (fallbackWidget != null) return fallbackWidget;

      final label = (kodeProduk ?? '').trim().isNotEmpty
          ? kodeProduk!.trim()
          : ((namaProduk ?? '').trim().isNotEmpty
                ? namaProduk!.trim()
                : 'OBAT');

      return Container(
        width: width,
        height: height,
        color: const Color(0xFFFDF2F8),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.medical_services_rounded,
              color: Color(0xFFEC4899),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    if (path.isEmpty) return fallback();

    if (path.startsWith('data:image')) {
      try {
        final commaIdx = path.indexOf(',');
        final b64Payload = commaIdx != -1 ? path.substring(commaIdx + 1) : path;
        final bytes = base64Decode(b64Payload);
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, _, _) => fallback(),
        );
      } catch (_) {
        return fallback();
      }
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) {
          final aset = defaultAssetForKode(kodeProduk);
          if (aset != null) {
            return Image.asset(
              aset,
              fit: fit,
              width: width,
              height: height,
              errorBuilder: (_, _, _) => fallback(),
            );
          }
          return fallback();
        },
      );
    }

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => fallback(),
      );
    }

    return fallback();
  }
}
