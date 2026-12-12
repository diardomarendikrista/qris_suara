# SuaraQRIS (`qris_suara`)

**Mobile QRIS Soundbox & Voice Bookkeeping**  
Mata Kuliah: Mobile Application Development
Oleh: Diardo Marendi Krista (0706012424024)

---

## Deskripsi Singkat

**SuaraQRIS** adalah aplikasi mobile untuk membantu pedagang UMKM memantau pembayaran QRIS Statis secara real-time dan mencatat barang yang terjual dengan cepat tanpa harus mengetik manual.

Aplikasi ini menerapkan pola arsitektur **MVVM (Model-View-ViewModel)** menggunakan `provider` (`ChangeNotifier` & `Consumer`) serta penyimpanan lokal **SQLite (`sqflite`)** dan **SharedPreferences**.

---

## Tampilan Aplikasi (Screenshots)

| Halaman Kasir | Input Barang & Cek Selisih | Dikte Barang (Placeholder) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/cashier.jpg" width="240" /> | <img src="docs/screenshots/form-input.jpg" width="240" /> | <img src="docs/screenshots/stt.jpg" width="240" /> |

---

## Overview Arsitektur MVVM & Komponennya

Pola **MVVM** memisahkan aplikasi menjadi tiga lapisan utama agar kode modular, mudah dirawat, dan terhindar dari penumpukan logika di UI:

1. **Model (`mobile/lib/models/` & `mobile/lib/repositories/`)**

   - **Entities**:
     - `QrisTransaction` (`qris_transaction.dart`): Merepresentasikan transaksi QRIS masuk beserta kalkulasi bisnis inti seperti `itemsTotal` dan pengecekan selisih nominal (`discrepancy` / $\Delta = \text{grossAmount} - \sum(\text{qty} \times \text{unitPrice})$).
     - `SoldItem` (`sold_item.dart`): Merepresentasikan item barang terjual pada transaksi.
     - `AppSettings` (`app_settings.dart`): Menyimpan konfigurasi `geminiApiKey` dan status `isCashierModeActive`.
   - **Repositories (CRUD)**:
     - `TransactionRepository` (`transaction_repository.dart`) & `DatabaseHelper` (`database_helper.dart`): Menangani operasi Create, Read (termasuk filter tanggal), Update daftar barang, dan Delete transaksi di SQLite lokal.
     - `SettingsRepository` (`settings_repository.dart`): Menyimpan dan membaca pengaturan aplikasi via `shared_preferences`.

2. **ViewModel (`mobile/lib/viewmodels/`)**

   - `CashierViewModel` (`extends ChangeNotifier`): Mengelola daftar transaksi hari ini, status Mode Jaga Kasir (Wakelock), antrean suara `flutter_tts` Soundbox, simulasi QRIS masuk, serta aksi simpan barang.
   - `HistoryViewModel` (`extends ChangeNotifier`): Mengelola daftar riwayat penjualan, filter tanggal, total omzet terfilter, dan penghapusan transaksi.
   - `SettingsViewModel` (`extends ChangeNotifier`): Mengelola pemuatan dan penyimpanan `GEMINI_API_KEY`.

3. **View (`mobile/lib/views/` & `mobile/lib/widgets/`)**
   - `MainShellPage`: Navigasi utama 3 tab (**Kasir**, **Riwayat**, **Pengaturan**).
   - `CashierPage`: Menggunakan `Consumer<CashierViewModel>` untuk menampilkan toggle Mode Kasir, ringkasan omzet/selisih, dan daftar `TransactionCard`.
   - `ItemFormPage`: Form input & validasi barang terjual beserta preview perhitungan selisih ($\Delta$) dan dialog konfirmasi sebelum disimpan melalui `CashierViewModel`.
   - `HistoryPage`: Menggunakan `Consumer<HistoryViewModel>` untuk melihat riwayat transaksi dengan filter tanggal.
   - `SettingsPage`: Menggunakan `Consumer<SettingsViewModel>` untuk mengatur `GEMINI_API_KEY` secara dinamis.

---

## Struktur Folder (`mobile/lib/`)

```text
mobile/lib/
├── main.dart                         # MultiProvider setup & MaterialApp
├── models/
│   ├── app_settings.dart
│   ├── qris_transaction.dart
│   └── sold_item.dart
├── repositories/
│   ├── database_helper.dart
│   ├── settings_repository.dart
│   └── transaction_repository.dart
├── utils/
│   └── currency_formatter.dart
├── viewmodels/
│   ├── cashier_viewmodel.dart
│   ├── history_viewmodel.dart
│   └── settings_viewmodel.dart
├── views/
│   ├── cashier_page.dart
│   ├── history_page.dart
│   ├── item_form_page.dart
│   ├── main_shell_page.dart
│   └── settings_page.dart
└── widgets/
    └── transaction_card.dart
```

---

## Skema Penyimpanan Lokal

### 1. SQLite (`suara_qris.db`) - Relasi 1-to-Many

**Tabel `transactions`**

| Kolom          | Tipe               | Keterangan                                     |
| :------------- | :----------------- | :--------------------------------------------- |
| `id`           | `TEXT PRIMARY KEY` | ID transaksi (contoh: `QRIS-001`)              |
| `gross_amount` | `INTEGER NOT NULL` | Nominal uang QRIS masuk                        |
| `issuer`       | `TEXT NOT NULL`    | Sumber pembayaran (GoPay, Dana, OVO, BCA QRIS) |
| `timestamp`    | `TEXT NOT NULL`    | Waktu transaksi (ISO-8601)                     |

**Tabel `sold_items`**

| Kolom            | Tipe                                | Keterangan                                              |
| :--------------- | :---------------------------------- | :------------------------------------------------------ |
| `id`             | `INTEGER PRIMARY KEY AUTOINCREMENT` | ID unik item                                            |
| `transaction_id` | `TEXT NOT NULL`                     | Foreign Key ke `transactions(id)` (`ON DELETE CASCADE`) |
| `name`           | `TEXT NOT NULL`                     | Nama barang                                             |
| `qty`            | `INTEGER NOT NULL`                  | Jumlah barang                                           |
| `unit_price`     | `INTEGER NOT NULL`                  | Harga satuan                                            |
| `category`       | `TEXT NOT NULL`                     | Kategori barang (opsional, boleh kosong)                |
| `note`           | `TEXT NOT NULL`                     | Catatan tambahan (opsional)                             |

### 2. SharedPreferences

- `gemini_api_key`: menyimpan Google Gemini API Key secara dinamis.
- `cashier_mode_active`: menyimpan status toggle Mode Jaga Kasir (Wakelock).

---

## Cara Menjalankan Aplikasi

1. Pastikan Flutter SDK sudah terinstal dan emulator/perangkat fisik terhubung.
2. Masuk ke folder `mobile`:
   ```bash
   cd mobile
   ```
3. Unduh semua dependency:
   ```bash
   flutter pub get
   ```
4. Jalankan aplikasi:
   ```bash
   flutter run
   ```

---

## Unit & Widget Testing (AFL 3)

Pengujian otomatis ditulis menggunakan paket `flutter_test` dengan pola **Arrange – Act – Assert** di folder `mobile/test/` untuk menguji logika bisnis inti dan komponen UI secara terisolasi:

| File Test | Fitur / Komponen yang Diuji | Logika yang Diverifikasi |
| :--- | :--- | :--- |
| `mobile/test/qris_transaction_test.dart` | `QrisTransaction` | Perhitungan `itemsTotal`, status pencatatan (`isRecorded`), deteksi selisih nominal (`discrepancy`, `hasDiscrepancy`, `isUnderpaid`) untuk kasus kurang bayar, pas bayar, lebih bayar, transaksi kosong, serta serialisasi `toMap`/`fromMap`. |
| `mobile/test/sold_item_test.dart` | `SoldItem` | Perhitungan `subtotal` (`qty * unitPrice`), konversi `toMap`/`fromMap` (termasuk nilai default field opsional), dan `copyWith`. |
| `mobile/test/currency_formatter_test.dart` | `CurrencyFormatter` | Pemformatan angka integer menjadi string mata uang Rupiah (`Rp 0`, ribuan, dan jutaan) dengan pemisah titik lokal Indonesia. |
| `mobile/test/app_settings_test.dart` | `AppSettings` | Validasi ketersediaan API Key (`hasGeminiApiKey`) pada input kosong/spasi vs terisi, serta pembaruan status `isCashierModeActive` melalui `copyWith`. |
| `mobile/test/transaction_card_test.dart` | `TransactionCard` (Widget Test) | Render kartu transaksi pada status belum dicatat, kurang bayar, dan nominal sesuai, serta verifikasi interaksi tombol `Input Manual` dan tombol suara TTS. |

### Menjalankan Pengujian

```bash
cd mobile
flutter test
```

---

## Refleksi

Melalui tugas ini, saya mempelajari bagaimana pola arsitektur MVVM (Model-View-ViewModel) memisahkan tampilan UI dari logika bisnis dan pengelolaan data di Flutter. Sebelumnya, pengelolaan daftar transaksi, pembaruan form, dan status Mode Jaga Kasir dilakukan langsung di dalam `StatefulWidget` menggunakan `setState()`, sehingga kode UI menjadi menumpuk dan sulit dimaintenance apabila sudah besar. Dengan memisahkan entity serta operasi CRUD SQLite ke layer Model dan Repository, lalu menghubungkannya ke UI lewat `ChangeNotifier` dan widget `Consumer` dari package `provider`, setiap halaman menjadi jauh lebih rapi dan terstruktur.

Tantangan yang telah saya hadapi adalah menjaga sinkronisasi data antar halaman, misalnya memastikan perubahan atau penghapusan transaksi di tab Riwayat langsung terbaca di tab Kasir, serta menangani plugin spesifik perangkat seperti `wakelock_plus` dan `flutter_tts` secara aman. Menjadikan Repository lokal sebagai "single source of truth" berhasil menyelesaikan masalah sinkronisasi tersebut dan menyiapkan struktur kode untuk integrasi Speech-to-Text, Gemini API, dan webhook Midtrans pada tahap berikutnya.
