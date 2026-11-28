# MCU-Care — ERD Final & Aturan Bisnis (Multi-Klinik)

Dokumen ini adalah hasil perbaikan 9 langkah atas blueprint awal. Pakai sebagai
sumber kebenaran untuk migrasi database, API, dan prompt ke Antigravity.

## Keputusan yang sudah dikunci

| # | Keputusan |
|---|---|
| 1 | **Multi-klinik** (multi-tenant). `facility_id` di tabel utama |
| 2 | Urutan pos pemeriksaan **kaku** (`sequence_no`), bisa dibuat bebas nanti |
| 3 | Akun pasien **per klinik**. Pasien masuk lewat **kode klinik atau QR**. Ada peran `super_admin` |
| 4 | Hasil terbit ke pasien **hanya setelah divalidasi dokter**. Revisi hasil tercatat |
| 5 | Rentang rujukan **per klinik** (dengan rujukan umum sebagai cadangan) |
| 6 | Tanda tangan = **gambar tanda tangan + QR verifikasi** (bukan tanda tangan elektronik tersertifikasi). Satu pengguna satu peran |
| 7 | **Bayar di klinik** (dicatat manual oleh petugas), tanpa payment gateway |
| 8 | Perusahaan (B2B) lewat tabel `companies`. Laporan HRD **diekspor admin klinik**. Perusahaan hanya menerima **status kelayakan** |
| 9 | Login pasien = **NIK/WhatsApp + PIN 6 digit**. OTP WhatsApp hanya untuk daftar dan lupa PIN |

---

## ERD (Mermaid)

```mermaid
erDiagram
    facilities ||--o{ users : "memiliki"
    facilities ||--o{ patients : "mendaftarkan"
    facilities ||--o{ mcu_packages : "menawarkan"
    facilities ||--o{ stations : "memiliki pos"
    facilities ||--o{ schedule_slots : "membuka jadwal"
    facilities ||--o{ promos : "menawarkan"
    facilities ||--o{ companies : "melayani"
    facilities ||--o{ reference_ranges : "override rujukan"
    facilities ||--o{ bookings : "menerima"
    facilities ||--o{ audit_logs : "tercatat"
    facilities ||--o{ otp_codes : "verifikasi"

    users ||--o| patients : "profil pasien"
    users ||--o| staff_profiles : "profil staf"
    users ||--o{ consents : "menyetujui"
    users ||--o{ notifications : "menerima"
    users ||--o{ device_tokens : "perangkat"
    users ||--o{ audit_logs : "pelaku"
    users ||--o{ mcu_results : "input"
    users ||--o{ medical_conclusions : "validasi dokter"

    staff_profiles ||--o{ staff_stations : "ditugaskan"
    stations ||--o{ staff_stations : "dikelola"

    companies ||--o{ patients : "karyawan"
    companies ||--o{ bookings : "menanggung"
    companies ||--o{ company_packages : "harga kontrak"
    mcu_packages ||--o{ company_packages : "dikontrak"

    patients ||--o{ bookings : "membuat"
    mcu_packages ||--o{ bookings : "dipilih"
    schedule_slots ||--o{ bookings : "dipilih pada"
    promos ||--o{ bookings : "dipakai pada"

    mcu_packages ||--o{ package_parameters : "memuat"
    master_parameters ||--o{ package_parameters : "dipetakan"
    master_parameters ||--o{ reference_ranges : "memiliki rujukan"
    master_parameters ||--o{ mcu_results : "diukur"

    mcu_packages ||--o{ package_stations : "melewati"
    stations ||--o{ package_stations : "dipakai paket"
    bookings ||--o{ booking_stations : "menjalani"
    stations ||--o{ booking_stations : "dikunjungi"

    bookings ||--o{ mcu_results : "memiliki hasil"
    mcu_results ||--o{ result_revisions : "riwayat revisi"
    bookings ||--o| medical_conclusions : "disimpulkan"
    bookings ||--o{ payments : "dibayar"

    facilities {
        uuid id PK
        varchar code "unik"
        varchar name
        varchar display_name "tampil di aplikasi"
        text logo_url
        varchar primary_color "default 0F766E"
        varchar phone "kontak CS"
        text address
        varchar timezone "default Asia/Jakarta"
        varchar join_code "unik, untuk pasien"
        varchar join_qr_token
        boolean is_active
        timestamp created_at
    }
    users {
        uuid id PK
        uuid facility_id FK "null hanya untuk super_admin"
        varchar name
        varchar email "staf, opsional"
        varchar phone "unik per klinik"
        text password_hash "staf"
        varchar pin_hash "pasien, PIN 6 digit di-hash"
        enum role "super_admin|admin|front_desk|station_staff|lab_analyst|doctor|patient"
        int failed_attempts
        timestamp locked_until
        timestamp deleted_at
    }
    patients {
        uuid id PK
        uuid user_id FK
        uuid facility_id FK "salinan dari users, untuk unique per klinik"
        uuid company_id FK "opsional"
        text nik_encrypted
        varchar nik_hash "HMAC, unik per klinik"
        date dob
        enum gender "M|F"
        varchar blood_type
        varchar employee_no "opsional"
    }
    staff_profiles {
        uuid id PK
        uuid user_id FK
        varchar position_title
        varchar sip_number "wajib untuk dokter"
        varchar specialization
        text signature_url "gambar tanda tangan"
        boolean is_active
    }
    staff_stations {
        uuid id PK
        uuid staff_id FK
        uuid station_id FK
    }
    companies {
        uuid id PK
        uuid facility_id FK
        varchar code "unik per klinik"
        varchar name
        varchar pic_name
        varchar pic_phone
        varchar pic_email
        boolean is_active
    }
    company_packages {
        uuid id PK
        uuid company_id FK
        uuid package_id FK
        decimal contract_price
    }
    mcu_packages {
        uuid id PK
        uuid facility_id FK
        varchar name
        text description
        decimal price
        int fasting_hours
        boolean is_active
    }
    master_parameters {
        uuid id PK
        varchar category
        varchar name
        varchar unit
        enum value_type "numeric|text"
        int decimals
    }
    package_parameters {
        uuid id PK
        uuid package_id FK
        uuid parameter_id FK
    }
    reference_ranges {
        uuid id PK
        uuid parameter_id FK
        uuid facility_id FK "null = berlaku umum"
        enum gender "M|F|ALL"
        int age_min "tahun, default 0"
        int age_max "tahun, default 150"
        decimal normal_min
        decimal normal_max
        decimal critical_low
        decimal critical_high
        text normal_text "untuk hasil teks"
    }
    stations {
        uuid id PK
        uuid facility_id FK
        varchar code
        varchar name
        varchar room
        int avg_minutes
        boolean is_active
    }
    package_stations {
        uuid id PK
        uuid package_id FK
        uuid station_id FK
        int sequence_no
    }
    schedule_slots {
        uuid id PK
        uuid facility_id FK
        date slot_date
        time start_time
        time end_time
        int quota
        int booked_count
        boolean is_open
    }
    promos {
        uuid id PK
        uuid facility_id FK
        varchar code "opsional"
        enum discount_type "percent|amount"
        decimal discount_value
        uuid package_id FK "null = semua paket"
        date valid_from
        date valid_until
        boolean is_active
    }
    bookings {
        uuid id PK
        varchar booking_code "unik"
        uuid facility_id FK
        uuid patient_id FK
        uuid package_id FK
        uuid slot_id FK
        uuid promo_id FK "opsional"
        uuid company_id FK "opsional"
        decimal price_snapshot
        decimal discount_amount
        decimal total_amount
        enum status "booked|checked_in|in_progress|awaiting_validation|published|cancelled|no_show"
        varchar qr_token
        timestamp checked_in_at
        timestamp cancelled_at
        text cancel_reason
    }
    booking_stations {
        uuid id PK
        uuid booking_id FK
        uuid station_id FK
        int sequence_no
        enum status "waiting|in_progress|done|skipped"
        int queue_no
        timestamp started_at
        timestamp finished_at
        uuid handled_by FK
    }
    mcu_results {
        uuid id PK
        uuid booking_id FK
        uuid parameter_id FK
        decimal value_numeric
        text value_text
        enum flag "normal|high|low|critical"
        text attachment_url
        uuid input_by FK
        timestamp input_at
        int version
        boolean is_locked
    }
    result_revisions {
        uuid id PK
        uuid result_id FK
        decimal old_value_numeric
        text old_value_text
        enum old_flag
        text reason "wajib"
        uuid changed_by FK
        timestamp changed_at
    }
    medical_conclusions {
        uuid id PK
        uuid booking_id FK
        uuid doctor_id FK
        enum fitness_status "fit|fit_with_note|unfit"
        text summary
        text recommendation
        timestamp published_at
        varchar pdf_verify_token
    }
    payments {
        uuid id PK
        uuid booking_id FK
        decimal amount
        enum method "cash|transfer|qris|other"
        enum status "pending|paid|refunded|failed"
        enum bill_to "patient|company"
        timestamp paid_at
        uuid confirmed_by FK
        text proof_url
    }
    otp_codes {
        uuid id PK
        uuid facility_id FK
        varchar phone
        varchar code_hash
        enum purpose "register|recovery"
        int attempts
        timestamp expires_at
        timestamp consumed_at
    }
    consents {
        uuid id PK
        uuid user_id FK
        enum type "terms|privacy|company_report"
        varchar version
        timestamp accepted_at
    }
    notifications {
        uuid id PK
        uuid user_id FK
        varchar type "result_published|reminder|revision"
        varchar title
        text body
        timestamp read_at
    }
    device_tokens {
        uuid id PK
        uuid user_id FK
        text fcm_token
        varchar platform
    }
    audit_logs {
        uuid id PK
        uuid facility_id FK
        uuid actor_id FK
        varchar actor_role
        varchar action "view_result|publish|revise|export|login|login_failed"
        varchar entity_type
        uuid entity_id
        varchar ip
        timestamp created_at
    }
```

**Catatan:** NIK disimpan di `patients` (bukan `users`). Login pasien mencari
`patients.nik_hash` untuk menemukan akunnya, lalu memeriksa `users.pin_hash`.
`patients.facility_id` adalah salinan dari `users.facility_id` agar
`unique(facility_id, nik_hash)` bisa diterapkan langsung di database.

---

## Aturan bisnis (untuk prompt)

### A. Multi-klinik dan onboarding
1. Hanya `super_admin` yang membuat dan menonaktifkan klinik (`facilities`).
2. Semua query data wajib difilter `facility_id` dari pengguna yang login.
3. Pasien memasukkan **kode klinik** (`join_code`) atau memindai QR. Aplikasi lalu menyimpan konteks klinik di perangkat dan memakai nama, logo, warna, kontak, serta paket klinik itu.
4. Akun pasien per klinik: `unique(facility_id, phone)` dan `unique(facility_id, nik_hash)`.

### B. Peran dan hak akses
| Peran | Boleh |
|---|---|
| `super_admin` | Kelola klinik |
| `admin` | Paket, rujukan, staf, promo, perusahaan, jadwal, ekspor laporan |
| `front_desk` | Check-in (scan QR), jadwal, catat pembayaran |
| `station_staff` | Mulai/selesai pemeriksaan hanya di pos yang ditugaskan |
| `lab_analyst` | Input hasil. **Tidak boleh** mengubah status menjadi `published` |
| `doctor` | Validasi dan terbitkan hasil. Wajib punya `sip_number` dan `signature_url` |
| `patient` | Lihat jadwal, tiket, tracker, hasil miliknya sendiri |

### C. Booking dan jadwal
1. Alur status: `booked → checked_in → in_progress → awaiting_validation → published`. `cancelled` hanya dari `booked` atau `checked_in`. `no_show` otomatis bila lewat jadwal.
2. Kuota `schedule_slots` diperiksa **dalam satu transaksi dengan penguncian baris** untuk mencegah double-booking. Pembatalan mengembalikan kuota.
3. Harga disimpan sebagai snapshot (`price_snapshot`, `discount_amount`, `total_amount`).
4. Booking terkait perusahaan memakai `company_packages.contract_price`.

### D. Pos dan antrean (urutan kaku)
1. `booking_stations` dibuat otomatis saat **check-in**, sesuai `package_stations.sequence_no`.
2. Pos berikutnya baru `in_progress` setelah pos sebelumnya `done` atau `skipped`.
3. Semua pos `done` atau `skipped` → booking menjadi `awaiting_validation`.
4. Estimasi tunggu = jumlah pasien `waiting` di pos itu × `avg_minutes`.

### E. Hasil lab dan validasi
1. `flag` dihitung **server** dari `reference_ranges`. Prioritas: rujukan klinik, lalu rujukan umum. Gender spesifik lebih utama dari `ALL`.
2. Numerik: di luar batas kritis → `critical`; di bawah normal_min → `low`; di atas normal_max → `high`; selain itu `normal`. Teks: cocokkan dengan `normal_text`.
3. Bila tidak ada rujukan yang cocok, flag kosong dan dokter menilai manual.
4. Pasien **tidak bisa melihat angka** sebelum status `published`.
5. Setelah `published`, hasil `is_locked = true`. Koreksi hanya oleh dokter, membuat baris `result_revisions` (nilai lama + alasan wajib), dan pasien diberi notifikasi.
6. Nilai `critical` memunculkan peringatan ke dokter sebelum validasi.

### F. Pembayaran
1. Bayar di klinik. Petugas mencatat `payments` dengan `confirmed_by`.
2. Strukturnya siap disambung ke payment gateway di kemudian hari tanpa mengubah tabel.

### G. Perusahaan (B2B)
1. Perusahaan hanya menerima **status kelayakan** (`fit|fit_with_note|unfit`) dan catatan pembatasan kerja yang relevan. Tanpa angka lab atau diagnosis.
2. Pasien menyetujui pelaporan ke perusahaan lewat `consents (type = company_report)` saat booking korporat.
3. Admin klinik mengekspor laporan (PDF/CSV) hanya untuk booking `published`. Tidak ada login HRD pada pilot.

### H. Keamanan dan privasi
1. NIK disimpan terenkripsi (`nik_encrypted`). Pencarian dan keunikan lewat `nik_hash` (HMAC dengan kunci rahasia server). NIK ditampilkan tersamarkan (`3279********0004`) kecuali untuk petugas berwenang.
2. Login pasien: NIK atau WhatsApp + **PIN 6 digit** (di-hash). OTP WhatsApp hanya untuk daftar dan lupa PIN. 5 kali gagal → `locked_until`. Rate limit per IP dan per akun.
3. `audit_logs` hanya bisa ditambah (append-only): melihat, menerbitkan, merevisi, mengekspor, login.
4. `consents` menyimpan versi syarat dan kebijakan privasi yang disetujui.
5. Hapus akun: dianonimkan (`deleted_at`), sedangkan rekam hasil MCU mengikuti masa simpan yang ditetapkan klinik.
6. HTTPS wajib. File PDF diakses lewat tautan bertanda tangan berumur pendek, bukan URL publik permanen.
7. PDF hasil memuat gambar tanda tangan dokter dan QR yang membuka halaman verifikasi (`pdf_verify_token`), menampilkan dokter, klinik, waktu terbit, dan status valid atau direvisi.

---

## Hal yang harus diverifikasi manusia sebelum dipakai nyata

- Angka rujukan awal (`reference_ranges`) wajib dicek **dokter atau analis klinik**.
- Masa simpan rekam medis dan kewajiban hukum data pribadi (UU PDP) perlu dikonfirmasi ke klinik atau konsultan hukum.
- Tanda tangan di PDF **bukan** tanda tangan elektronik tersertifikasi. Nyatakan ini jelas ke klinik.
- Persyaratan Google Play untuk aplikasi kesehatan (kebijakan privasi, formulir keamanan data, hapus akun) dicek ulang saat mendekati upload.

## Saran urutan implementasi

1. Migrasi database + seed (satu klinik contoh, paket, pos, parameter, rujukan contoh)
2. Autentikasi: pilih klinik, daftar, masuk PIN, OTP daftar/lupa PIN
3. Katalog paket, jadwal dan kuota, booking, pembayaran manual
4. Check-in QR, antrean pos, tracker
5. Input hasil, validasi dokter, PDF + QR verifikasi, notifikasi
6. Laporan korporat (ekspor), audit log, hapus akun
