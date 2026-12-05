# E-KPR

Aplikasi mobile untuk urusan KPR (Kredit Pemilikan Rumah) dari sisi nasabah dan admin: simulasi kalkulator, edukasi, pengajuan dengan upload dokumen, verifikasi identitas, tracking tahapan, dan panel admin. Monorepo: **Flutter** (root) + **Go backend** (`ekpr_backend/`, PostgreSQL).

## Arsitektur

```
┌─────────────┐   HTTP/JSON + JWT    ┌──────────────────┐   pgx v5   ┌────────────┐
│ Flutter app │ ───────────────────▶ │ Go API (net/http)│ ─────────▶ │ PostgreSQL │
│ (emulator/  │ ◀─────────────────── │ ekpr_backend/    │            │  (Docker)  │
│  device)    │                      └──────────────────┘            └────────────┘
└─────────────┘        uploads/ berkas foto KTP/selfie/dokumen di server
```

- **Backend**: Go net/http `ServeMux` tanpa framework, satu paket per domain (`internal/<domain>/{model,store,handler}.go`), middleware `CORS → Recover → Logger → Auth(JWT) → routes`, rate limiter pada endpoint auth.
- **Frontend**: Flutter dengan lapisan baru `lib/core/{config,api_client,api}.dart`; `AppStore` tetap satu-satunya sumber data UI, kini diambil dari API dengan seed lokal sebagai fallback offline. UI yang sudah dibuat tidak diubah.

## Struktur repo

```
e_kpr/
├── lib/                      # Aplikasi Flutter
│   ├── core/                 # theme, format, models, store, config, api_client, api
│   ├── features/
│   │   ├── auth/             # splash, login, register, forgot
│   │   ├── user/             # home, kalkulator, kelayakan, dokumen, status, profil, ...
│   │   └── admin/            # dashboard, users, banks, news, komplain
│   └── widgets/
├── ekpr_backend/
│   ├── cmd/api/              # entrypoint server + wiring
│   ├── cmd/migrate/          # migrator sederhana (migrations/*.sql berurutan)
│   ├── internal/             # auth, httpx, files, verification, casefile,
│   │                         # notification, adminuser, dispute, bank, content,
│   │                         # checklist, category, profile, simulasi, home, calc
│   ├── migrations/           # 000 stub → 005 password_changed_at
│   ├── uploads/              # berkas unggahan (gitignored)
│   ├── Dockerfile            # image monolith: API + migrator
│   └── docker-compose.yml    # orkestrasi container api + container db
└── test/                     # test dart (store, format, model)
```

## Menjalankan (pengembangan)

Prasyarat: Go ≥1.25 (toolchain 1.27 via go.mod, hanya bila menjalankan backend di host), Docker, Flutter SDK, dan **JDK 17 atau 21** untuk build Android (JDK 25 belum didukung plugin Gradle Flutter saat ini; arahkan via `flutter config --jdk-dir "<path-jdk>"` atau `JAVA_HOME`).

### Cara utama: full stack lewat Docker Compose

Backend di-container sebagai monolith (satu container berisi API + migrator), compose mengorkestrasi container `api` dan container `db`:

```bash
cd ekpr_backend
cp .env.example .env          # lalu isi JWT_SECRET dan password seed
docker compose up -d --build  # db (healthcheck) -> api (migrasi otomatis lalu listen :8080)
docker compose logs -f api    # lihat migrasi & server
```

Container `api` otomatis: menunggu `db` healthy → menjalankan migrasi → menjalankan server. Berkas unggahan tersimpan di named volume `ekpr_uploads`, data DB di `ekpr_pgdata`.

### Cara alternatif: backend di host (untuk hot-reload kode)

```bash
cd ekpr_backend
docker compose up -d db
export DATABASE_URL='postgres://ekpr:ekpr@localhost:5433/ekpr?sslmode=disable'
export JWT_SECRET='acak-minimal-32-karakter-jangan-pakai-contoh-ini'
export ADMIN_SEED_PASSWORD='PasswordAdminKuat'
export DEMO_SEED_PASSWORD='PasswordDemoKuat'
go run ./cmd/migrate && go run ./cmd/api
```

### Aplikasi Flutter

```bash
cd ..
flutter pub get
flutter run   # emulator Android: base URL default http://10.0.2.2:8080 -> port host -> container api
```

Base URL bisa diganti saat build: `flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8080` (HP fisik di jaringan yang sama) atau `https://domainmu` untuk rilis.

### Build APK

```bash
flutter build apk --debug --dart-define=API_BASE_URL=http://<IP-server>:8080
# hasil: build/app/outputs/flutter-apk/app-debug.apk
```

Tanpa `--dart-define`, APK memakai default `http://10.0.2.2:8080` yang hanya berlaku di emulator Android.

### Akun demo

Seed **tanpa password** sampai env `ADMIN_SEED_PASSWORD`/`DEMO_SEED_PASSWORD` diisi saat API start (anti kredensial-default; temuan C1 pada audit internal). Dengan contoh env di atas: `admin@ekpr.id` / isi `ADMIN_SEED_PASSWORD`, `demo@ekpr.id` / isi `DEMO_SEED_PASSWORD`. Provisi idempotent: restart container tidak menimpa password yang sudah dirotasi.

Akun `demo@ekpr.id` berisi data contoh (pengajuan aktif, verifikasi menunggu, notifikasi). Batasan demo: fitur notaris masih memakai data contoh di dalam aplikasi dan belum terhubung backend.

## Troubleshooting umum

| Gejala                                            | Penyebab & solusi                                                                                                                                                               |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Perubahan kode backend tidak muncul               | Lupa `--build`: jalankan `docker compose up -d --build` (tanpa itu container masih memakai image lama).                                                                         |
| Build Android gagal cepat, pesan hanya versi Java | JDK terlalu baru (25). Pakai JDK 17/21: `flutter config --jdk-dir "<path-jdk>"`.                                                                                                |
| HP fisik tidak bisa konek ke API                  | Server dan HP harus satu Wi-Fi; izinkan port 8080 di Windows Firewall (atau matikan sementara untuk tes); pastikan pakai IP LAN server, bukan `10.0.2.2` (itu khusus emulator). |
| Data demo hilang setelah `docker compose down -v` | `-v` menghapus volume (database + berkas unggahan) permanen. Untuk sekadar mematikan, pakai `docker compose stop` lalu `docker compose start` — data tetap aman.                |
| Port 8080 sudah dipakai aplikasi lain             | Ubah pemetaan di `docker-compose.yml` (mis. `"9090:8080"`) lalu sesuaikan `API_BASE_URL`.                                                                                       |

## Verifikasi cepat

```bash
cd ekpr_backend
go test ./...        # unit + handler tests (butuh Docker DB untuk auth flow test)
go vet ./...
cd .. && flutter analyze && flutter test
```

E2E yang pernah dijalankan: register → login → verifikasi identitas → buat pengajuan → upload dokumen → admin memutuskan dokumen → stage maju → notifikasi masuk; alur admin kelola user/bank/berita/komplain. Rincian per modul ada di dokumen implementasi internal tim.

## Dokumentasi internal

Catatan teknis lengkap (referensi API, implementasi per modul, laporan audit keamanan) sengaja **tidak di-commit** dan dikecualikan lewat `.gitignore` karena memuat informasi sensitif (kredensial demo, temuan keamanan). Salinannya berputar di antara anggota tim secara pribadi. Panduan menjalankan cukup dari README ini; referensi endpoint ringkas ada di bagian contoh `curl` di [docs pribadi tim].

## Catatan produksi

Sebelum deploy publik: wajib TLS di depan API, build release dengan `--dart-define=API_BASE_URL=https://...`, `RESET_TOKEN_DEV_MODE=false`, `ADMIN_SEED_PASSWORD` kuat, dan keystore release sendiri. Rincian ada di dokumen audit internal tim.
