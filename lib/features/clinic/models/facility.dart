import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Model data klinik / rumah sakit mitra MCU-Care (White-Label).
class Facility {
  const Facility({
    required this.id,
    required this.code,
    required this.name,
    required this.displayName,
    required this.logoUrl,
    required this.primaryColor,
    required this.phone,
    required this.address,
    required this.timezone,
    required this.joinCode,
    required this.isActive,
  });

  final String id;
  final String code;
  final String name;
  final String displayName;
  final String? logoUrl;
  final Color primaryColor;
  final String phone;
  final String address;
  final String timezone;
  final String joinCode;
  final bool isActive;

  factory Facility.fromJson(Map<String, dynamic> json) {
    return Facility(
      id: (json['id'] as String? ?? '').trim(),
      code: (json['code'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      displayName: (json['displayName'] as String? ??
              json['display_name'] as String? ??
              '')
          .trim(),
      logoUrl: json['logoUrl'] as String? ?? json['logo_url'] as String?,
      primaryColor: _parseColor(
        json['primaryColor'] as String? ?? json['primary_color'] as String?,
      ),
      phone: (json['phone'] as String? ?? '').trim(),
      address: (json['address'] as String? ?? '').trim(),
      timezone: (json['timezone'] as String? ?? 'Asia/Jakarta').trim(),
      joinCode: (json['joinCode'] as String? ??
              json['join_code'] as String? ??
              '')
          .trim(),
      isActive: (json['isActive'] as bool?) ??
          (json['is_active'] as bool?) ??
          true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'displayName': displayName,
      'logoUrl': logoUrl,
      'primaryColor': _colorToHex(primaryColor),
      'phone': phone,
      'address': address,
      'timezone': timezone,
      'joinCode': joinCode,
      'isActive': isActive,
    };
  }

  static Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.primary;
    final cleaned = hex.replaceFirst('#', '').trim();
    final parsed = int.tryParse(
      cleaned.length == 6 ? 'FF$cleaned' : cleaned,
      radix: 16,
    );
    return parsed != null ? Color(parsed) : AppColors.primary;
  }

  static String _colorToHex(Color color) {
    final argb = color.toARGB32();
    final rgb = (argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${rgb.toUpperCase()}';
  }
}
