# Dibuang Sayang Mobile

Aplikasi mobile (Flutter) untuk **Dibuang Sayang**, platform penyelamat makanan berlebih (*surprise box*) yang mengurangi food waste dan menyediakan pilihan makanan terjangkau. Aplikasi ini adalah versi mobile dari situs web Django kelompok di Proyek Tengah Semester.

Proyek Akhir Semester - Pemrograman Berbasis Platform (CSGE602022), Fasilkom UI, Gasal 2026/2027. Kelompok E-03.

## Anggota Kelompok

| Nama | NPM |
| :--- | :--- |
| Kapitra Fachriza Utomo | 2506623231 |
| Muhammad Akbar Rinaldy | 2506586311 |
| Dyah Zhafira Wibowo | 2506623723 |
| Khansa Nathania Khairunnisa | 2506618061 |

## Deskripsi Aplikasi

**Dibuang Sayang** menghubungkan mitra restoran yang punya stok makanan berlebih dengan pembeli yang ingin makanan berkualitas dengan harga hemat. Pembeli memilih *surprise box*, melakukan reservasi, lalu mengambil pesanan di restoran memakai kode pickup. Mitra restoran menerima atau menolak pesanan dan memverifikasi kode pickup saat pembeli datang.

## Tautan

| Keperluan | Tautan |
| :--- | :--- |
| Situs web (PWS) | https://dyah-zhafira-dibuang-sayang.pws.cs.ui.ac.id |
| Repositori aplikasi Flutter | https://github.com/PBP-E-Kelompok-03/PBP-E-03-Mobile |
| Repositori Django | https://github.com/PBP-E-Kelompok-03/PBP-E-Kelompok-03 |
| Desain Figma | [Desain Figma - Dibuang Sayang Mobile](https://www.figma.com/design/48fKP28TcBghHzKF3TTgqu/PBP-Mobile?node-id=0-1&t=NBzfGPNA8b5vOkBU-1) |
| APK (Bitrise) | [Halaman instalasi Bitrise](https://app.bitrise.io/app/ffdc9bcc-45a1-4a73-aa14-dad05f29c893/installable-artifacts/84d80a96663eb938/public-install-page/7f78e4fb94117ba1d2a6f36eb9b16667) |
| APK (GitHub Release) | [Release v1.0.0](https://github.com/PBP-E-Kelompok-03/PBP-E-03-Mobile/releases/tag/v1.0.0) ([unduh APK langsung](https://github.com/PBP-E-Kelompok-03/PBP-E-03-Mobile/releases/download/v1.0.0/app-release.apk)) |
| Vidio Promosi | [Vidio promosi Dibuang Sayang](https://drive.google.com/file/d/15eX39dtmdryU3isWJ7E8ZxOHhfoBQ3Yh/view?usp=sharing) |

## Tangkapan Layar

### Umum

| Login konsumen | Login mitra |
| :--- | :--- |
| ![Halaman login konsumen](docs/screenshots/01-login-konsumen.png) | ![Halaman login mitra](docs/screenshots/02-login-mitra.png) |

| Register konsumen | Register mitra |
| :--- | :--- |
| ![Halaman register konsumen](docs/screenshots/03-register-konsumen.png) | ![Halaman register mitra](docs/screenshots/04-register-mitra.png) |

| Peta restoran | Halaman akun |
| :--- | :--- |
| ![Peta restoran](docs/screenshots/05-peta-restoran.png) | ![Halaman akun](docs/screenshots/06-akun.png) |

### Alur pembeli

| Beranda food & katalog | Detail restoran |
| :--- | :--- |
| ![Beranda food dan katalog restoran](docs/screenshots/07-beranda-food.png) | ![Detail restoran dan pilih paket](docs/screenshots/08-detail-restoran.png) |

| Ringkasan pembayaran & ulasan | Daftar pesanan |
| :--- | :--- |
| ![Ringkasan pembayaran dan ulasan restoran](docs/screenshots/09-detail-restoran-ringkasan.jpg) | ![Daftar pesanan menunggu](docs/screenshots/10-pesanan-menunggu.png) |

| Voucher reservasi | Riwayat pesanan |
| :--- | :--- |
| ![Voucher reservasi dengan kode pickup dan timer](docs/screenshots/11-voucher-reservasi.png) | ![Riwayat pesanan](docs/screenshots/12-riwayat-pesanan.png) |

| Pesanan selesai (kasih ulasan) | Form beri ulasan |
| :--- | :--- |
| ![Detail pesanan selesai dengan tombol kasih ulasan](docs/screenshots/13-pesanan-selesai-pembeli.png) | ![Form beri ulasan dan tag](docs/screenshots/14-beri-ulasan.jpg) |

| Daftar ulasan saya | |
| :--- | :--- |
| ![Daftar ulasan saya](docs/screenshots/15-ulasan-saya.png) | |

### Alur mitra restoran

| Restoran saya | Tambah paket |
| :--- | :--- |
| ![Restoran saya dan daftar surprise box](docs/screenshots/16-restoran-saya.png) | ![Form tambah paket surprise box](docs/screenshots/17-tambah-paket.png) |

| Verifikasi pickup mitra | Pesanan selesai (mitra) |
| :--- | :--- |
| ![Verifikasi kode pickup oleh mitra](docs/screenshots/18-verifikasi-pickup-mitra.png) | ![Pesanan selesai pada tampilan mitra](docs/screenshots/19-pesanan-selesai-mitra.png) |

## Modul dan Pembagian Kerja

| Modul | Anggota | Cakupan di aplikasi mobile |
| :--- | :--- | :--- |
| Food & Restaurant | Kapitra Fachriza Utomo | Daftar restoran, detail restoran, surprise box, mode mitra (CRUD) |
| Location & Map | Muhammad Akbar Rinaldy | Peta lokasi restoran, filter, lokasi perangkat, navigasi eksternal |
| Pick up / Order (+ Accounts) | Dyah Zhafira Wibowo | Login (termasuk Google), registrasi, pilih box, checkout dengan ringkasan dan konfirmasi, voucher kode pickup, ubah/batalkan/hapus pesanan, riwayat pesanan, kelola pesanan masuk (mitra) |
| Review / Rating | Khansa Nathania Khairunnisa | Rating, ulasan, tag, balasan mitra |

## Peran Pengguna

- **Pembeli**: login atau daftar (bisa dengan Google di Android), memilih surprise box, memesan, melihat voucher dan kode pickup, mengubah jumlah atau membatalkan pesanan yang masih pending, menghapus pesanan batal atau kedaluwarsa dari riwayat, memberi ulasan setelah pesanan selesai.
- **Mitra Restoran**: mengelola restoran dan box, melihat pesanan masuk, menerima atau menolak pesanan, menyelesaikan pesanan dengan mencocokkan kode pickup, membalas ulasan.

## Dataset (Dummy Data)

Aplikasi mobile tidak menyimpan data sendiri, sehingga dummy data berada di repositori Django:

- [fixtures/dummy_data.json](https://github.com/PBP-E-Kelompok-03/PBP-E-Kelompok-03/blob/main/fixtures/dummy_data.json): dataset awal.
- [fixtures/dummy_data_sample.json](https://github.com/PBP-E-Kelompok-03/PBP-E-Kelompok-03/blob/main/fixtures/dummy_data_sample.json): contoh data.
- `python manage.py seed_food` dan `python manage.py seed_demo`: perintah untuk mengisi database.

## Arsitektur Aplikasi

```
lib/
  core/        tema (satu palet warna), formatters, status pesanan, helper UI dan pesan error
  models/      model Dart hasil pemetaan JSON (Order, Box, Restaurant, Review)
  providers/   state bersama (OrderProvider)
  services/    lapisan API (AuthService, OrderService, FoodService, ReviewService) dan cache offline
  screens/     halaman
  widgets/     widget kustom yang dipakai ulang
  features/    modul mandiri (location_map: models, services, logic, widgets)
  config.dart  baseUrl dan ekspor core
```

- **State management**: `provider`. `CookieRequest` dibagikan lewat `Provider`, state pesanan lewat `OrderProvider` (`ChangeNotifier`).
- **Autentikasi**: sesi (cookie) lewat `pbp_django_auth`, sama dengan situs web Django, sehingga akun yang sama bisa dipakai di web dan mobile.
- **Navigasi**: rute bernama (`onGenerateRoute` di `lib/core/app_routes.dart`) untuk alur akun dan pesanan, dengan transisi yang sama di semua platform. Alur berlapis: halaman, lalu provider atau service, lalu API.
- **Tema**: satu palet hijau dan oranye mengikuti desain Figma, didefinisikan di `lib/core/app_theme.dart` dan dipakai semua modul.

### Fitur lanjutan modul Pick up / Order

- Optimistic UI dengan rollback jika server menolak (batal, terima, tolak, ubah jumlah, hapus).
- Cache offline: daftar pesanan terakhir tetap tampil saat jaringan terputus, disimpan per akun.
- Pencarian dengan debounce, filter status, geser untuk membatalkan atau menghapus pesanan.
- Checkout dengan pengatur jumlah, ringkasan pembayaran, dan dialog konfirmasi.
- Animasi transisi gambar box (`Hero`) dan perubahan total harga (`AnimatedSwitcher`).
- Tampilan dua panel otomatis pada layar lebar (tablet).
- Login Google dan opsi "Ingat saya".

## Alur Integrasi Data dengan Situs Web (PWS)

Aplikasi tidak menyimpan data sendiri. Semua data berasal dari situs Django (PWS) melalui web service Django REST Framework:

1. Aplikasi Flutter mengirim request HTTP (`CookieRequest`) ke endpoint milik situs Django. Sesi login disimpan lewat cookie.
2. Django memproses request (validasi, aturan stok, cek peran), mengakses database, lalu mengembalikan respons **JSON**.
3. Aplikasi memetakan JSON ke model Dart dan menampilkannya dengan widget.
4. Aksi pengguna (pesan, batalkan, terima, selesaikan, ulas) memanggil endpoint `POST` secara asinkron. Data yang berubah di aplikasi ikut berubah di situs web, begitu juga sebaliknya.

### Kontrak API

- Respons sukses berupa JSON. Daftar dibungkus kunci modul (`restaurants`, `reviews`) atau berupa list langsung (`orders`, `boxes`).
- Respons gagal membawa pesan pada kunci `error`, `message`, atau `detail`. Seluruh aplikasi membaca pesan ini lewat satu helper, `errorMessage()` di `lib/core/ui_helpers.dart`, sehingga pesan error tampil seragam.
- Semua modul memakai sesi cookie yang sama dan endpoint `POST` untuk aksi yang mengubah data.
- API akun dan pesanan memakai penanganan error global di Django serta *rate limiting*: login, daftar, dan login Google dibatasi 10 percobaan per 5 menit, verifikasi kode pickup 30 per 5 menit.

Endpoint modul Pick up / Order:

| Method | Endpoint | Fungsi |
| :--- | :--- | :--- |
| POST | `/api/auth/register/` | Daftar akun |
| POST | `/api/auth/login/` | Login |
| POST | `/api/auth/google/` | Login Google dengan `id_token` (Android) |
| POST | `/api/auth/logout/` | Logout |
| GET | `/api/auth/me/` | Data pengguna login |
| GET | `/api/order/boxes/` | Daftar surprise box yang tersedia |
| GET | `/api/order/orders/` | Daftar pesanan (pembeli: miliknya, mitra: restorannya) |
| POST | `/api/order/orders/` | Buat pesanan |
| GET | `/api/order/orders/<id>/` | Detail pesanan |
| POST | `/api/order/orders/<id>/cancel/` | Pembeli membatalkan pesanan |
| POST | `/api/order/orders/<id>/ubah/` | Pembeli mengubah jumlah pesanan pending |
| POST | `/api/order/orders/<id>/hapus/` | Pembeli menghapus pesanan batal atau kedaluwarsa |
| POST | `/api/order/orders/<id>/confirm/` | Mitra menerima pesanan |
| POST | `/api/order/orders/<id>/reject/` | Mitra menolak pesanan |
| POST | `/api/order/orders/<id>/complete/` | Mitra menyelesaikan pesanan dengan kode pickup |

Endpoint modul lain: `/food/api/...` (restoran dan box), `/api/review/reviews/...` (ulasan).

## Menjalankan Aplikasi

1. Pastikan Flutter 3.47.9 (sama dengan CI), lalu jalankan `flutter pub get`.
2. Untuk memakai server PWS, cukup `flutter run`. `baseUrl` bawaan sudah mengarah ke PWS.
3. Untuk server lokal: jalankan `python manage.py runserver` (tambahkan `10.0.2.2` ke `ALLOWED_HOSTS`), lalu `flutter run --dart-define=BASE_URL=http://10.0.2.2:8000`.
4. Tes dan analisis: `flutter analyze` dan `flutter test` (keduanya dijalankan otomatis oleh GitHub Actions).
5. Build APK: `flutter build apk --release`.

## Memasang APK

1. Buka salah satu tautan APK di bagian [Tautan](#tautan) lewat HP Android.
2. Unduh dan pasang. Izinkan instalasi dari sumber tidak dikenal jika diminta.
3. Pastikan HP terhubung ke internet karena semua data diambil dari PWS.

## Alur Git

Setiap anggota bekerja di branch modulnya, lalu digabung ke `main` lewat Pull Request. Pesan commit mengikuti Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `refactor:`). CI (`flutter analyze` dan `flutter test`) berjalan di setiap PR.

## AI Disclosure

### Modul Pick up Order + Accounts (Dyah Zhafira)

**Tools:** Claude 
Notes: https://claude.ai/share/bec68e9f-65b5-42dc-95e7-79722b6273a5 

**Tujuan:** membantu memberi template unit test, memeriksa kesesuaian endpoint dan format JSON Flutter dengan Django, merapikan struktur kode modul, serta menyusun checklist rubrik dan draft README.

#### Rangkuman AI
| # | Bantuan AI | Kekurangan AI |
| :-- | :--- | :--- |
| 1 | Checklist tugas dari spesifikasi dan panduan langkah Checkpoint 1 (setup DRF, kerangka Flutter). | Tidak melihat repo Django, sehingga URL endpoint dan struktur response di contoh kode hanya tebakan dan harus disesuaikan manual. |
| 2 | Review `order_list.dart`, model `Order`, dan `serializers.py`: field FK, pagination, field nullable, Decimal sebagai string, risiko CSRF pada POST. | Tidak menjalankan aplikasi atau tes, jadi temuan berupa analisis kode, bukan hasil uji. |
| 3 | Contoh kode `Box`, `OrderCard`, `BoxListPage`, `CheckoutPage`, `OrderDetailPage` beserta alur halamannya. | Kode akhir di repo berbeda dari contoh (nama field, penanganan error, tampilan), karena disesuaikan manual dengan backend. |
| 4 | Audit isi folder repo Flutter: daftar yang sudah dan belum selesai, serta langkah tes APK, GitHub Release, dan Bitrise. | Tidak bisa memverifikasi sisi Django, deploy PWS, maupun konfigurasi Bitrise. |


#### Keterbatasan yang masih ada
- Format JSON antar modul belum sepenuhnya seragam di sisi server (ada yang dibungkus kunci modul, ada yang berupa list langsung).

### Modul Food & Restaurant (Kapitra Fachriza Utomo)

**AI Tools:** Antigravity / Gemini  
*Catatan:* Antigravity tidak menyediakan tautan *share chat* publik seperti platform web; seluruh eksekusi dikerjakan melalui rencana bertahap (*action plan*) dan diverifikasi langsung pada repositori lokal serta hasil build APK/Web.

**Tujuan:** Membantu perancangan dan implementasi modul Food & Restaurant di Flutter (`FoodHomePage`, `RestaurantDetailPage`, `MyRestaurantsPage`, form CRUD mitra), penyelarasan endpoint JSON Django (`food/views.py`, `food/api_client.py`), penanganan gambar lintas platform (`FoodImage` & `proxy-image`), serta penyusunan unit/widget/integration test dan dokumentasi `README.md`.

#### Rangkuman AI

| # | Bantuan AI | Keterbatasan & Penyesuaian Manual |
| :-- | :--- | :--- |
| 1 | Merancang arsitektur model/service (`Restaurant`, `Box`, `FoodService`), desain tokens (`app_theme.dart`, `formatters.dart`), serta tampilan `FoodHomePage` dan `RestaurantDetailPage` sesuai Figma. | Perlu penyesuaian manual agar tetap kompatibel dengan modul tim lain (mempertahankan tab default `_index = 2` pada `HomePage` untuk `location_map_test.dart`, perbaikan overlap hero menggunakan `Stack`, serta ukuran hit-target stepper). |
| 2 | Membangun fitur Mode Mitra (`MyRestaurantsPage`, `RestaurantFormPage`, `SurpriseBoxFormPage`) lengkap dengan validasi input dan widget test (`partner_food_test.dart`). | Penggunaan awal `ListView` di halaman form membuat field ter-*unmount* saat di-scroll selama pengujian sehingga validasi tidak menyeluruh; diubah manual menjadi `SingleChildScrollView` + `Column`. |
| 3 | Mengatasi error CORS gambar eksternal pada Flutter Web melalui endpoint `GET /food/api/proxy-image/` (anti-SSRF, validasi IP global, batas 5 MB, blokir SVG) dan helper `resolveNetworkImageUrl()` di `FoodImage` (mendukung URL HTTP maupun Data URI Base64). | Memastikan pemisahan `kIsWeb` di sisi klien agar build Android tetap memuat gambar secara langsung tanpa proxy, serta membatasi redirect dan tipe MIME di sisi server. |
| 4 | Memperbaiki konflik merge pada header `FoodHomePage` setelah penggabungan PR modul lain, menulis integration test lintas tab (`food_integration_test.dart`), serta menyusun galeri screenshot aplikasi Android di `README.md`. | Karena kendala izin symlink Windows saat `flutter pub get`, analisis (`flutter analyze --no-pub`) dan pengujian (`flutter test --no-pub`) lokal serta build web/APK diverifikasi ulang secara bertahap. |

#### Strategi Penggunaan dan Validasi
- Membagi pengerjaan menjadi 6 tahap terstruktur (API backend → model/service → Beranda Food → Detail Restoran → Partner Mode CRUD → integrasi navigasi & CI).
- Menjalankan validasi otomatis setelah setiap perubahan: `flutter analyze`, `flutter test` (`food_models_test.dart`, `food_home_page_test.dart`, `restaurant_detail_page_test.dart`, `partner_food_test.dart`, `food_integration_test.dart`), dan `python manage.py test food` (35 test).
- Menguji alur pembeli dan mitra secara end-to-end di browser (Flutter Web dengan backend lokal) serta memverifikasi tampilan langsung di perangkat Android yang terhubung ke PWS.

#### Keterbatasan yang Masih Ada
- Beberapa restoran dan paket masih memakai URL gambar CDN eksternal (Pinterest), sehingga render di Flutter Web bergantung pada endpoint proxy `/food/api/proxy-image/` dan ketersediaan CDN tersebut.
- Opsi `Bawa wadah sendiri` pada layar detail restoran masih bersifat preferensi tampilan lokal di aplikasi karena model `Order` di backend belum menyimpan kolom catatan/eco-points.

### Modul LocationMap (Muhammad Akbar Rinaldy)

**AI Tools:** ChatGPT / OpenAI Codex

*Catatan:* AI digunakan sebagai sarana konsultasi teknis, referensi implementasi, serta pendukung debugging dan pengujian. Hasil saran AI disesuaikan dengan struktur proyek dan kebutuhan integrasi antarmodul.

**Tujuan:** Membantu memahami dan mengevaluasi implementasi LocationMap berbasis OpenStreetMap pada Flutter, integrasi API Django, pengelolaan lokasi pengguna, mekanisme pencarian dan filter restoran, serta pengujian kompatibilitas dengan modul lainnya.

#### Rangkuman AI

| # | Bantuan AI | Keterbatasan & Penyesuaian Manual |
| :-- | :--- | :--- |
| 1 | Memberikan referensi penggunaan `flutter_map` dan OpenStreetMap, termasuk pengelolaan marker restoran serta pengambilan data lokasi melalui Django API. | Implementasi perlu disesuaikan dengan struktur data restoran, koordinat yang tersedia, serta arsitektur aplikasi Flutter. Penanganan loading, error, dan data kosong juga diselaraskan dengan kebutuhan aplikasi. |
| 2 | Membantu memahami penggunaan `geolocator`, mekanisme permission lokasi, perhitungan jarak, dan penerapan filter radius. | Perlu penyesuaian terhadap kondisi GPS perangkat, penolakan izin lokasi, serta konsistensi penghitungan jarak. Perilaku GPS pada perangkat Android masih memerlukan validasi langsung. |
| 3 | Memberikan masukan terkait logika pencarian restoran dan makanan, filter harga, serta ketersediaan stok berdasarkan data dari modul Food & Restaurant. | Logika filter disesuaikan dengan relasi restoran dan paket makanan agar kombinasi filter menghasilkan data yang relevan. Integrasi antarmodul memerlukan penyelarasan ID restoran dan struktur respons API. |
| 4 | Membantu mengidentifikasi penyebab error integrasi, memberikan referensi pengujian Flutter, serta mengevaluasi navigasi dari LocationMap menuju katalog makanan. | Diperlukan penyesuaian routing, konfigurasi backend, dan test harness setelah penggabungan modul. Hasil automated testing tetap perlu dilengkapi dengan pengujian aplikasi secara langsung. |

#### Strategi Penggunaan dan Validasi

- Menggunakan AI sebagai referensi tambahan dalam memahami dokumentasi `flutter_map`, `geolocator`, dan integrasi REST API.
- Mengembangkan modul secara bertahap, mulai dari tampilan peta dan marker, integrasi lokasi pengguna, hingga pencarian dan filter restoran.
- Memanfaatkan AI untuk mendiskusikan alternatif solusi ketika ditemukan kendala teknis atau ketidaksesuaian integrasi antarmodul.
- Melakukan pemeriksaan kode menggunakan `flutter analyze` dan pengujian melalui `flutter test`, termasuk unit, widget, dan integration test yang relevan.
- Melakukan pengujian awal integrasi Flutter Web dengan Django lokal untuk memeriksa konektivitas API dan tampilan aplikasi.
- Meninjau kembali kesesuaian implementasi dengan kebutuhan fitur dan perubahan repository kelompok.

#### Keterbatasan yang Masih Ada

- Pengujian GPS dan permission lokasi pada Android Emulator atau perangkat fisik masih perlu dilengkapi untuk memastikan perilaku fitur di lingkungan mobile.
- Hasil marker, pencarian, dan filter bergantung pada ketersediaan data restoran, koordinat, serta paket makanan dari backend.
- Integrasi navigasi dari PickupOrder ke LocationMap masih membutuhkan penyelarasan identitas restoran.
- Pembaruan backend dan perubahan modul lain dapat memerlukan penyesuaian tambahan pada integrasi API serta pengujian regresi.

### Modul Review & Rating (Khansa Nathania Khairunnisa)

**AI Tools:** ChatGPT

**Notes:**
- [Percakapan terkait integrasi dan penyempurnaan modul ReviewRating](https://chatgpt.com/share/6b194ada-4ce4-83ec-8af9-d41675fc0626)

**Tujuan:** Membantu mengidentifikasi dan menyelesaikan kendala integrasi modul Review & Rating pada Flutter dengan Django REST Framework (DRF), memperbaiki sinkronisasi data ulasan dan rating, serta menyesuaikan tampilan aplikasi dengan desain dan kebutuhan integrasi antarmodul.

#### Rangkuman AI

| # | Bantuan AI | Keterbatasan & Penyesuaian Manual |
| :-- | :--- | :--- |
| 1 | Membantu mengidentifikasi penyebab keterlambatan sinkronisasi data rating dan ulasan antara halaman Ulasan Saya, daftar restoran, dan detail restoran, termasuk kemungkinan permasalahan pada mekanisme refresh dan caching backend. | Analisis awal hanya berdasarkan tangkapan layar sehingga diperlukan pemeriksaan source code Flutter dan Django untuk menentukan penyebab permasalahan. |
| 2 | Memberikan alternatif solusi berupa invalidasi cache pada backend setelah operasi pembuatan, pengeditan, penghapusan, dan pemberian balasan ulasan. | Implementasi perlu disesuaikan dengan mekanisme caching yang digunakan pada repository Django. |
| 3 | Membantu mengintegrasikan tag ulasan pada API detail restoran, model Dart, serta tampilan `RestaurantDetailPage` dan `ReviewListPage`. | Kode yang diberikan AI perlu disesuaikan kembali dengan desain aplikasi dan struktur kode anggota kelompok lainnya agar tidak mengganggu fungsi yang sudah tersedia. |
| 4 | Memberikan masukan terkait penyesuaian tampilan halaman ulasan, penggunaan custom `SnackBar`, serta penyelesaian kendala saat menjalankan Flutter Web dan Android Emulator. | Beberapa saran AI belum sepenuhnya sesuai dengan desain yang diinginkan sehingga diperlukan penyesuaian kembali terhadap komponen UI dan konfigurasi aplikasi. |
| 5 | Memberikan panduan pengelolaan Git, termasuk commit, push, pull request, dan sinkronisasi perubahan antarmodul. | Perintah Git perlu disesuaikan dengan kondisi branch dan perubahan pada repository lokal untuk menghindari konflik atau hilangnya perubahan kode. |

#### Strategi Penggunaan dan Validasi

- Menggunakan AI sebagai referensi teknis dalam memahami integrasi REST API, pengelolaan cache, dan mekanisme pengambilan data pada Flutter.
- Meninjau dan menyesuaikan kode yang diberikan AI dengan struktur repository, desain Figma, dan kebutuhan integrasi antarmodul.
- Memeriksa request HTTP dan data pada database Django untuk memastikan data ulasan berhasil dikirim dan disimpan melalui API.
- Memeriksa kesesuaian tampilan dan konsistensi data ulasan secara langsung pada aplikasi.
- Meninjau perubahan kode sebelum melakukan commit dan push untuk menjaga kompatibilitas dengan modul anggota kelompok lainnya.

#### Keterbatasan yang Masih Ada

- Sinkronisasi data ulasan bergantung pada mekanisme refresh aplikasi, pengelolaan cache backend, dan konektivitas API.
- Perubahan pada modul PickupOrder dan FoodRestaurant dapat memerlukan penyesuaian tambahan terhadap integrasi ReviewRating.
- Solusi yang diberikan AI tidak selalu sesuai dengan kondisi aktual repository sehingga tetap memerlukan pemeriksaan dan penyesuaian secara manual.
