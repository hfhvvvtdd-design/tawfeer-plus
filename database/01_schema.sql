-- ═══════════════════════════════════════════════════════════════
-- توفير بلس (Tawfeer Plus) — المخطط الكامل لقاعدة البيانات
-- منصة متعددة التجار لبيع المستلزمات الطبية في اليمن
-- المرجع: وثيقة مواصفات توفير بلس + store-schema.sql الأصلي
-- المحرك: PostgreSQL 14+  |  الترميز: UTF-8
-- البنية: المنصة → الكتالوج (مجموعات→عائلات→أنواع→أوراق→منتجات×شركات)
--         → طبقة المتجر (تاجر/عرض/دفعة/حركة مخزون)
--         → العملاء والطلبات → الإعلانات → الرسائل → العروض (Views)
-- ملاحظة: جداول store-schema.sql الأصلية (vendors, vendor_products,
--        vendor_stock_moves, customers, orders, order_items,
--        vendor_payouts) منقولة حرفياً؛ وعمود attrs المذكور في
--        الأصل كـ ALTER أُدمج مباشرة في تعريف جدول products هنا.
-- ═══════════════════════════════════════════════════════════════

-- ═══ 1) العملات وأسعار الصرف (الوثيقة §4) ═══

CREATE TABLE currencies (
  code VARCHAR(3) PRIMARY KEY,                     -- YER|YRN|SAR|USD
  name_ar VARCHAR(100) NOT NULL,
  name_en VARCHAR(100) NOT NULL,
  symbol VARCHAR(10),
  is_base BOOLEAN DEFAULT FALSE,                  -- الريال اليمني القديم = الأساس
  rounding_rule NUMERIC(6,4) DEFAULT 1,            -- 1 | 0.5 | 0.01 (الوثيقة §4.4)
  status VARCHAR(20) DEFAULT 'active',            -- active|inactive
  sort_order INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW()
);

-- فريق مشغّل النظام (الوثيقة §2.1 و§8.1)
CREATE TABLE admin_users (
  id SERIAL PRIMARY KEY,
  username VARCHAR(60) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  name VARCHAR(200) NOT NULL,
  phone VARCHAR(30),
  role VARCHAR(30) DEFAULT 'support',              -- super_admin|catalog_manager|warehouse|support
  two_factor_enabled BOOLEAN DEFAULT TRUE,        -- تحقق بخطوتين
  status VARCHAR(20) DEFAULT 'active',
  last_login TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

-- جدول أسعار الصرف: يديره مشغّل النظام مع سجل تاريخي (الوثيقة §4.3)
CREATE TABLE exchange_rates (
  id SERIAL PRIMARY KEY,
  currency_code VARCHAR(3) NOT NULL REFERENCES currencies(code),
  rate_to_old_yer NUMERIC(14,4) NOT NULL,         -- كم ريال قديم مقابل وحدة واحدة
  effective_date DATE NOT NULL,                   -- تاريخ السريان
  status VARCHAR(20) DEFAULT 'active',            -- active|inactive|expired
  note TEXT,
  created_by_admin_id INT REFERENCES admin_users(id),
  created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_exrate_currency ON exchange_rates(currency_code, status, effective_date DESC);

-- ═══ 2) طبقة المتجر — الجداول الأصلية من store-schema.sql ═══

CREATE TABLE vendors (
  id SERIAL PRIMARY KEY,
  slug VARCHAR(120) UNIQUE NOT NULL,
  name_ar VARCHAR(200), name_en VARCHAR(200),
  logo_url TEXT, banner_url TEXT,
  desc_ar TEXT, desc_en TEXT,
  contact_phone VARCHAR(50), contact_email VARCHAR(120),
  contact_whatsapp VARCHAR(50), address TEXT,
  status VARCHAR(20) DEFAULT 'pending',        -- pending|active|suspended|closed
  commission DECIMAL(5,2) DEFAULT 0,           -- نسبة المنصة %
  settings JSONB DEFAULT '{}',                 -- currency,minOrder,shippingFlat,freeShippingAbove,returnPolicy,workingHours
  featured BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- حساب دخول التاجر: ينشئه مشغّل النظام ويسلّمه له (الوثيقة §18.1)
CREATE TABLE vendor_users (
  id SERIAL PRIMARY KEY,
  vendor_id INT NOT NULL REFERENCES vendors(id) ON DELETE CASCADE,
  username VARCHAR(60) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  status VARCHAR(20) DEFAULT 'active',            -- active|suspended
  last_login TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

-- ═══ 3) الكتالوج المركزي (الوثيقة §1 و§6) ═══
-- البنية: مجموعات → عائلات → أنواع → أوراق → منتجات × شركات

CREATE TABLE product_groups (                     -- المجموعات
  id SERIAL PRIMARY KEY,
  slug VARCHAR(120) UNIQUE NOT NULL,
  name_ar VARCHAR(200) NOT NULL,
  name_en VARCHAR(200) NOT NULL,
  icon VARCHAR(60),
  sort_order INT DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE product_families (                    -- العائلات
  id SERIAL PRIMARY KEY,
  group_id INT NOT NULL REFERENCES product_groups(id) ON DELETE CASCADE,
  slug VARCHAR(120) UNIQUE NOT NULL,
  name_ar VARCHAR(200) NOT NULL,
  name_en VARCHAR(200) NOT NULL,
  sort_order INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE product_types (                       -- الأنواع (تحمل قالب السمات)
  id SERIAL PRIMARY KEY,
  family_id INT NOT NULL REFERENCES product_families(id) ON DELETE CASCADE,
  slug VARCHAR(120) UNIQUE NOT NULL,
  name_ar VARCHAR(200) NOT NULL,
  name_en VARCHAR(200) NOT NULL,
  attrs_template JSONB DEFAULT '[]',               -- [{"key":"material","name_ar":"المادة","name_en":"Material","required":true}]
  sort_order INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE product_leaves (                      -- الأوراق (تركيبة قيم السمات)
  id SERIAL PRIMARY KEY,
  type_id INT NOT NULL REFERENCES product_types(id) ON DELETE CASCADE,
  slug VARCHAR(150) UNIQUE NOT NULL,
  name_ar VARCHAR(300) NOT NULL,
  name_en VARCHAR(300) NOT NULL,
  attrs JSONB DEFAULT '[]',                        -- [{"key":"size","value":"M","value_ar":"M"}]
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW()
);

-- الشركة المصنعة: كيان تابع لتاجر واحد (الوثيقة §2.3)
CREATE TABLE manufacturers (
  id SERIAL PRIMARY KEY,
  vendor_id INT REFERENCES vendors(id) ON DELETE SET NULL,   -- المالك التاجر
  slug VARCHAR(120) UNIQUE NOT NULL,
  name_ar VARCHAR(200) NOT NULL,
  name_en VARCHAR(200) NOT NULL,
  country_ar VARCHAR(100),
  country_en VARCHAR(100),
  certificates JSONB DEFAULT '[]',                 -- [{"code":"CE","name_ar":"علامة CE","name_en":"CE Mark"}]
  desc_ar TEXT, desc_en TEXT,
  logo_url TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- المنتجات = أوراق × شركات (تعريف جدول products الأصلي في الكتالوج
-- + عمود attrs من store-schema.sql مدمجاً هنا مباشرة)
CREATE TABLE products (
  id SERIAL PRIMARY KEY,
  leaf_id INT NOT NULL REFERENCES product_leaves(id),
  manufacturer_id INT NOT NULL REFERENCES manufacturers(id),
  name_ar VARCHAR(300) NOT NULL,
  name_en VARCHAR(300) NOT NULL,
  desc_ar TEXT, desc_en TEXT,
  model VARCHAR(100),                              -- الموديل
  unit_ar VARCHAR(60), unit_en VARCHAR(60),         -- وحدة البيع: علبة/قطعة/زجاجة
  pack_factor INT DEFAULT 1,                       -- عدد الوحدات الأساسية في وحدة البيع
  barcode VARCHAR(100),
  images JSONB DEFAULT '[]',
  attrs JSONB DEFAULT '[]',                        -- [{"key":"material","value":"Nitrile"}] يُملأ تلقائياً من attrs النوع
  status VARCHAR(20) DEFAULT 'active',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(leaf_id, manufacturer_id)                 -- منع تكرار المنتج لنفس الورقة×الشركة
);
CREATE INDEX idx_products_leaf ON products(leaf_id);
CREATE INDEX idx_products_mfr ON products(manufacturer_id);

-- عرض التاجر (الأصلي من store-schema.sql)
CREATE TABLE vendor_products (
  id SERIAL PRIMARY KEY,
  vendor_id INT NOT NULL REFERENCES vendors(id) ON DELETE CASCADE,
  product_id INT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
  price DECIMAL(12,2) NOT NULL,
  compare_price DECIMAL(12,2),
  currency VARCHAR(3) DEFAULT 'YER',
  stock INT DEFAULT 0 CHECK (stock >= 0),
  low_stock_threshold INT DEFAULT 5,
  sku VARCHAR(100), barcode VARCHAR(100),
  title_override_ar VARCHAR(300),
  title_override_en VARCHAR(300),
  desc_override_ar TEXT, desc_override_en TEXT,
  images JSONB DEFAULT '[]',
  status VARCHAR(20) DEFAULT 'draft',          -- draft|active|out_of_stock|archived
  featured BOOLEAN DEFAULT FALSE,
  min_qty INT DEFAULT 1,
  max_qty INT DEFAULT 0,                       -- 0 = بلا حد
  tier_pricing JSONB DEFAULT '[]',             -- [{qty,price}]
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(vendor_id, product_id)                -- تاجر واحد لا يكرر نفس المنتج
);

CREATE INDEX idx_vp_vendor ON vendor_products(vendor_id);
CREATE INDEX idx_vp_product ON vendor_products(product_id);
CREATE INDEX idx_vp_status ON vendor_products(status);
CREATE INDEX idx_vp_price ON vendor_products(price);
-- بحث سريع بالشركة المصنعة (الأصلي)
CREATE INDEX idx_prod_mfr ON products(manufacturer_id);

-- الدفعة: طبقة مستقلة للمخزون بالصلاحية (الوثيقة §6.4 — FEFO)
CREATE TABLE batches (
  id SERIAL PRIMARY KEY,
  vendor_product_id INT NOT NULL REFERENCES vendor_products(id) ON DELETE CASCADE,
  batch_no VARCHAR(80) NOT NULL,
  production_date DATE,
  expiry_date DATE NOT NULL,
  qty INT NOT NULL DEFAULT 0 CHECK (qty >= 0),
  received_at TIMESTAMP DEFAULT NOW(),
  status VARCHAR(20) DEFAULT 'active',             -- active|empty|expired
  created_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(vendor_product_id, batch_no)
);
CREATE INDEX idx_batches_vp ON batches(vendor_product_id);
CREATE INDEX idx_batches_expiry ON batches(expiry_date);

-- حركة مخزون (الأصلي من store-schema.sql)
CREATE TABLE vendor_stock_moves (
  id SERIAL PRIMARY KEY,
  vendor_product_id INT REFERENCES vendor_products(id) ON DELETE CASCADE,
  delta INT NOT NULL,                          -- سالب = خصم، موجب = إضافة
  reason VARCHAR(30) NOT NULL,                 -- sale|restock|adjust|return|damage
  ref_type VARCHAR(30), ref_id INT,            -- order|manual
  note TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_moves_vp ON vendor_stock_moves(vendor_product_id);

-- إيصالات استلام المخزن المركزي (الوثيقة §6.5)
CREATE TABLE inbound_receipts (
  id SERIAL PRIMARY KEY,
  code VARCHAR(50) UNIQUE NOT NULL,                -- RCPT-2026-0001
  vendor_id INT NOT NULL REFERENCES vendors(id),
  vendor_product_id INT NOT NULL REFERENCES vendor_products(id),
  batch_id INT REFERENCES batches(id),
  qty INT NOT NULL CHECK (qty > 0),
  note TEXT,
  received_by_admin_id INT REFERENCES admin_users(id),
  created_at TIMESTAMP DEFAULT NOW()
);

-- ═══ 4) العملاء والطلبات ═══

-- جدول العملاء (الأصلي من store-schema.sql + عمود status إضافة حسب §18.4)
CREATE TABLE customers (
  id SERIAL PRIMARY KEY,
  phone VARCHAR(30) UNIQUE NOT NULL,
  email VARCHAR(120),
  name VARCHAR(200),
  password_hash VARCHAR(255),                  -- أو OTP
  addresses JSONB DEFAULT '[]',                -- [{label,addr,city,phone}]
  verified BOOLEAN DEFAULT FALSE,
  status VARCHAR(20) DEFAULT 'pending',        -- [إضافة] pending|under_review|awaiting_otp|setting_password|active|rejected|suspended
  created_at TIMESTAMP DEFAULT NOW()
);

-- رموز التحقق OTP عبر SMS/واتساب (الوثيقة §2.4 و§18.2)
CREATE TABLE customer_otp (
  id SERIAL PRIMARY KEY,
  customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  channel VARCHAR(20) NOT NULL,                    -- sms|whatsapp
  code_hash VARCHAR(255) NOT NULL,
  expires_at TIMESTAMP NOT NULL,
  attempts INT DEFAULT 0 CHECK (attempts >= 0),
  consumed_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

-- سجل حالات حساب العميل (الوثيقة §18.4)
CREATE TABLE customer_status_history (
  id SERIAL PRIMARY KEY,
  customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  from_status VARCHAR(20),
  to_status VARCHAR(20) NOT NULL,
  note TEXT,
  changed_by_admin_id INT REFERENCES admin_users(id),
  created_at TIMESTAMP DEFAULT NOW()
);

-- الطلبات (الأصلي من store-schema.sql)
CREATE TABLE orders (
  id SERIAL PRIMARY KEY,
  code VARCHAR(50) UNIQUE NOT NULL,            -- ORD-2025-0001
  customer_id INT REFERENCES customers(id),
  status VARCHAR(20) DEFAULT 'pending',        -- pending|confirmed|paid|shipped|delivered|cancelled
  payment_method VARCHAR(20),                  -- cod|card|wallet
  subtotal DECIMAL(12,2), shipping DECIMAL(12,2), total DECIMAL(12,2),
  shipping_address JSONB,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_status ON orders(status);

-- بنود الطلب (الأصلي من store-schema.sql)
CREATE TABLE order_items (
  id SERIAL PRIMARY KEY,
  order_id INT REFERENCES orders(id) ON DELETE CASCADE,
  vendor_id INT REFERENCES vendors(id),
  vendor_product_id INT REFERENCES vendor_products(id),
  product_id INT REFERENCES products(id),
  title_snapshot VARCHAR(300),                 -- لقطة الاسم والسعر وقت الطلب
  price_snapshot DECIMAL(12,2),
  qty INT NOT NULL CHECK (qty > 0),
  subtotal DECIMAL(12,2)
);
CREATE INDEX idx_oi_order ON order_items(order_id);
CREATE INDEX idx_oi_vendor ON order_items(vendor_id);

-- سجل حالات الطلب (الوثيقة §15: خط زمني للطلب)
CREATE TABLE order_status_history (
  id SERIAL PRIMARY KEY,
  order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  from_status VARCHAR(20),
  to_status VARCHAR(20) NOT NULL,
  note TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- تثبيت سعر الصرف في الطلب (الوثيقة §4.4)
CREATE TABLE order_currency_snapshot (
  order_id INT PRIMARY KEY REFERENCES orders(id) ON DELETE CASCADE,
  display_currency VARCHAR(3) NOT NULL REFERENCES currencies(code),
  rate_to_old_yer NUMERIC(14,4) NOT NULL,      -- السعر المثبت لحظة الطلب
  created_at TIMESTAMP DEFAULT NOW()
);

-- ═══ 5) الإعلانات والعروض الترويجية (الوثيقة §11) ═══

CREATE TABLE ads (
  id SERIAL PRIMARY KEY,
  code VARCHAR(30) UNIQUE NOT NULL,                 -- AD-2026-0001
  title_ar VARCHAR(300) NOT NULL,
  title_en VARCHAR(300) NOT NULL,
  desc_ar TEXT, desc_en TEXT,
  type VARCHAR(30) NOT NULL,                        -- single_product|product_group|price_discount|qty_discount|customer_segment|platform
  created_by_type VARCHAR(20) NOT NULL,            -- merchant|admin
  created_by_vendor_id INT REFERENCES vendors(id) ON DELETE SET NULL,
  discount_type VARCHAR(20),                       -- percent|fixed
  discount_value NUMERIC(12,2),                     -- نسبة % أو مبلغ بالريال القديم
  min_qty INT,                                      -- شرط الكمية إن وُجد
  starts_at TIMESTAMP NOT NULL,
  ends_at TIMESTAMP NOT NULL,
  status VARCHAR(20) DEFAULT 'draft',              -- draft|in_review|approved|active|ended|rejected|suspended
  priority INT DEFAULT 0,
  image_url TEXT,
  terms TEXT,                                       -- شروط الاستخدام
  max_impressions_per_customer INT DEFAULT 0,      -- 0 = بلا حد
  alt_text VARCHAR(300),                           -- نص بديل للوصولية
  rejection_reason TEXT,
  reviewed_by_admin_id INT REFERENCES admin_users(id),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_ads_status ON ads(status, starts_at, ends_at);

-- أهداف الإعلان: منتج/عرض تاجر/عائلة/مجموعة/متجر (الوثيقة §9.3)
CREATE TABLE ad_targets (
  id SERIAL PRIMARY KEY,
  ad_id INT NOT NULL REFERENCES ads(id) ON DELETE CASCADE,
  target_type VARCHAR(30) NOT NULL,                 -- product|vendor_offer|family|group|vendor
  target_id INT NOT NULL
);

-- أماكن ظهور الإعلان (الوثيقة §11.7)
CREATE TABLE ad_placements (
  id SERIAL PRIMARY KEY,
  ad_id INT NOT NULL REFERENCES ads(id) ON DELETE CASCADE,
  placement VARCHAR(40) NOT NULL                    -- home|category|product|vendor_offers_tab|manufacturer|search
);

-- قياس أداء الإعلان (الوثيقة §11.10)
CREATE TABLE ad_metrics (
  id SERIAL PRIMARY KEY,
  ad_id INT NOT NULL REFERENCES ads(id) ON DELETE CASCADE,
  stat_date DATE NOT NULL,
  impressions INT DEFAULT 0 CHECK (impressions >= 0),
  clicks INT DEFAULT 0 CHECK (clicks >= 0),
  add_to_cart INT DEFAULT 0 CHECK (add_to_cart >= 0),
  conversions INT DEFAULT 0 CHECK (conversions >= 0),
  revenue DECIMAL(14,2) DEFAULT 0 CHECK (revenue >= 0),   -- بالريال القديم
  UNIQUE(ad_id, stat_date)
);

-- الخصومات المطبقة على بنود الطلب (الوثيقة §11.9)
CREATE TABLE order_item_discounts (
  id SERIAL PRIMARY KEY,
  order_item_id INT NOT NULL REFERENCES order_items(id) ON DELETE CASCADE,
  ad_id INT REFERENCES ads(id),
  reason VARCHAR(200),
  amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0)
);

-- تسويات التجار (الأصلي من store-schema.sql)
CREATE TABLE vendor_payouts (
  id SERIAL PRIMARY KEY,
  vendor_id INT REFERENCES vendors(id),
  order_id INT REFERENCES orders(id),
  subtotal DECIMAL(12,2),
  commission DECIMAL(12,2),
  net_payout DECIMAL(12,2),
  status VARCHAR(20) DEFAULT 'pending',        -- pending|paid|cancelled
  paid_at TIMESTAMP
);

-- التقييمات (موثقة بالشراء — الوثيقة §21.11)
CREATE TABLE reviews (
  id SERIAL PRIMARY KEY,
  customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  product_id INT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  vendor_product_id INT REFERENCES vendor_products(id) ON DELETE SET NULL,
  order_item_id INT REFERENCES order_items(id) ON DELETE SET NULL,
  rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT,
  verified_purchase BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_reviews_product ON reviews(product_id);

-- ═══ 6) نظام الرسائل: فريق مشغّل النظام ↔ العميل (الوثيقة §19) ═══

CREATE TABLE message_threads (
  id SERIAL PRIMARY KEY,
  customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  subject VARCHAR(300) NOT NULL,
  type VARCHAR(30) NOT NULL,                       -- account|order|product|batch|payment|complaint|inquiry|support|ad
  ref_type VARCHAR(30), ref_id INT,                -- مرجع اختياري: order|product|vendor_product|ad
  status VARCHAR(20) DEFAULT 'open',               -- open|pending|closed
  priority VARCHAR(20) DEFAULT 'normal',           -- normal|high|urgent
  assigned_admin_id INT REFERENCES admin_users(id),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_threads_customer ON message_threads(customer_id, status);

CREATE TABLE messages (
  id SERIAL PRIMARY KEY,
  thread_id INT NOT NULL REFERENCES message_threads(id) ON DELETE CASCADE,
  sender_type VARCHAR(20) NOT NULL,                -- customer|admin
  sender_id INT,
  body TEXT NOT NULL,
  read_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_messages_thread ON messages(thread_id);

CREATE TABLE message_attachments (
  id SERIAL PRIMARY KEY,
  message_id INT NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
  file_url TEXT NOT NULL,
  file_name VARCHAR(200)
);

-- ملاحظات داخلية لا يراها العميل (الوثيقة §19.5)
CREATE TABLE message_internal_notes (
  id SERIAL PRIMARY KEY,
  thread_id INT NOT NULL REFERENCES message_threads(id) ON DELETE CASCADE,
  admin_id INT REFERENCES admin_users(id),
  body TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

-- ═══ 7) الإشعارات (الوثيقة §21.14) ═══

CREATE TABLE notifications (
  id SERIAL PRIMARY KEY,
  recipient_type VARCHAR(20) NOT NULL,             -- customer|vendor|admin
  recipient_id INT NOT NULL,
  type VARCHAR(30) NOT NULL,                       -- order|ad|message|account|stock|currency
  title VARCHAR(300) NOT NULL,
  body TEXT,
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_notifications_recipient ON notifications(recipient_type, recipient_id, is_read);

-- ═══════════════════════════════════════════════════════════════
-- العروض (Views) — استعلامات جاهزة للتطبيقات الثلاثة
-- ═══════════════════════════════════════════════════════════════

-- شجرة الكتالوج كاملة (المجموعة→العائلة→النوع→الورقة)
CREATE OR REPLACE VIEW v_catalog_tree AS
SELECT g.id  AS group_id,  g.name_ar AS group_name_ar,  g.name_en AS group_name_en,
       f.id  AS family_id, f.name_ar AS family_name_ar, f.name_en AS family_name_en,
       t.id  AS type_id,   t.name_ar AS type_name_ar,   t.name_en AS type_name_en,
       l.id  AS leaf_id,   l.name_ar AS leaf_name_ar,   l.name_en AS leaf_name_en
FROM product_groups g
JOIN product_families f ON f.group_id = g.id
JOIN product_types  t ON t.family_id = f.id
JOIN product_leaves l ON l.type_id  = t.id
ORDER BY g.sort_order, f.sort_order, t.sort_order, l.id;

-- واجهة المتجر: صفحة المنتج الرئيسي (نطاق الأسعار وعدد العروض)
CREATE OR REPLACE VIEW v_storefront_products AS
SELECT l.id AS leaf_id,
       l.name_ar AS name_ar, l.name_en AS name_en,
       g.name_ar AS group_name_ar, g.name_en AS group_name_en,
       f.name_ar AS family_name_ar,
       COUNT(vp.id) AS offers_count,
       COUNT(vp.id) FILTER (WHERE vp.stock > 0) AS in_stock_offers,
       MIN(vp.price) AS min_price,
       MAX(vp.price) AS max_price,
       MIN(vp.compare_price) AS min_compare_price
FROM product_leaves l
JOIN product_types t ON t.id = l.type_id
JOIN product_families f ON f.id = t.family_id
JOIN product_groups g ON g.id = f.group_id
LEFT JOIN products p ON p.leaf_id = l.id
LEFT JOIN vendor_products vp ON vp.product_id = p.id AND vp.status = 'active'
GROUP BY l.id, l.name_ar, l.name_en, g.name_ar, g.name_en, f.name_ar;

-- جدول عروض التاجر لكل منتج (للصفحة الرئيسية والمقارنة)
CREATE OR REPLACE VIEW v_product_offers AS
SELECT vp.id AS vendor_product_id, vp.product_id, p.leaf_id,
       p.name_ar AS product_name_ar, p.name_en AS product_name_en, p.model,
       v.id AS vendor_id, v.name_ar AS vendor_name_ar, v.name_en AS vendor_name_en,
       m.name_ar AS manufacturer_name_ar, m.name_en AS manufacturer_name_en,
       m.country_ar AS manufacturer_country_ar, m.certificates,
       vp.price, vp.compare_price, vp.currency, vp.stock, vp.status,
       vp.tier_pricing, vp.featured, vp.min_qty, vp.max_qty,
       (SELECT MIN(b.expiry_date) FROM batches b
         WHERE b.vendor_product_id = vp.id AND b.qty > 0) AS nearest_expiry
FROM vendor_products vp
JOIN products p ON p.id = vp.product_id
JOIN vendors v ON v.id = vp.vendor_id
LEFT JOIN manufacturers m ON m.id = p.manufacturer_id;

-- تنبيهات المخزون المنخفض
CREATE OR REPLACE VIEW v_low_stock AS
SELECT vp.id AS vendor_product_id, v.name_ar AS vendor_name_ar, v.name_en AS vendor_name_en,
       p.name_ar AS product_name_ar, p.name_en AS product_name_en,
       vp.sku, vp.stock, vp.low_stock_threshold, vp.status
FROM vendor_products vp
JOIN vendors v ON v.id = vp.vendor_id
JOIN products p ON p.id = vp.product_id
WHERE vp.status = 'active' AND vp.stock <= vp.low_stock_threshold
ORDER BY vp.stock;

-- الدفعات القريبة من الانتهاء (خلال 120 يوماً)
CREATE OR REPLACE VIEW v_expiring_batches AS
SELECT b.id AS batch_id, b.vendor_product_id, v.name_ar AS vendor_name_ar,
       p.name_ar AS product_name_ar, p.name_en AS product_name_en,
       b.batch_no, b.expiry_date, b.qty,
       (b.expiry_date - CURRENT_DATE) AS days_to_expiry
FROM batches b
JOIN vendor_products vp ON vp.id = b.vendor_product_id
JOIN vendors v ON v.id = vp.vendor_id
JOIN products p ON p.id = vp.product_id
WHERE b.qty > 0 AND b.expiry_date <= CURRENT_DATE + INTERVAL '120 days'
ORDER BY b.expiry_date;

-- مبيعات وعمولات التجار (الطلبات غير الملغاة)
CREATE OR REPLACE VIEW v_vendor_sales AS
SELECT v.id AS vendor_id, v.name_ar AS vendor_name_ar, v.name_en AS vendor_name_en,
       v.commission,
       COUNT(oi.id) FILTER (WHERE o.status IN ('paid','shipped','delivered')) AS items_sold,
       COALESCE(SUM(CASE WHEN o.status IN ('paid','shipped','delivered')
                         THEN oi.subtotal ELSE 0 END), 0) AS total_sales,
       ROUND(COALESCE(SUM(CASE WHEN o.status IN ('paid','shipped','delivered')
                         THEN oi.subtotal ELSE 0 END), 0) * v.commission / 100, 2) AS total_commission,
       ROUND(COALESCE(SUM(CASE WHEN o.status IN ('paid','shipped','delivered')
                         THEN oi.subtotal ELSE 0 END), 0) * (100 - v.commission) / 100, 2) AS net_payout
FROM vendors v
LEFT JOIN order_items oi ON oi.vendor_id = v.id
LEFT JOIN orders o ON o.id = oi.order_id
GROUP BY v.id, v.name_ar, v.name_en, v.commission;

-- الطلبات الفرعية: تقسيم الطلب حسب التاجر (الوثيقة §15)
CREATE OR REPLACE VIEW v_order_by_vendor AS
SELECT o.id AS order_id, o.code AS order_code, o.status AS order_status, o.payment_method,
       oi.vendor_id, v.name_ar AS vendor_name_ar, v.name_en AS vendor_name_en,
       SUM(oi.subtotal) AS vendor_subtotal,
       ROUND(SUM(oi.subtotal) * v.commission / 100, 2) AS platform_commission,
       ROUND(SUM(oi.subtotal) * (100 - v.commission) / 100, 2) AS vendor_net
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN vendors v ON v.id = oi.vendor_id
GROUP BY o.id, o.code, o.status, o.payment_method, oi.vendor_id, v.name_ar, v.name_en, v.commission;

-- الإعلانات النشطة الآن (حسب الأولوية)
CREATE OR REPLACE VIEW v_active_ads AS
SELECT a.id AS ad_id, a.code, a.title_ar, a.title_en, a.type, a.discount_type, a.discount_value,
       a.min_qty, a.starts_at, a.ends_at, a.priority,
       COALESCE(v.name_ar, 'منصة توفير بلس') AS created_by_name_ar,
       (a.ends_at::date - CURRENT_DATE) AS days_left
FROM ads a
LEFT JOIN vendors v ON v.id = a.created_by_vendor_id
WHERE a.status = 'active' AND a.starts_at <= NOW() AND a.ends_at >= NOW()
ORDER BY a.priority DESC, a.starts_at;

-- ═══ قواعد العمل (الوثيقة §15 وstore-schema.sql) ═══
-- · منتج واحد → عدة متاجر:            UNIQUE(vendor_id, product_id) يسمح بذلك
-- · سعر لكل تاجر:                      vendor_products.price + tier_pricing
-- · مخزون لكل تاجر:                    vendor_products.stock (+ دفعات FEFO)
-- · منتج يظهر في المعرض إذا وُجد:      vendor_products بحالة active
-- · التاجر يرث بيانات المنتج:          من products وmanufacturers مع إمكانية التجاوز
-- · حذف تاجر:                          يحذف عروضه (CASCADE) ولا يحذف المنتجات (RESTRICT)
-- · العمولة تُحسب على السعر الفعلي بعد التدرج والخصم بالريال القديم
