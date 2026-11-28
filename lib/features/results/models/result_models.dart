/// Kategori pemeriksaan hasil MCU.
enum ResultCategory {
  laboratorium('Laboratorium'),
  radiologi('Radiologi'),
  ekg('EKG'),
  pemeriksaanFisik('Pemeriksaan Fisik');

  const ResultCategory(this.label);

  final String label;
}

/// Flag hasil parameter MCU dari server/repository.
/// Aplikasi hanya menampilkan nilai flag; tidak menyimpulkan sendiri.
enum ResultFlag {
  normal,
  low,
  high,
  critical;

  bool get needsAttention => this != ResultFlag.normal;
}

/// Status kelayakan medis dari kesimpulan dokter.
enum FitnessStatus {
  fit,
  fitWithNote,
  unfit,
}

/// Satu baris parameter hasil Medical Check-Up.
class McuResult {
  const McuResult({
    required this.id,
    required this.parameterName,
    required this.category,
    this.unit,
    this.valueNumeric,
    this.valueText,
    required this.flag,
    this.referenceText,
  });

  final String id;
  final String parameterName;
  final ResultCategory category;
  final String? unit;
  final double? valueNumeric;
  final String? valueText;
  final ResultFlag flag;
  final String? referenceText;

  /// Format teks angka/hasil untuk tampilan UI.
  String get formattedRawValue {
    if (valueNumeric != null) {
      final numVal = valueNumeric!;
      if (numVal == numVal.roundToDouble()) {
        return numVal.toInt().toString();
      }
      return numVal.toString();
    }
    return valueText ?? '-';
  }

  /// Nilai lengkap disertai satuan bila ada (mis. `"118 mg/dL"` atau `"Negatif"`).
  String get displayValue {
    final raw = formattedRawValue;
    final u = (unit ?? '').trim();
    if (u.isEmpty) return raw;
    return '$raw $u';
  }

  /// Teks rujukan lengkap disertai satuan bila ada.
  String? get referenceDisplay {
    final ref = (referenceText ?? '').trim();
    if (ref.isEmpty) return null;
    final u = (unit ?? '').trim();
    if (u.isEmpty) return ref;
    return '$ref $u';
  }

  /// Label aksesibilitas lengkap untuk pembaca layar
  /// (mis. `"Gula darah puasa, 118 mg/dL, tinggi, rujukan 70 sampai 100"`).
  String semanticsLabel(String flagLabel) {
    final parts = <String>[
      parameterName,
      displayValue,
      flagLabel.toLowerCase(),
    ];
    final ref = (referenceText ?? '').trim();
    if (ref.isNotEmpty) {
      final spokenRef = ref
          .replaceAll(RegExp(r'\s*[-–]\s*'), ' sampai ')
          .replaceAll('<', 'kurang dari ')
          .replaceAll('>', 'lebih dari ');
      parts.add('rujukan $spokenRef');
    }
    return parts.join(', ');
  }
}

/// Kesimpulan dokter yang telah divalidasi dan diterbitkan.
class MedicalConclusion {
  const MedicalConclusion({
    required this.fitnessStatus,
    required this.summary,
    required this.recommendation,
    required this.doctorName,
    required this.publishedAt,
    this.doctorSip = '446/0123/DINKES/2023',
    this.pdfVerifyToken = 'vrf-contoh-0001',
  });

  final FitnessStatus fitnessStatus;
  final String summary;
  final String recommendation;
  final String doctorName;
  final DateTime publishedAt;

  /// Nomor SIP dokter dari `staff_profiles.sip_number` (data tiruan saat mock).
  final String doctorSip;

  /// Token verifikasi PDF dari `medical_conclusions.pdf_verify_token`.
  final String pdfVerifyToken;
}

/// Paket hasil lengkap untuk satu booking MCU yang sudah `published`.
/// HANYA disimpan di memori selama sesi (tidak boleh ditulis ke disk/SharedPreferences).
class ResultBundle {
  const ResultBundle({
    required this.bookingId,
    required this.bookingCode,
    required this.packageName,
    required this.examDate,
    required this.conclusion,
    required this.results,
    this.isRevised = false,
    this.revisedAt,
  });

  final String bookingId;
  final String bookingCode;
  final String packageName;
  final DateTime examDate;
  final MedicalConclusion conclusion;
  final List<McuResult> results;
  final bool isRevised;
  final DateTime? revisedAt;

  /// Hanya parameter berflag `low`, `high`, atau `critical`.
  List<McuResult> get attentionResults =>
      results.where((r) => r.flag.needsAttention).toList();

  int get abnormalCount => attentionResults.length;

  /// Pengelompokan seluruh hasil per kategori berurutan.
  Map<ResultCategory, List<McuResult>> get resultsByCategory {
    final map = <ResultCategory, List<McuResult>>{};
    for (final cat in ResultCategory.values) {
      final items = results.where((r) => r.category == cat).toList();
      if (items.isNotEmpty) {
        map[cat] = items;
      }
    }
    return map;
  }
}

/// Ringkasan satu riwayat hasil MCU yang sudah terbit untuk daftar tab Hasil.
class ResultSummary {
  const ResultSummary({
    required this.bookingId,
    required this.bookingCode,
    required this.packageName,
    required this.examDate,
    required this.fitnessStatus,
    required this.abnormalCount,
    this.isRevised = false,
  });

  final String bookingId;
  final String bookingCode;
  final String packageName;
  final DateTime examDate;
  final FitnessStatus fitnessStatus;
  final int abnormalCount;
  final bool isRevised;
}
