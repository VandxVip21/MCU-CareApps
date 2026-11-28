# Panduan Deployment Web (PWA) MCU-Care

Dokumen ini menjelaskan cara mem-build dan meng-host target **Flutter Web (PWA berbasis tautan, tampilan mobile)** dari proyek **MCU-Care** tanpa memengaruhi target Android.

## 1. Perintah Build Produksi

Jalankan dari akar repositori:

```bash
flutter build web --release
```

Hasil build statis tersimpan di `build/web/`.

Jika aplikasi disajikan pada sub-path tertentu (bukan domain root `/`), sertakan `--base-href`:

```bash
flutter build web --release --base-href=/mcu/
```

## 2. Persyaratan Wajib HTTPS

- Service Worker (`flutter_bootstrap.js` / `flutter_service_worker.js`), instalasi PWA ("Tambahkan ke Layar Utama"), clipboard API (`BookingCodeChip`), serta integrasi API produksi **wajib berjalan di atas HTTPS** (kecuali `http://localhost` saat pengembangan lokal).
- Sertifikat TLS (mis. Let's Encrypt / reverse proxy TLS) harus aktif sebelum distribusi tautan klinik (`/k/:code`) ke pasien.

## 3. Contoh Konfigurasi Nginx

Konfigurasi berikut mengatur:
- Pengalihan semua rute clean URL (`/k/:code`, `/login`, `/results/:id`, dll.) ke `index.html` melalui `try_files`.
- `index.html` dan `flutter_service_worker.js` (serta `flutter_bootstrap.js`) memakai header `no-cache` agar pembaruan aplikasi langsung diterima pengguna.
- Aset berhash dan berkas statis berumur panjang di-cache 1 tahun (`immutable`).

```nginx
server {
    listen 80;
    server_name mcu-care.example.id;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name mcu-care.example.id;

    ssl_certificate     /etc/letsencrypt/live/mcu-care.example.id/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/mcu-care.example.id/privkey.pem;

    root /var/www/mcu-care/build/web;
    index index.html;

    # Security headers dasar
    add_header X-Content-Type-Options nosniff always;
    add_header Referrer-Policy strict-origin-when-cross-origin always;

    # Jangan cache entrypoint HTML, service worker, atau manifest agar update PWA cepat aktif
    location ~* ^/(index\.html|flutter_service_worker\.js|flutter_bootstrap\.js|manifest\.json|version\.json)$ {
        add_header Cache-Control "no-cache, no-store, must-revalidate" always;
        expires -1;
        try_files $uri =404;
    }

    # Cache panjang untuk aset statis & bundel JS/Wasm/Font
    location ~* \.(?:js|mjs|wasm|css|png|jpg|jpeg|svg|ico|ttf|woff2?)$ {
        add_header Cache-Control "public, max-age=31536000, immutable" always;
        try_files $uri =404;
    }

    # Clean URL SPA fallback untuk semua deep link seperti /k/SENTRA01 & /results/...
    location / {
        add_header Cache-Control "no-cache" always;
        try_files $uri $uri/ /index.html;
    }
}
```

## 4. Penyiapan Backend API (CORS & HTTPS)

Karena peramban menerapkan kebijakan *Same-Origin Policy*:
1. Endpoint API backend **harus menggunakan HTTPS** (mencegah *mixed content* diblokir browser).
2. Backend wajib mengirim header CORS yang mengizinkan origin web aplikasi:
   - `Access-Control-Allow-Origin: https://mcu-care.example.id` (jangan gunakan `*` jika memakai kredensial/cookie).
   - `Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS`
   - `Access-Control-Allow-Headers: Authorization, Content-Type, Accept, X-Facility-Code`
   - Tangani preflight `OPTIONS` dengan status `204` / `200`.

## 5. Cloudflare Pages (Demo Klien)

Folder `web/` sudah menyertakan `web/_headers`, `web/_redirects`, dan tag `<meta name="robots" content="noindex">` di `web/index.html`, yang otomatis tersalin ke `build/web/` setiap kali build web dijalankan.

1. **Build Mode Demo:**

   ```bash
   flutter build web --release --dart-define=DEMO_MODE=true
   ```

   Mode demo menambahkan label `MODE DEMO` di layar Masuk & Profil serta membuka rute `/demo-tools` dari baris **Panel Demo** di Profil. Build produksi standar (`flutter build web --release` tanpa flag) **tidak** menyertakan panel maupun rute demo.

2. **Deploy ke Cloudflare Pages (pilih salah satu):**
   - **Direct Upload (Dashboard):** Masuk ke Cloudflare Dashboard → **Workers & Pages** → **Create** → **Pages** → **Direct Upload**, lalu seret (*drag-and-drop*) seluruh folder `build/web`.
   - **Wrangler CLI:**

     ```bash
     npx wrangler pages deploy build/web --project-name=mcu-care-demo
     ```

3. **Cara Menguji Alamat Langsung:**
   Buka langsung URL tautan klinik setelah deploy selesai, misalnya:
   - `https://<proyek>.pages.dev/k/SENTRA01` (otomatis memilih klinik `SENTRA01` dan mengarahkan ke `/login`).
   - Pastikan berkas `_redirects` (`/* /index.html 200`) aktif sehingga muat ulang (*refresh*) pada path mana pun tidak menghasilkan 404.

4. **Peringatan Penting:**
   - Alamat `*.pages.dev` **hanya untuk keperluan demo** ke klien. **Jangan pernah mencetak QR klinik atau memasang aplikasi pasien nyata dengan alamat `*.pages.dev` tersebut**—gunakan domain produksi klinik sendiri saat go-live.

## 6. Batasan Fitur Web (Tahap W1)

- **Push Notification Web** tidak diaktifkan pada tahap W1 (pasien menggunakan daftar notifikasi in-app dan pembaruan saat layar dibuka).
- **Pemindai QR via kamera** tidak disertakan di web (pasien mengakses tautan klinik langsung melalui URL `/k/:code` atau memilih kode secara manual).
- **Kontrol kecerahan layar otomatis** saat membuka E-Tiket tidak tersedia di API peramban dan tidak ditampilkan sebagai tombol mati.
- **Unduh PDF Hasil MCU** memanfaatkan `Printing.sharePdf(...)` yang pada peramban memicu unduhan berkas PDF secara langsung.
