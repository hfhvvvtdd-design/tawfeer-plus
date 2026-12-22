-- ═══════════════════════════════════════════════════════════════
-- توفير بلس (Tawfeer Plus) — استعلامات التحقق والتقارير
-- تُشغَّل بعد 01_schema.sql و02_seed.sql
-- كل استعلام مستقل ويمكن تشغيله من psql مباشرة
-- ═══════════════════════════════════════════════════════════════

-- ═══ 1) عدد الصفوف في كل الجداول ═══
SELECT 1 AS ord, 'العملات currencies' AS "الجدول", COUNT(*) AS "الصفوف" FROM currencies
UNION ALL SELECT 2, 'أسعار الصرف exchange_rates', COUNT(*) FROM exchange_rates
UNION ALL SELECT 3, 'مستخدمو المنصة admin_users', COUNT(*) FROM admin_users
UNION ALL SELECT 4, 'التجار vendors', COUNT(*) FROM vendors
UNION ALL SELECT 5, 'مستخدمو التجار vendor_users', COUNT(*) FROM vendor_users
UNION ALL SELECT 6, 'الشركات المصنعة manufacturers', COUNT(*) FROM manufacturers
UNION ALL SELECT 7, 'المجموعات product_groups', COUNT(*) FROM product_groups
UNION ALL SELECT 8, 'العائلات product_families', COUNT(*) FROM product_families
UNION ALL SELECT 9, 'الأنواع product_types', COUNT(*) FROM product_types
UNION ALL SELECT 10, 'الأوراق product_leaves', COUNT(*) FROM product_leaves
UNION ALL SELECT 11, 'المنتجات products', COUNT(*) FROM products
UNION ALL SELECT 12, 'عروض التجار vendor_products', COUNT(*) FROM vendor_products
UNION ALL SELECT 13, 'الدفعات batches', COUNT(*) FROM batches
UNION ALL SELECT 14, 'حركات المخزون vendor_stock_moves', COUNT(*) FROM vendor_stock_moves
UNION ALL SELECT 15, 'إيصالات الاستلام inbound_receipts', COUNT(*) FROM inbound_receipts
UNION ALL SELECT 16, 'العملاء customers', COUNT(*) FROM customers
UNION ALL SELECT 17, 'رموز OTP customer_otp', COUNT(*) FROM customer_otp
UNION ALL SELECT 18, 'سجل حالات العميل customer_status_history', COUNT(*) FROM customer_status_history
UNION ALL SELECT 19, 'الطلبات orders', COUNT(*) FROM orders
UNION ALL SELECT 20, 'بنود الطلبات order_items', COUNT(*) FROM order_items
UNION ALL SELECT 21, 'سجل حالات الطلب order_status_history', COUNT(*) FROM order_status_history
UNION ALL SELECT 22, 'تثبيت سعر الصرف order_currency_snapshot', COUNT(*) FROM order_currency_snapshot
UNION ALL SELECT 23, 'خصومات البنود order_item_discounts', COUNT(*) FROM order_item_discounts
UNION ALL SELECT 24, 'الإعلانات ads', COUNT(*) FROM ads
UNION ALL SELECT 25, 'أهداف الإعلان ad_targets', COUNT(*) FROM ad_targets
UNION ALL SELECT 26, 'أماكن الظهور ad_placements', COUNT(*) FROM ad_placements
UNION ALL SELECT 27, 'أداء الإعلانات ad_metrics', COUNT(*) FROM ad_metrics
UNION ALL SELECT 28, 'التسويات vendor_payouts', COUNT(*) FROM vendor_payouts
UNION ALL SELECT 29, 'التقييمات reviews', COUNT(*) FROM reviews
UNION ALL SELECT 30, 'محادثات الرسائل message_threads', COUNT(*) FROM message_threads
UNION ALL SELECT 31, 'الرسائل messages', COUNT(*) FROM messages
UNION ALL SELECT 32, 'الملاحظات الداخلية message_internal_notes', COUNT(*) FROM message_internal_notes
UNION ALL SELECT 33, 'الإشعارات notifications', COUNT(*) FROM notifications
ORDER BY ord;

-- ═══ 2) مقارنة عروض التجار لنفس المنتج الرئيسي (قفاز نتريل M) ═══
-- نموذج «منتج رئيسي واحد تجتمع تحته عروض عدة تجار وشركات» (الوثيقة §6.1)
SELECT v.name_ar AS "المتجر", m.name_ar AS "الشركة المصنعة", m.country_ar AS "بلد المنشأ",
       po.price AS "السعر (ريال قديم)", po.compare_price AS "قبل الخصم",
       po.stock AS "المخزون", po.status AS "الحالة",
       po.nearest_expiry AS "أقرب انتهاء"
FROM v_product_offers po
JOIN vendors v ON v.id = po.vendor_id
LEFT JOIN manufacturers m ON m.name_ar = po.manufacturer_name_ar
WHERE po.leaf_id = 1
ORDER BY po.price;

-- ═══ 3) سعر العرض بعد خصم الإعلان النشط (AD-2026-0001: خصم 10%) ═══
SELECT a.title_ar AS "الإعلان",
       vp.price AS "السعر الأصلي",
       a.discount_type AS "نوع الخصم", a.discount_value AS "قيمة الخصم",
       ROUND(vp.price * (1 - a.discount_value / 100), 2) AS "السعر بعد الخصم"
FROM vendor_products vp
JOIN ad_targets t ON t.target_type = 'vendor_offer' AND t.target_id = vp.id
JOIN ads a ON a.id = t.ad_id
WHERE vp.id = 1 AND a.status = 'active';

-- ═══ 4) التسعير المتدرج (عرض النور للقفازات) ═══
SELECT vp.sku AS "SKU", p.name_ar AS "المنتج",
       vp.price AS "سعر التجزئة (1-9)",
       (SELECT (elem->>'price')::numeric FROM jsonb_array_elements(vp.tier_pricing) elem WHERE (elem->>'qty')::int = 10) AS "سعر 10+",
       (SELECT (elem->>'price')::numeric FROM jsonb_array_elements(vp.tier_pricing) elem WHERE (elem->>'qty')::int = 50) AS "سعر 50+"
FROM vendor_products vp
JOIN products p ON p.id = vp.product_id
WHERE vp.id = 1;

-- ═══ 5) تخصيص FEFO لكمية 120 علبة من قفازات سيفميد (عرض التاجر 2/الشفا) ═══
-- الأقرب انتهاءً يُخصم أولاً — والكمية المطلوبة تتطلب أكثر من دفعة (الوثيقة §6.4)
WITH fefo AS (
  SELECT b.id, b.batch_no, b.expiry_date, b.qty,
         SUM(b.qty) OVER (ORDER BY b.expiry_date, b.id
                          ROWS UNBOUNDED PRECEDING) AS cum_qty
  FROM batches b
  WHERE b.vendor_product_id = 8 AND b.qty > 0
)
SELECT batch_no AS "الدفعة", expiry_date AS "تاريخ الانتهاء",
       qty AS "المتاح", cum_qty AS "التجميعي",
       LEAST(GREATEST(120 - (cum_qty - qty), 0), qty) AS "المخصص لهذا الطلب"
FROM fefo
ORDER BY expiry_date;

-- ═══ 6) تنبيهات المخزون المنخفض ═══
SELECT vendor_name_ar AS "المتجر", product_name_ar AS "المنتج",
       stock AS "المتبقي", low_stock_threshold AS "حد التنبيه"
FROM v_low_stock;

-- ═══ 7) الدفعات القريبة من الانتهاء (خلال 120 يوماً) ═══
SELECT vendor_name_ar AS "المتجر", product_name_ar AS "المنتج",
       batch_no AS "الدفعة", expiry_date AS "تاريخ الانتهاء",
       qty AS "الكمية", days_to_expiry AS "الأيام المتبقية"
FROM v_expiring_batches;

-- ═══ 8) مبيعات وعمولات التجار (الطلبات غير الملغاة) ═══
SELECT vendor_name_ar AS "المتجر", commission AS "نسبة العمولة %",
       items_sold AS "البنود المباعة", total_sales AS "إجمالي المبيعات (ريال قديم)",
       total_commission AS "عمولة المنصة", net_payout AS "صافي التاجر"
FROM v_vendor_sales
ORDER BY total_sales DESC;

-- ═══ 9) الطلبات الفرعية: تقسيم الطلب حسب التاجر (الوثيقة §15) ═══
SELECT order_code AS "الطلب", vendor_name_ar AS "المتجر",
       vendor_subtotal AS "إجمالي البائع", platform_commission AS "عمولة المنصة",
       vendor_net AS "صافي التاجر", order_status AS "حالة الطلب"
FROM v_order_by_vendor
ORDER BY order_id, vendor_id;

-- ═══ 10) تحويل السعر إلى عملات العرض حسب أسعار الصرف النشطة ═══
-- الريال القديم أساس؛ التقريب وفق قاعدة كل عملة (SAR لأقرب 0.5 وUSD لأقرب 0.01)
WITH usd AS (SELECT rate_to_old_yer FROM exchange_rates WHERE currency_code='USD' AND status='active' ORDER BY effective_date DESC LIMIT 1),
     sar AS (SELECT rate_to_old_yer FROM exchange_rates WHERE currency_code='SAR' AND status='active' ORDER BY effective_date DESC LIMIT 1),
     yrn AS (SELECT rate_to_old_yer FROM exchange_rates WHERE currency_code='YRN' AND status='active' ORDER BY effective_date DESC LIMIT 1)
SELECT p.name_ar AS "المنتج", vp.price AS "السعر (ريال قديم)",
       ROUND(vp.price / yrn.rate_to_old_yer, 0) AS "بالريال الجديد",
       (ROUND(vp.price / sar.rate_to_old_yer * 2, 0) / 2)::numeric(10,1) AS "بالريال السعودي",
       ROUND(vp.price / usd.rate_to_old_yer, 2)::numeric(10,2) AS "بالدولار"
FROM vendor_products vp
JOIN products p ON p.id = vp.product_id,
     usd, sar, yrn
WHERE vp.id = 1;

-- ═══ 11) ثوابت الاتساق — يجب أن تعيد صفر مخالفة ═══

-- (أ) المخزون = مجموع كميات الدفعات (للعروض ذات الدفعات)
SELECT COUNT(*) AS "مخالفات مخزون≠دفعات"
FROM vendor_products vp
JOIN (SELECT vendor_product_id, SUM(qty) AS s FROM batches GROUP BY 1) b
  ON b.vendor_product_id = vp.id
WHERE b.s <> vp.stock;

-- (ب) المخزون = مجموع حركات المخزون
SELECT COUNT(*) AS "مخالفات مخزون≠سجل الحركات"
FROM vendor_products vp
LEFT JOIN (SELECT vendor_product_id, SUM(delta) AS ledger FROM vendor_stock_moves GROUP BY 1) m
  ON m.vendor_product_id = vp.id
WHERE vp.stock <> COALESCE(m.ledger, 0);

-- (ج) إجمالي الطلب = مجموع بنوده
SELECT COUNT(*) AS "مخالفات طلب≠مجموع البنود"
FROM (
  SELECT o.id
  FROM orders o
  LEFT JOIN order_items oi ON oi.order_id = o.id
  GROUP BY o.id, o.code, o.subtotal
  HAVING o.subtotal <> COALESCE(SUM(oi.subtotal), 0)
) v;

-- ═══ 12) واجهة المتجر: المنتجات المتاحة وعدد العروض ونطاق الأسعار ═══
SELECT name_ar AS "المنتج الرئيسي", name_en AS "Product",
       offers_count AS "عدد العروض", in_stock_offers AS "عروض متوفرة",
       min_price AS "أدنى سعر", max_price AS "أعلى سعر"
FROM v_storefront_products
WHERE offers_count > 0
ORDER BY offers_count DESC, name_ar
LIMIT 10;

-- ═══ 13) الإعلانات النشطة الآن ═══
SELECT code AS "الرمز", title_ar AS "العنوان", created_by_name_ar AS "المنشئ",
       discount_type AS "النوع", discount_value AS "القيمة",
       days_left AS "الأيام المتبقية", priority AS "الأولوية"
FROM v_active_ads;

-- ═══ 14) أداء الإعلانات (الوثيقة §11.10) ═══
SELECT a.code AS "الإعلان", m.stat_date AS "التاريخ",
       m.impressions AS "الظهور", m.clicks AS "النقرات",
       ROUND(m.clicks * 100.0 / NULLIF(m.impressions, 0), 1) AS "نسبة النقر %",
       m.add_to_cart AS "إضافة للسلة", m.conversions AS "التحويلات",
       m.revenue AS "الإيرادات (ريال قديم)"
FROM ad_metrics m
JOIN ads a ON a.id = m.ad_id
ORDER BY a.code, m.stat_date;

-- ═══ 15) حالة حسابات العملاء (الوثيقة §18.4) ═══
SELECT c.name AS "العميل", c.phone AS "الهاتف",
       c.status AS "الحالة", c.verified AS "مفعل",
       COUNT(DISTINCT o.id) AS "عدد الطلبات"
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.id
GROUP BY c.id, c.name, c.phone, c.status, c.verified
ORDER BY c.id;
