require('dotenv').config({ override: true });

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { Hono } = require('hono');
const { serve } = require('@hono/node-server');
const { initializeApp, cert } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');

const app = new Hono();
const PORT = Number(process.env.PORT || 4029);
const MIDTRANS_SERVER_KEY = process.env.MIDTRANS_SERVER_KEY || '';
const FCM_TOPIC = process.env.FCM_TOPIC || 'qris_alerts';
const FORWARD_WEBHOOK_URL = (process.env.FORWARD_WEBHOOK_URL || '').trim();

// Inisialisasi Firebase Admin SDK jika file service account tersedia.
let firebaseReady = false;
const serviceAccountPath = path.resolve(
  __dirname,
  process.env.FIREBASE_SERVICE_ACCOUNT_PATH || 'service-account.json'
);

if (fs.existsSync(serviceAccountPath)) {
  const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
  initializeApp({
    credential: cert(serviceAccount),
  });
  firebaseReady = true;
  console.log('[FCM] Firebase Admin SDK berhasil diinisialisasi.');
} else {
  console.warn(
    `[FCM] File service account tidak ditemukan di ${serviceAccountPath}. Mode dry-run aktif.`
  );
}

/**
 * Memvalidasi signature webhook Midtrans menggunakan SHA-512:
 * SHA512(order_id + status_code + gross_amount + ServerKey)
 */
function isValidMidtransSignature(payload) {
  if (!MIDTRANS_SERVER_KEY) return false;
  const raw = `${payload.order_id}${payload.status_code}${payload.gross_amount}${MIDTRANS_SERVER_KEY}`;
  const expected = crypto.createHash('sha512').update(raw).digest('hex');
  return expected === payload.signature_key;
}

/**
 * Mengirim push notification QRIS masuk ke topik FCM `qris_alerts`.
 */
async function sendQrisFcmAlert({ orderId, grossAmount, issuer }) {
  const message = {
    topic: FCM_TOPIC,
    notification: {
      title: 'Pembayaran QRIS Masuk',
      body: `Uang masuk Rp ${Number(grossAmount).toLocaleString('id-ID')} via ${issuer}`,
    },
    data: {
      order_id: String(orderId),
      gross_amount: String(grossAmount),
      issuer: String(issuer),
    },
  };

  if (!firebaseReady) {
    console.log('[FCM Dry-Run] Payload yang akan dikirim:', message);
    return { dryRun: true, message };
  }

  const responseId = await getMessaging().send(message);
  return { dryRun: false, responseId };
}

/**
 * Meneruskan payload webhook Midtrans secara paralel (non-blocking) ke URL tujuan lain
 * jika `FORWARD_WEBHOOK_URL` diisi di `.env`.
 */
function forwardWebhookIfConfigured(payload) {
  if (!FORWARD_WEBHOOK_URL) return;
  fetch(FORWARD_WEBHOOK_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  })
    .then((res) => {
      console.log(`[Forward] ${FORWARD_WEBHOOK_URL} -> status ${res.status}`);
    })
    .catch((err) => {
      console.error(`[Forward] Gagal meneruskan webhook:`, err.message);
    });
}

// Endpoint health check server.
app.get('/health', (c) => {
  return c.json({
    status: 'ok',
    firebaseReady,
    topic: FCM_TOPIC,
  });
});

// Endpoint webhook resmi dari Midtrans.
app.post('/webhook/midtrans', async (c) => {
  const payload = await c.req.json().catch(() => ({}));

  // Midtrans "Test notification URL" mengirim payload uji tanpa signature_key yang valid
  // dan membutuhkan respons HTTP 200 OK.
  const orderIdStr = String(payload.order_id || '');
  if (!payload.signature_key || orderIdStr.startsWith('payment_notif_test')) {
    return c.json({ ok: true, testPing: true });
  }

  if (!isValidMidtransSignature(payload)) {
    return c.json({ error: 'Signature Midtrans tidak valid' }, 403);
  }

  // Teruskan payload asli Midtrans ke endpoint lain (mis. meridaqr) tanpa menahan respons 200 OK.
  forwardWebhookIfConfigured(payload);

  const txStatus = payload.transaction_status;
  // Hanya proses transaksi yang sudah berhasil dibayar (settlement / capture).
  if (txStatus !== 'settlement' && txStatus !== 'capture') {
    return c.json({
      ignored: true,
      reason: `Status transaksi ${txStatus} belum settlement`,
    });
  }

  const orderId = payload.order_id || `QRIS-${Date.now()}`;
  const grossAmount = Math.round(Number(payload.gross_amount || 0));
  const issuer = payload.issuer || payload.payment_type || 'QRIS';

  const result = await sendQrisFcmAlert({ orderId, grossAmount, issuer });
  return c.json({ success: true, ...result });
});

// Endpoint simulasi lokal untuk menguji pengiriman notifikasi QRIS tanpa Midtrans.
app.post('/simulate-qris', async (c) => {
  const body = await c.req.json().catch(() => ({}));
  const orderId = body.order_id || `QRIS-SIM-${Date.now()}`;
  const grossAmount = Math.round(Number(body.gross_amount || 35000));
  const issuer = body.issuer || 'GoPay';

  const result = await sendQrisFcmAlert({ orderId, grossAmount, issuer });
  return c.json({ success: true, ...result });
});

serve(
  {
    fetch: app.fetch,
    port: PORT,
  },
  (info) => {
    console.log(`Server SuaraQRIS berjalan di http://localhost:${info.port}`);
  }
);
