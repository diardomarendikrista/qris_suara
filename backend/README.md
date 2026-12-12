# Backend SuaraQRIS (`backend/`)

Server **Node.js + Hono** untuk menerima webhook pembayaran **Midtrans** (validasi signature SHA-512) dan meneruskannya sebagai *push notification* ke aplikasi Flutter melalui **Firebase Cloud Messaging (FCM)** topik `qris_alerts`.

---

## 1. Persiapan Environment (`.env`)

Salin file template `.env.example` menjadi `.env`:

```bash
cp .env.example .env
```

Isi variabel di `backend/.env`:

```env
PORT=4029
MIDTRANS_SERVER_KEY=SB-Mid-server-xxxxxxxxxxxxxxxxxxxx
FIREBASE_SERVICE_ACCOUNT_PATH=service-account.json
FCM_TOPIC=qris_alerts
```

> **Penting:** File `.env` dan `service-account.json` sudah masuk `.gitignore` dan **tidak boleh di-push ke GitHub**.

---

## 2. Cara Mengambil `FIREBASE_SERVICE_ACCOUNT_PATH`

1. Buka [Firebase Console](https://console.firebase.google.com/) dan pilih project Anda.
2. Klik ikon **gerigi (Project Settings)** di kiri atas → buka tab **Service accounts**.
3. Klik tombol **Generate new private key** lalu konfirmasi untuk mengunduh file `.json`.
4. Pindahkan file tersebut ke dalam folder `backend/` dan ubah namanya menjadi `service-account.json` (sehingga path-nya `backend/service-account.json`).
5. Pastikan di `backend/.env` tertulis:
   ```env
   FIREBASE_SERVICE_ACCOUNT_PATH=service-account.json
   ```

*(Jika file `service-account.json` belum tersedia, backend tetap bisa dijalankan dalam mode **dry-run** dan hanya mencetak payload FCM ke terminal.)*

---

## 3. Cara Mengambil `MIDTRANS_SERVER_KEY`

1. Login ke [Midtrans Dashboard](https://dashboard.midtrans.com/) dan pastikan mode **Sandbox** aktif (untuk pengembangan/testing).
2. Buka menu **Settings** → **Access Keys** → klik **Generate Server Key** (atau salin Server Key yang sudah ada).
3. Jika membuat key baru, atur **Permissions** berikut:
   - **Core API:** `Write`
   - **Snap Checkout / Payment Link / Invoicing / Subscriptions:** `None` (atau `Read` sesuai kebutuhan)
   - **Capability:** `None` semua
   - **Expiry date:** `No expiry`
4. Salin **Server Key** (diawali `SB-Mid-server-...` untuk Sandbox) ke `MIDTRANS_SERVER_KEY` di `backend/.env`.

### Catatan Testing QRIS di Sandbox
- **QRIS Statis fisik** hanya tersedia di akun **Production** setelah verifikasi merchant resmi.
- Untuk pengujian di mode **Sandbox**, gunakan **Midtrans Simulator** (`simulator.sandbox.midtrans.com`) untuk transaksi Core API/Snap agar Midtrans mengirim webhook ke `/webhook/midtrans`, atau gunakan endpoint lokal `POST /simulate-qris`.

---

## 4. Menjalankan Server & Endpoint

```bash
cd backend
npm install
node index.js
```

Daftar endpoint yang tersedia:
- `GET /health` — mengecek status server dan kesiapan Firebase Admin SDK.
- `POST /webhook/midtrans` — menerima webhook Midtrans, memvalidasi `signature_key` (SHA-512), lalu mengirim notifikasi ke topik FCM `qris_alerts` saat status `settlement`/`capture`.
- `POST /simulate-qris` — simulasi lokal untuk mengirim notifikasi QRIS ke topik FCM tanpa melalui Midtrans.
