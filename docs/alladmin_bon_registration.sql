-- =============================================================================
-- BON UMKM — SQL Registrasi Aman ke DIGITAL APPS Storefront (Supabase)
-- Jalankan di Supabase SQL Editor secara manual.
-- AMAN: Hanya melakukan UPSERT pada slug = 'bon-umkm', tidak mengubah Kas-Santri.
-- =============================================================================

INSERT INTO public.published_apps (
  slug,
  name,
  tagline,
  description,
  product_type,
  price_monthly,
  price_yearly,
  price_lifetime,
  trial_days,
  package_name,
  is_published
)
VALUES (
  'bon-umkm',
  'BON — Buku Kas, Nota & Pembukuan UMKM Modern',
  'Simpel di Depan, Komplit di Dalam. Catat < 4 Detik, Akurasi 0 Selisih.',
  'Aplikasi pembukuan offline-first untuk pedagang warung, PKL, kuliner, dan toko UMKM: catat kas dengan kalkulator bawaan, multi-dompet, cash opname pecahan, buku kasbon & WA tagihan, pembuat nota BON, katalog stok/HPP, printer thermal Bluetooth 58/80mm, laporan Laba Rugi/Neraca/KUR PDF/Excel, dan backup terenkripsi AES-256-GCM.',
  'apk',
  19000,
  149000,
  349000,
  14,
  'com.digitalapps.bonumkm',
  true
)
ON CONFLICT (slug) DO UPDATE SET
  name = EXCLUDED.name,
  tagline = EXCLUDED.tagline,
  description = EXCLUDED.description,
  product_type = EXCLUDED.product_type,
  price_monthly = EXCLUDED.price_monthly,
  price_yearly = EXCLUDED.price_yearly,
  price_lifetime = EXCLUDED.price_lifetime,
  trial_days = EXCLUDED.trial_days,
  package_name = EXCLUDED.package_name,
  is_published = EXCLUDED.is_published;

-- =============================================================================
-- CATATAN KONFIGURASI DI APK AllADMIN:
-- 1. Buka menu Manajemen Aplikasi di AllADMIN -> Tambah Aplikasi Baru.
-- 2. Isi parameter wajib berikut agar sinkron 100% dengan LicenseService BON:
--    - app_id         : bon-umkm
--    - Nama Aplikasi  : BON UMKM
--    - license_prefix : BONPRO
--    - Format Kode    : BONPRO-<PAYLOAD_B32>-<SIG_B32> (Ed25519 RFC 8032)
--    - Tier Produk    : bon_pro_monthly (Rp 19.000) | bon_pro_yearly (Rp 149.000) | bon_pro_lifetime (Rp 349.000)
-- 3. Set GitHub Repository Secrets pada repo bon-umkm:
--    - BON_ED25519_PUBKEY : Public Key Base64 Ed25519 dari AllADMIN
--    - SUPABASE_URL       : URL project Supabase DIGITAL APPS
--    - SUPABASE_ANON_KEY  : Anon Key Supabase DIGITAL APPS
-- =============================================================================
