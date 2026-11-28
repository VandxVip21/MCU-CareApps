/// Jenis kelamin pasien sesuai ERD (`M` = Laki-laki, `F` = Perempuan).
enum Gender {
  M('Laki-laki'),
  F('Perempuan');

  const Gender(this.label);

  final String label;

  static Gender fromJson(String? value) {
    final normalized = (value ?? '').trim().toUpperCase();
    if (normalized == 'F' ||
        normalized == 'P' ||
        normalized == 'FEMALE' ||
        normalized == 'PEREMPUAN') {
      return Gender.F;
    }
    return Gender.M;
  }
}

/// Profil identitas pasien MCU-Care.
class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.name,
    required this.nik,
    required this.dob,
    required this.gender,
    required this.phone,
  });

  final String id;
  final String name;
  final String nik;
  final DateTime dob;
  final Gender gender;
  final String phone;

  /// Format masking NIK: 4 digit awal + 8 bintang + 4 digit akhir (`3279********0004`).
  String get nikMasked {
    final digits = nik.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 16) return nik;
    return '${digits.substring(0, 4)}********${digits.substring(12)}';
  }

  /// Nama panggilan depan untuk sapaan singkat.
  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  /// Usia pasien dalam tahun.
  int get age {
    final now = DateTime.now();
    var years = now.year - dob.year;
    final passed = (now.month > dob.month) ||
        (now.month == dob.month && now.day >= dob.day);
    if (!passed) years -= 1;
    return years < 0 ? 0 : years;
  }

  PatientProfile copyWith({
    String? id,
    String? name,
    String? nik,
    DateTime? dob,
    Gender? gender,
    String? phone,
  }) {
    return PatientProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      nik: nik ?? this.nik,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nik': nik,
      'dob': dob.toIso8601String(),
      'gender': gender.name,
      'phone': phone,
    };
  }

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    final rawNik = (json['nik'] as String? ??
            json['nik_masked'] as String? ??
            '')
        .trim();
    return PatientProfile(
      id: (json['id'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      nik: rawNik,
      dob: DateTime.tryParse(json['dob'] as String? ?? '') ??
          DateTime(1995, 1, 1),
      gender: Gender.fromJson(json['gender'] as String?),
      phone: (json['phone'] as String? ?? '').trim(),
    );
  }
}
