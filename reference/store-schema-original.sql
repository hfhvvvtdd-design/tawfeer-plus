-- ═══════════════════════════════════════════════════════════════
-- مخطط المتجر متعدد التجار — SQL (للترحيل لاحقاً من localStorage)
-- المرجع: تصميم قاعدة بيانات المتجر الإلكتروني متعدد التجار
-- البنية الحالية: مجموعات → عائلات → أنواع → أوراق → منتجات × شركات
-- الطبقة الجديدة: تاجر/متجر · عرض تاجر · طلب · حركة مخزون · عميل
-- ملاحظة: تعريف جدول products نفسه موجود في الكتالوج الأصلي؛
--        التعديل الوحيد عليه: عمود attrs JSONB
-- ═══════════════════════════════════════════════════════════════

-- ═══ الجداول الجديدة ═══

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
-- بحث سريع بالشركة المصنعة
CREATE INDEX idx_prod_mfr ON products(manufacturer_id);

CREATE TABLE vendor_stock_moves (
  id SERIAL PRIMARY KEY,
  vendor_product_id INT REFERENCES vendor_products(id) ON DELETE CASCADE,
  delta INT NOT NULL,                          -- سالب = خصم، موجب = إضافة
  reason VARCHAR(30) NOT NULL,                 -- sale|restock|adjust|return|damage
  ref_type VARCHAR(30), ref_id INT,            -- order|manual
  note TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE customers (
  id SERIAL PRIMARY KEY,
  phone VARCHAR(30) UNIQUE NOT NULL,
  email VARCHAR(120),
  name VARCHAR(200),
  password_hash VARCHAR(255),                  -- أو OTP
  addresses JSONB DEFAULT '[]',                -- [{label,addr,city,phone}]
  verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);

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

CREATE TABLE order_items (
  id SERIAL PRIMARY KEY,
  order_id INT REFERENCES orders(id) ON DELETE CASCADE,
  vendor_id INT REFERENCES vendors(id),
  vendor_product_id INT REFERENCES vendor_products(id),
  product_id INT REFERENCES products(id),
  title_snapshot VARCHAR(300),                 -- لقطة الاسم والاسم والسعر وقت الطلب
  price_snapshot DECIMAL(12,2),
  qty INT NOT NULL CHECK (qty > 0),
  subtotal DECIMAL(12,2)
);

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

-- ═══ الجدول الموجود (يُوسّع) ═══
ALTER TABLE products ADD COLUMN attrs JSONB DEFAULT '[]';
-- attrs = [{"key":"material","value":"Nitrile"},{"key":"sterile","value":"Yes"}]
-- يُملأ تلقائياً من attrs النوع عند الإنشاء

-- ═══ قواعد العمل ═══
-- · منتج واحد → عدة متاجر:            UNIQUE(vendor_id, product_id) يسمح بذلك
-- · سعر لكل تاجر:                      vendor_products.price + tier_pricing
-- · مخزون لكل تاجر:                    vendor_products.stock
-- · منتج يظهر في المعرض إذا وُجد:      vendor_products بحالة active
-- · التاجر يرث بيانات المنتج:          من products وcompanies مع إمكانية التجاوز
-- · حذف تاجر:                          يحذف عروضه (CASCADE) ولا يحذف المنتجات (RESTRICT)
