-- ═══════════════════════════════════════════════════════════════
-- توفير بلس (Tawfeer Plus) — البيانات الأولية (Seed Data)
-- بيانات واقعية ثنائية اللغة (عربي/إنجليزي) للقطاع الطبي اليمني
-- الأسعار بالريال اليمني القديم (العملة الأساسية)
-- تنبيه: الأسعار وأسعار الصرف والباركود وشركات التصنيع بيانات
--         توضيحية للاختبار — تُعدَّل من لوحة مشغّل النظام لاحقاً
-- التشغيل بعد 01_schema.sql:  psql -d tawfeer_plus -f 02_seed.sql
-- ═══════════════════════════════════════════════════════════════

BEGIN;

-- ═══ 1) العملات وأسعار الصرف (الوثيقة §4) ═══

INSERT INTO currencies (code, name_ar, name_en, symbol, is_base, rounding_rule, status, sort_order) VALUES
('YER', 'الريال اليمني (قديم)', 'Yemeni Rial (Old)', 'ر.ي', TRUE, 1,    'active', 1),
('YRN', 'الريال اليمني (جديد)', 'Yemeni Rial (New)', 'ر.ي.ج', FALSE, 1,  'active', 2),
('SAR', 'الريال السعودي',       'Saudi Riyal',       'ر.س',  FALSE, 0.5, 'active', 3),
('USD', 'الدولار الأمريكي',     'US Dollar',        '$',    FALSE, 0.01,'active', 4);

INSERT INTO admin_users (id, username, password_hash, name, phone, role, two_factor_enabled, status, last_login, created_at) VALUES
(1, 'admin',    'sha256:758a39c1fa56f700198b3028cc0c657a4703ab1a7c0af9ef75c7a44881a542f6', 'عبدالله المؤيد — مشغّل النظام', '+967-770-111-222', 'super_admin', TRUE, 'active', '2026-12-22 09:15:00', '2026-01-01 08:00:00'),
(2, 'support1', 'sha256:ed544a7f311a816dc2c7aa4b367559549f64910bb047993b229725611ffc3d44', 'ريم الحمادي — خدمة العملاء',    '+967-770-333-444', 'support',     TRUE, 'active', '2026-12-22 08:40:00', '2026-02-10 08:00:00');

INSERT INTO exchange_rates (id, currency_code, rate_to_old_yer, effective_date, status, note, created_by_admin_id, created_at) VALUES
(1, 'YER',    1.0000,  '2026-01-01', 'active',   'العملة الأساسية', 1, '2026-01-01 08:00:00'),
(2, 'YRN',  250.0000,  '2026-01-01', 'active',   'الريال الجديد = 250 ريال قديم', 1, '2026-01-01 08:00:00'),
(3, 'SAR',  570.0000,  '2026-11-01', 'inactive', 'سعر سابق', 1, '2026-11-01 08:00:00'),
(4, 'SAR',  576.0000,  '2026-12-01', 'active',   NULL, 1, '2026-12-01 08:00:00'),
(5, 'USD', 2140.0000,  '2026-11-01', 'inactive', 'سعر سابق', 1, '2026-11-01 08:00:00'),
(6, 'USD', 2160.0000,  '2026-12-01', 'active',   NULL, 1, '2026-12-01 08:00:00');

-- ═══ 2) مستخدمو مشغّل النظام (الوثيقة §2.1) ═══
-- كلمات المرور في الـ README — يجب تغييرها فوراً بعد النشر
-- (أُدخل الجدول أعلاه قبل أسعار الصرف لاعتماد المفاتيح الخارجية)

-- ═══ 3) التجار وحسابات دخولهم (الوثيقة §2.2 و§18.1) ═══

INSERT INTO vendors (id, slug, name_ar, name_en, logo_url, banner_url, desc_ar, desc_en,
                     contact_phone, contact_email, contact_whatsapp, address, status,
                     commission, settings, featured, created_at, updated_at) VALUES
(1, 'al-noor-medical', 'النور للمستلزمات الطبية', 'Al-Noor Medical Supplies',
 '/assets/vendors/al-noor-logo.png', '/assets/vendors/al-noor-banner.jpg',
 'متجر متخصص في المستلزمات الطبية ومواد التعقيم منذ 2015، وكيل معتمد لعدة شركات مصنعة.',
 'Specialized medical supplies retailer since 2015, authorized agent for several manufacturers.',
 '+967-777-100-200', 'info@alnoor-med.example.ye', '+967-777-100-200',
 'صنعاء - شارع الزراعة - جوار مستشفى الثورة', 'active', 5.00,
 '{"currency":"YER","minOrder":3000,"shippingFlat":1500,"freeShippingAbove":50000,"returnPolicy":"استرجاع خلال 7 أيام للمنتجات غير المفتوحة","workingHours":"السبت-الخميس 8:00-17:00"}',
 TRUE, '2026-06-10 10:00:00', '2026-12-01 10:00:00'),

(2, 'al-shifa-pharma', 'الشفاء فارم', 'Al-Shifa Pharma',
 '/assets/vendors/al-shifa-logo.png', '/assets/vendors/al-shifa-banner.jpg',
 'مورد أدوية ومستهلكات طبية للمستشفيات والصيدليات في محافظات الجنوب.',
 'Supplier of medicines and medical consumables for hospitals and pharmacies in the southern governorates.',
 '+967-773-500-600', 'sales@alshifa.example.ye', '+967-773-500-600',
 'عدن - كريتر - شارع الميدان', 'active', 4.50,
 '{"currency":"YER","minOrder":2000,"shippingFlat":1500,"freeShippingAbove":100000,"returnPolicy":"استرجاع خلال 3 أيام مع الغلاف الأصلي","workingHours":"السبت-الخميس 8:30-16:30"}',
 FALSE, '2026-07-02 09:00:00', '2026-11-20 09:00:00'),

(3, 'hayat-medical', 'بيت الحياة الطبي', 'Hayat Medical House',
 '/assets/vendors/hayat-logo.png', '/assets/vendors/hayat-banner.jpg',
 'أجهزة ومعدات طبية ومستلزمات تمريض ورعاية مرضى، مع خدمة صيانة الأجهزة.',
 'Medical devices, nursing and patient-care supplies, with device maintenance service.',
 '+967-712-700-800', 'info@hayat-med.example.ye', '+967-712-700-800',
 'تعز - جولة المتحف - مقابل مستوصف الرحمة', 'active', 5.00,
 '{"currency":"YER","minOrder":2500,"shippingFlat":1500,"freeShippingAbove":50000,"returnPolicy":"لا تُسترجع المستهلكات المفتوحة","workingHours":"السبت-الخميس 8:00-16:00"}',
 FALSE, '2026-08-15 11:00:00', '2026-11-28 11:00:00');

INSERT INTO vendor_users (id, vendor_id, username, password_hash, status, last_login, created_at) VALUES
(1, 1, 'noor_admin',  'sha256:2da9eed1f13c6d0d7c41808108507e92ec8e134b2ed1dcd91a8b135afa01b958', 'active', '2026-12-22 09:00:00', '2026-06-10 10:30:00'),
(2, 2, 'shifa_admin', 'sha256:6f0d481ea4d885d6b8c4668ff870ecb3d290aa055e353475bcbd2ead8872bdfb', 'active', '2026-12-21 14:20:00', '2026-07-02 09:30:00'),
(3, 3, 'hayat_admin', 'sha256:0080b028c683a118f7a12d9536ccaab2b3e3b9257c69b10809c8c6eb153bb662', 'active', '2026-12-20 10:10:00', '2026-08-15 11:30:00');

-- ═══ 4) الكتالوج المركزي: مجموعات → عائلات → أنواع → أوراق ═══

INSERT INTO product_groups (id, slug, name_ar, name_en, icon, sort_order, is_active) VALUES
(1, 'ppe',  'مستلزمات الوقاية الشخصية', 'Personal Protective Equipment', 'shield', 1, TRUE),
(2, 'consumables', 'المستهلكات الطبية', 'Medical Consumables', 'box', 2, TRUE),
(3, 'devices', 'الأجهزة والمعدات الطبية', 'Medical Devices & Equipment', 'device', 3, TRUE),
(4, 'lab', 'مستلزمات المختبرات', 'Laboratory Supplies', 'flask', 4, TRUE),
(5, 'surgical', 'الأدوات الجراحية', 'Surgical Instruments', 'scalpel', 5, TRUE),
(6, 'nursing', 'مستلزمات التمريض والرعاية', 'Nursing & Care Supplies', 'heart', 6, TRUE);

INSERT INTO product_families (id, group_id, slug, name_ar, name_en, sort_order) VALUES
(1, 1, 'gloves',   'القفازات الطبية', 'Medical Gloves', 1),
(2, 1, 'masks',    'الكمامات وأقنعة الوجه', 'Masks & Respirators', 2),
(3, 1, 'apparel',  'الملابس الواقية', 'Protective Apparel', 3),
(4, 2, 'dressings','الضمادات والشاش', 'Dressings & Gauze', 1),
(5, 2, 'syringes', 'السرنجات والإبر', 'Syringes & Needles', 2),
(6, 2, 'iv-fluids','المحاليل وحقن الوريد', 'IV Solutions & Sets', 3),
(7, 2, 'disinfection','مواد التعقيم والتطهير', 'Disinfection & Sterilization', 4),
(8, 3, 'monitoring','أجهزة القياس والمراقبة', 'Monitoring & Measuring Devices', 1),
(9, 3, 'oxygen',   'أجهزة الأكسجين والتنفس', 'Oxygen & Respiratory', 2),
(10, 4, 'lab-tubes','الأنابيب والأوعية المخبرية', 'Lab Tubes & Ware', 1),
(11, 5, 'suturing','أدوات الخياطة والتشريح', 'Suturing & Dissection', 1),
(12, 6, 'wound-care','رعاية الجروح', 'Wound Care', 1),
(13, 6, 'patient-care','مستلزمات المرضى', 'Patient Care Supplies', 2);

INSERT INTO product_types (id, family_id, slug, name_ar, name_en, attrs_template, sort_order) VALUES
(1, 1, 'exam-glove', 'قفاز فحص طبي', 'Examination Glove',
 '[{"key":"material","name_ar":"المادة","name_en":"Material","required":true},{"key":"size","name_ar":"المقاس","name_en":"Size","required":true},{"key":"sterile","name_ar":"معقم","name_en":"Sterile"},{"key":"powder","name_ar":"البودرة","name_en":"Powder"}]', 1),
(2, 1, 'surgical-glove', 'قفاز جراحي معقم', 'Sterile Surgical Glove',
 '[{"key":"material","name_ar":"المادة","name_en":"Material","required":true},{"key":"size","name_ar":"المقاس","name_en":"Size","required":true}]', 2),
(3, 2, 'surgical-mask', 'كمامة جراحية', 'Surgical Mask',
 '[{"key":"layers","name_ar":"عدد الطبقات","name_en":"Layers","required":true},{"key":"strap","name_ar":"نوع الرباط","name_en":"Strap Type"}]', 1),
(4, 2, 'n95-respirator', 'قناع تنفسي N95', 'N95 Respirator',
 '[{"key":"valve","name_ar":"صمام الزفير","name_en":"Exhale Valve"}]', 2),
(5, 3, 'medical-gown', 'عباءة طبية', 'Medical Gown',
 '[{"key":"size","name_ar":"المقاس","name_en":"Size","required":true},{"key":"sterile","name_ar":"معقم","name_en":"Sterile"}]', 1),
(6, 4, 'medical-gauze', 'شاش طبي', 'Medical Gauze',
 '[{"key":"size_cm","name_ar":"المقاس (سم)","name_en":"Size (cm)","required":true},{"key":"sterile","name_ar":"معقم","name_en":"Sterile"}]', 1),
(7, 4, 'adhesive-bandage', 'لصقة جروح', 'Adhesive Bandage',
 '[{"key":"size","name_ar":"المقاس","name_en":"Size"}]', 2),
(8, 5, 'disposable-syringe', 'سرنجة ثلاثية', 'Disposable Syringe',
 '[{"key":"volume_ml","name_ar":"الحجم (مل)","name_en":"Volume (ml)","required":true}]', 1),
(9, 5, 'hypodermic-needle', 'إبرة حقن', 'Hypodermic Needle',
 '[{"key":"gauge","name_ar":"القياس","name_en":"Gauge","required":true}]', 2),
(10, 6, 'iv-solution', 'محلول وريدي', 'IV Solution',
 '[{"key":"volume_ml","name_ar":"الحجم (مل)","name_en":"Volume (ml)","required":true}]', 1),
(11, 6, 'iv-admin-set', 'طقم حقن وريدي', 'IV Administration Set',
 '[{"key":"drip","name_ar":"نوع القطارة","name_en":"Drip Type"}]', 2),
(12, 7, 'hand-sanitizer', 'معقم أيدي كحولي', 'Alcohol Hand Sanitizer',
 '[{"key":"volume_l","name_ar":"الحجم (لتر)","name_en":"Volume (L)","required":true}]', 1),
(13, 7, 'medical-alcohol', 'كحول طبي', 'Medical Alcohol',
 '[{"key":"concentration","name_ar":"التركيز","name_en":"Concentration","required":true},{"key":"volume_ml","name_ar":"الحجم (مل)","name_en":"Volume (ml)"}]', 2),
(14, 8, 'bp-monitor', 'جهاز قياس ضغط الدم', 'Blood Pressure Monitor',
 '[{"key":"type","name_ar":"النوع","name_en":"Type","required":true},{"key":"cuff","name_ar":"حجم العصابة","name_en":"Cuff Size"}]', 1),
(15, 8, 'thermometer', 'ترمومتر طبي', 'Medical Thermometer',
 '[{"key":"type","name_ar":"النوع","name_en":"Type","required":true}]', 2),
(16, 9, 'oxygen-mask', 'قناع أكسجين', 'Oxygen Mask',
 '[{"key":"type","name_ar":"النوع","name_en":"Type"},{"key":"age","name_ar":"الفئة العمرية","name_en":"Age Group"}]', 1),
(17, 10, 'edta-tube', 'أنبوب أخذ عينة EDTA', 'EDTA Sample Tube',
 '[{"key":"volume_ml","name_ar":"الحجم (مل)","name_en":"Volume (ml)","required":true}]', 1),
(18, 11, 'suture', 'خيط جراحي', 'Suture',
 '[{"key":"material","name_ar":"الخامة","name_en":"Material","required":true},{"key":"size","name_ar":"المقاس","name_en":"Size","required":true}]', 1),
(19, 12, 'wound-dressing', 'ضماد جروح', 'Wound Dressing Pad',
 '[{"key":"size_cm","name_ar":"المقاس (سم)","name_en":"Size (cm)","required":true}]', 1),
(20, 13, 'bed-pad', 'واقٍ سريري', 'Disposable Bed Pad',
 '[{"key":"size_cm","name_ar":"المقاس (سم)","name_en":"Size (cm)","required":true}]', 1);

INSERT INTO product_leaves (id, type_id, slug, name_ar, name_en, attrs) VALUES
(1, 1, 'nitrile-m-pf', 'قفاز فحص طبي نتريل مقاس M خالٍ من البودرة', 'Nitrile Examination Glove M Powder-Free',
 '[{"key":"material","value":"Nitrile","value_ar":"نتريل"},{"key":"size","value":"M","value_ar":"M"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]'),
(2, 1, 'nitrile-l-pf', 'قفاز فحص طبي نتريل مقاس L خالٍ من البودرة', 'Nitrile Examination Glove L Powder-Free',
 '[{"key":"material","value":"Nitrile","value_ar":"نتريل"},{"key":"size","value":"L","value_ar":"L"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]'),
(3, 1, 'latex-m-pf', 'قفاز فحص طبي لاتكس مقاس M خالٍ من البودرة', 'Latex Examination Glove M Powder-Free',
 '[{"key":"material","value":"Latex","value_ar":"لاتكس"},{"key":"size","value":"M","value_ar":"M"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]'),
(4, 2, 'surg-latex-m', 'قفاز جراحي معقم لاتكس مقاس M', 'Sterile Surgical Glove Latex M',
 '[{"key":"material","value":"Latex","value_ar":"لاتكس"},{"key":"size","value":"M","value_ar":"M"}]'),
(5, 3, 'mask-3ply-ear', 'كمامة جراحية 3 طبقات برباط أذن', 'Surgical Mask 3-Ply Earloop',
 '[{"key":"layers","value":"3","value_ar":"3"},{"key":"strap","value":"Earloop","value_ar":"رباط أذن"}]'),
(6, 4, 'n95-nov', 'قناع N95 بدون صمام', 'N95 Respirator Without Valve',
 '[{"key":"valve","value":"No","value_ar":"بدون"}]'),
(7, 5, 'gown-l-sterile', 'عباءة طبية معقمة مقاس L', 'Sterile Medical Gown Size L',
 '[{"key":"size","value":"L","value_ar":"L"},{"key":"sterile","value":"Yes","value_ar":"نعم"}]'),
(8, 6, 'gauze-10-sterile', 'شاش طبي معقم 10×10 سم', 'Sterile Medical Gauze 10x10 cm',
 '[{"key":"size_cm","value":"10x10","value_ar":"10×10"},{"key":"sterile","value":"Yes","value_ar":"نعم"}]'),
(9, 12, 'sanitizer-1l', 'معقم أيدي كحولي 1 لتر', 'Alcohol Hand Sanitizer 1 Liter',
 '[{"key":"volume_l","value":"1","value_ar":"1"}]'),
(10, 12, 'sanitizer-5l', 'معقم أيدي كحولي 5 لتر', 'Alcohol Hand Sanitizer 5 Liters',
 '[{"key":"volume_l","value":"5","value_ar":"5"}]'),
(11, 13, 'alcohol-70-500', 'كحول طبي 70% عبوة 500 مل', 'Medical Alcohol 70% 500ml',
 '[{"key":"concentration","value":"70%","value_ar":"70%"},{"key":"volume_ml","value":"500","value_ar":"500"}]'),
(12, 8, 'syringe-5ml', 'سرنجة ثلاثية 5 مل', 'Disposable Syringe 5ml',
 '[{"key":"volume_ml","value":"5","value_ar":"5"}]'),
(13, 8, 'syringe-10ml', 'سرنجة ثلاثية 10 مل', 'Disposable Syringe 10ml',
 '[{"key":"volume_ml","value":"10","value_ar":"10"}]'),
(14, 11, 'iv-set-standard', 'طقم حقن وريدي عادي', 'Standard IV Administration Set',
 '[{"key":"drip","value":"Standard","value_ar":"عادية"}]'),
(15, 14, 'bp-digital', 'جهاز قياس ضغط دم رقمي', 'Digital Blood Pressure Monitor',
 '[{"key":"type","value":"Digital","value_ar":"رقمي"},{"key":"cuff","value":"Standard (22-32cm)","value_ar":"قياسي 22-32سم"}]'),
(16, 15, 'therm-digital', 'ترمومتر طبي رقمي', 'Digital Medical Thermometer',
 '[{"key":"type","value":"Digital","value_ar":"رقمي"}]'),
(17, 16, 'o2-mask-simple', 'قناع أكسجين بسيط للبالغين', 'Adult Simple Oxygen Mask',
 '[{"key":"type","value":"Simple","value_ar":"بسيط"},{"key":"age","value":"Adult","value_ar":"بالغين"}]'),
(18, 17, 'edta-4ml', 'أنبوب EDTA بنفسجي 4 مل', 'EDTA Tube Purple 4ml',
 '[{"key":"volume_ml","value":"4","value_ar":"4"}]'),
(19, 18, 'silk-3-0', 'خيط جراحي حريري 3-0', 'Silk Suture 3-0',
 '[{"key":"material","value":"Silk","value_ar":"حريري"},{"key":"size","value":"3-0","value_ar":"3-0"}]'),
(20, 19, 'wound-pad-10', 'ضماد جروح معقم 10×10 سم', 'Sterile Wound Dressing Pad 10x10 cm',
 '[{"key":"size_cm","value":"10x10","value_ar":"10×10"}]'),
(21, 20, 'bed-pad-6090', 'واقٍ سريري 60×90 سم', 'Disposable Bed Pad 60x90 cm',
 '[{"key":"size_cm","value":"60x90","value_ar":"60×90"}]');

-- ═══ 5) الشركات المصنعة (تابعة للتجار — الوثيقة §2.3) ═══

INSERT INTO manufacturers (id, vendor_id, slug, name_ar, name_en, country_ar, country_en, certificates, desc_ar, desc_en, created_at) VALUES
(1, 1, 'middle-east-medical', 'الشرق الأوسط للمستلزمات الطبية', 'Middle East Medical Supplies Co.', 'اليمن', 'Yemen',
 '[{"code":"ISO13485","name_ar":"آيزو 13485","name_en":"ISO 13485"},{"code":"CE","name_ar":"علامة CE","name_en":"CE Mark"}]',
 'شركة يمنية لتعبئة وتغليف المستلزمات الطبية — صنعاء.', 'Yemeni medical supplies packing company — Sana''a.', '2026-06-11 10:00:00'),
(2, 1, 'gulf-medical', 'الخليج للصناعات الطبية', 'Gulf Medical Industries', 'السعودية', 'Saudi Arabia',
 '[{"code":"CE","name_ar":"علامة CE","name_en":"CE Mark"},{"code":"FDA","name_ar":"موافقة FDA","name_en":"FDA Approved"}]',
 'شركة سعودية لإنتاج المستهلكات الطبية والمطهرات.', 'Saudi company producing medical consumables and disinfectants.', '2026-06-11 10:05:00'),
(3, 2, 'safemed-medical', 'سيفميد الطبية', 'SafeMed Medical Co.', 'الصين', 'China',
 '[{"code":"ISO13485","name_ar":"آيزو 13485","name_en":"ISO 13485"},{"code":"CE","name_ar":"علامة CE","name_en":"CE Mark"}]',
 'مصنع صيني متخصص في القفازات والكمامات ومستلزمات الوقاية.', 'Chinese factory specialized in gloves, masks and PPE.', '2026-07-03 09:00:00'),
(4, 2, 'nile-pharma', 'النيل فارم', 'Nile Pharma', 'مصر', 'Egypt',
 '[{"code":"ISO13485","name_ar":"آيزو 13485","name_en":"ISO 13485"},{"code":"GMP","name_ar":"ممارسات التصنيع الجيد","name_en":"GMP"}]',
 'شركة مصرية لإنتاج المستهلكات الطبية والمستلزمات المخبرية.', 'Egyptian company producing medical consumables and lab supplies.', '2026-07-03 09:10:00'),
(5, 3, 'al-amal-medical', 'الأمل للصناعات الطبية', 'Al-Amal Medical Industries', 'الأردن', 'Jordan',
 '[{"code":"ISO13485","name_ar":"آيزو 13485","name_en":"ISO 13485"},{"code":"CE","name_ar":"علامة CE","name_en":"CE Mark"},{"code":"FDA","name_ar":"موافقة FDA","name_en":"FDA Approved"}]',
 'مصنع أردني للأجهزة الطبية ومستلزمات التمريض.', 'Jordanian factory for medical devices and nursing supplies.', '2026-08-16 10:00:00');

-- ═══ 6) المنتجات (أوراق × شركات) ═══

INSERT INTO products (id, leaf_id, manufacturer_id, name_ar, name_en, desc_ar, desc_en, model, unit_ar, unit_en, pack_factor, barcode, attrs, status) VALUES
(1, 1, 1, 'قفاز فحص طبي نتريل مقاس M خالٍ من البودرة', 'Nitrile Examination Glove M Powder-Free',
 'قفازات فحص طبية نتريل خالية من البودرة، مقاومة للثقب ومناسبة للاستخدام العام والمخابر. يُخزن في مكان جاف بعيداً عن الضوء المباشر.',
 'Powder-free nitrile examination gloves, puncture-resistant, suitable for general and laboratory use. Store in a dry place away from direct sunlight.',
 'NS-M-100', 'علبة', 'Box', 100, 'TWP-0000101',
 '[{"key":"material","value":"Nitrile","value_ar":"نتريل"},{"key":"size","value":"M","value_ar":"M"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]', 'active'),
(2, 2, 1, 'قفاز فحص طبي نتريل مقاس L خالٍ من البودرة', 'Nitrile Examination Glove L Powder-Free',
 'قفازات فحص نتريل مقاس L خالية من البودرة لليدين الكبيرة.', 'Powder-free nitrile examination gloves size L for larger hands.',
 'NS-L-100', 'علبة', 'Box', 100, 'TWP-0000102',
 '[{"key":"material","value":"Nitrile","value_ar":"نتريل"},{"key":"size","value":"L","value_ar":"L"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]', 'active'),
(3, 4, 2, 'قفاز جراحي معقم لاتكس مقاس M', 'Sterile Surgical Glove Latex M',
 'قفازات جراحية معقمة أحادية الاستخدام، معقمة بالإشعاع ومغلفة بشكل فردي.', 'Single-use sterile surgical gloves, radiation sterilized, individually wrapped.',
 'SG-M-50', 'علبة', 'Box', 50, 'TWP-0000103',
 '[{"key":"material","value":"Latex","value_ar":"لاتكس"},{"key":"size","value":"M","value_ar":"M"}]', 'active'),
(4, 8, 4, 'شاش طبي معقم 10×10 سم', 'Sterile Medical Gauze 10x10 cm',
 'لفات شاش طبي معقم 10×10 سم عالية الامتصاص، ملفوفة بشكل فردي.', 'Sterile high-absorbency 10x10 cm medical gauze rolls, individually wrapped.',
 'NP-GZ-1025', 'علبة', 'Box', 25, 'TWP-0000104',
 '[{"key":"size_cm","value":"10x10","value_ar":"10×10"},{"key":"sterile","value":"Yes","value_ar":"نعم"}]', 'active'),
(5, 10, 2, 'معقم أيدي كحولي 5 لتر', 'Alcohol Hand Sanitizer 5 Liters',
 'معقم أيدي كحولي بتركيز 70% مع مرطب، عبوة جالون 5 لتر للاستخدام المؤسسي.', '70% alcohol hand sanitizer with moisturizer, 5-liter gallon for institutional use.',
 'GM-SAN-5L', 'جالون', 'Gallon', 1, 'TWP-0000105',
 '[{"key":"volume_l","value":"5","value_ar":"5"}]', 'active'),
(6, 16, 5, 'ترمومتر طبي رقمي', 'Digital Medical Thermometer',
 'ترمومتر رقمي مرن من الأمل بعرض سريع خلال 10 ثوانٍ وحافظة حفظ، يباع من متجر النور وبيت الحياة (منتج واحد — عدة متاجر).', 'Flexible digital thermometer by Al-Amal, 10-second quick read with storage case. Sold by Al-Noor and Hayat Medical (one product, multiple vendors).',
 'AM-TH-01', 'قطعة', 'Unit', 1, 'TWP-0000106',
 '[{"key":"type","value":"Digital","value_ar":"رقمي"}]', 'active'),
(7, 1, 3, 'قفاز فحص طبي نتريل مقاس M خالٍ من البودرة', 'Nitrile Examination Glove M Powder-Free',
 'قفازات نتريل سوداء خالية من البودرة من إنتاج سيفميد، ملمس ناعم ومقاومة كيميائية جيدة.', 'Black powder-free nitrile gloves by SafeMed, soft feel and good chemical resistance.',
 'SM-NM-100', 'علبة', 'Box', 100, 'TWP-0000107',
 '[{"key":"material","value":"Nitrile","value_ar":"نتريل"},{"key":"size","value":"M","value_ar":"M"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]', 'active'),
(8, 5, 3, 'كمامة جراحية 3 طبقات برباط أذن', 'Surgical Mask 3-Ply Earloop',
 'كمامات جراحية 3 طبقات برباط أذن مرن، كفاءة ترشيح منخفض الضغط منخفضة التنفس، مغلفة 50 كمامة.', '3-ply surgical masks with elastic earloops, low breathing resistance, boxed 50 pcs.',
 'SM-SM-50', 'علبة', 'Box', 50, 'TWP-0000108',
 '[{"key":"layers","value":"3","value_ar":"3"},{"key":"strap","value":"Earloop","value_ar":"رباط أذن"}]', 'active'),
(9, 9, 3, 'معقم أيدي كحولي 1 لتر', 'Alcohol Hand Sanitizer 1 Liter',
 'معقم أيدي كحولي 1 لتر بعبوة مضخة، تركيز 70% وفق توصيات منظمة الصحة العالمية.', '1-liter pump bottle alcohol hand sanitizer, 70% per WHO recommendations.',
 'SM-SAN-1L', 'زجاجة', 'Bottle', 1, 'TWP-0000109',
 '[{"key":"volume_l","value":"1","value_ar":"1"}]', 'active'),
(10, 12, 4, 'سرنجة ثلاثية 5 مل', 'Disposable Syringe 5ml',
 'سرنجة ثلاثية 5 مل مع إبرة 23G، معقمة وأحادية الاستخدام، علبة 100 قطعة.', '5ml three-part syringe with 23G needle, sterile, single-use, box of 100.',
 'NP-SY-5', 'علبة', 'Box', 100, 'TWP-0000110',
 '[{"key":"volume_ml","value":"5","value_ar":"5"}]', 'active'),
(11, 6, 3, 'قناع N95 بدون صمام', 'N95 Respirator Without Valve',
 'أقنعة N95 بدون صمام بكفاءة ترشيح 95% للجسيمات، علبة 20 قطعة.', 'N95 respirators without valve, 95% particle filtration efficiency, box of 20.',
 'SM-N95-20', 'علبة', 'Box', 20, 'TWP-0000111',
 '[{"key":"valve","value":"No","value_ar":"بدون"}]', 'active'),
(12, 14, 4, 'طقم حقن وريدي عادي', 'Standard IV Administration Set',
 'طقم حقن وريدي بقطارة عادية وخط أنبوب 150 سم مع إبرة هواء.', 'Standard IV administration set with regular drip chamber and 150cm line with air needle.',
 'NP-IV-01', 'قطعة', 'Unit', 1, 'TWP-0000112',
 '[{"key":"drip","value":"Standard","value_ar":"عادية"}]', 'active'),
(13, 18, 4, 'أنبوب EDTA بنفسجي 4 مل', 'EDTA Tube Purple 4ml',
 'أنابيب سحب دم EDTA بغطاء بنفسجي 4 مل لتحاليل الدم الكامل، علبة 100 أنبوب.', 'Purple-cap 4ml EDTA blood collection tubes for CBC tests, box of 100.',
 'NP-ED-100', 'علبة', 'Box', 100, 'TWP-0000113',
 '[{"key":"volume_ml","value":"4","value_ar":"4"}]', 'active'),
(14, 1, 5, 'قفاز فحص طبي نتريل مقاس M خالٍ من البودرة', 'Nitrile Examination Glove M Powder-Free',
 'قفازات نتريل زرقاء خالية من البودرة من إنتاج الأمل، معالجة سطحياً لسهولة اللبس.', 'Blue powder-free nitrile gloves by Al-Amal, surface-treated for easy donning.',
 'AM-NG-100', 'علبة', 'Box', 100, 'TWP-0000114',
 '[{"key":"material","value":"Nitrile","value_ar":"نتريل"},{"key":"size","value":"M","value_ar":"M"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]', 'active'),
(15, 15, 5, 'جهاز قياس ضغط دم رقمي', 'Digital Blood Pressure Monitor',
 'جهاز قياس ضغط رقمي بشاشة LCD مع عصابة قياسية وذاكرة لآخر 60 قياساً ومحول كهربائي وحقيبة حفظ.', 'Digital BP monitor with LCD, standard cuff, last-60-reading memory, AC adapter and carry bag.',
 'AM-BPM-D1', 'قطعة', 'Unit', 1, 'TWP-0000115',
 '[{"key":"type","value":"Digital","value_ar":"رقمي"},{"key":"cuff","value":"Standard (22-32cm)","value_ar":"قياسي 22-32سم"}]', 'active'),
(16, 17, 5, 'قناع أكسجين بسيط للبالغين', 'Adult Simple Oxygen Mask',
 'قناع أكسجين بسيط للبالغين مع أنبوب توصيل 2 متر وفتحات جانبية للتهوية.', 'Adult simple oxygen mask with 2-meter connecting tube and side vents.',
 'AM-O2-S', 'قطعة', 'Unit', 1, 'TWP-0000117',
 '[{"key":"type","value":"Simple","value_ar":"بسيط"},{"key":"age","value":"Adult","value_ar":"بالغين"}]', 'active'),
(18, 21, 5, 'واقٍ سريري 60×90 سم', 'Disposable Bed Pad 60x90 cm',
 'واقٍ سريري مايبس من طبقتين مع حاشية مانعة للتسرب، عبوة 10 قطع.', 'Two-layer absorbent disposable bed pad with leak-proof border, pack of 10.',
 'AM-BP-6090', 'عبوة', 'Pack', 10, 'TWP-0000118',
 '[{"key":"size_cm","value":"60x90","value_ar":"60×90"}]', 'active'),
(19, 19, 5, 'خيط جراحي حريري 3-0', 'Silk Suture 3-0',
 'خيط جراحة حريري منسوج 3-0 بإبرة قطع 3/8 دائرة، علبة 36 ظرفاً.', 'Braided silk suture 3-0 with 3/8 circle cutting needle, box of 36 foils.',
 'AM-SUT-36', 'علبة', 'Box', 36, 'TWP-0000119',
 '[{"key":"material","value":"Silk","value_ar":"حريري"},{"key":"size","value":"3-0","value_ar":"3-0"}]', 'active'),
(20, 20, 5, 'ضماد جروح معقم 10×10 سم', 'Sterile Wound Dressing Pad 10x10 cm',
 'ضمادات قطنية معقمة 10×10 سم مع حاشية لاصقة، عبوة 10 قطع.', 'Sterile cotton wound dressing pads 10x10 cm with adhesive border, pack of 10.',
 'AM-WD-1010', 'عبوة', 'Pack', 10, 'TWP-0000120',
 '[{"key":"size_cm","value":"10x10","value_ar":"10×10"}]', 'active'),
(21, 3, 1, 'قفاز فحص طبي لاتكس مقاس M خالٍ من البودرة', 'Latex Examination Glove M Powder-Free',
 'قفازات فحص لاتكس طبيعي خالية من البودرة مع مبيّض داخلي.', 'Natural latex powder-free examination gloves with inner coating.',
 'NS-LT-100', 'علبة', 'Box', 100, 'TWP-0000121',
 '[{"key":"material","value":"Latex","value_ar":"لاتكس"},{"key":"size","value":"M","value_ar":"M"},{"key":"sterile","value":"No","value_ar":"لا"},{"key":"powder","value":"Powder-Free","value_ar":"خالٍ من البودرة"}]', 'active'),
(22, 7, 2, 'عباءة طبية معقمة مقاس L', 'Sterile Medical Gown Size L',
 'عباءة طبية معقمة مقاس L مقاومة للسوائل مع أحزمة خلفية، عبوة 10 قطع.', 'Sterile fluid-resistant medical gown size L with back ties, pack of 10.',
 'GM-GW-L10', 'عبوة', 'Pack', 10, 'TWP-0000122',
 '[{"key":"size","value":"L","value_ar":"L"},{"key":"sterile","value":"Yes","value_ar":"نعم"}]', 'active'),
(23, 11, 4, 'كحول طبي 70% عبوة 500 مل', 'Medical Alcohol 70% 500ml',
 'كحول إيثيلي طبي بتركيز 70% للتعقيم والتطهير، زجاجة 500 مل.', '70% ethyl medical alcohol for sterilization and disinfection, 500ml bottle.',
 'NP-AL-500', 'زجاجة', 'Bottle', 1, 'TWP-0000123',
 '[{"key":"concentration","value":"70%","value_ar":"70%"},{"key":"volume_ml","value":"500","value_ar":"500"}]', 'active'),
(24, 13, 4, 'سرنجة ثلاثية 10 مل', 'Disposable Syringe 10ml',
 'سرنجة ثلاثية 10 مل مع إبرة 21G، معقمة وأحادية الاستخدام، علبة 100 قطعة.', '10ml three-part syringe with 21G needle, sterile, single-use, box of 100.',
 'NP-SY-10', 'علبة', 'Box', 100, 'TWP-0000124',
 '[{"key":"volume_ml","value":"10","value_ar":"10"}]', 'active');

-- ═══ 7) عروض التجار (الأسعار بالريال القديم + تسعير متدرج) ═══

INSERT INTO vendor_products (id, vendor_id, product_id, price, compare_price, currency, stock,
                             low_stock_threshold, sku, barcode, status, featured, min_qty, max_qty,
                             tier_pricing, title_override_ar, title_override_en, created_at, updated_at) VALUES
-- متجر النور للمستلزمات الطبية
(1, 1, 1,  7800.00, 8500.00, 'YER', 148, 10, 'NS-NR-100M', 'TWP-0000101', 'active', TRUE, 1, 0,
 '[{"qty":10,"price":7500},{"qty":50,"price":7200}]', 'قفازات نتريل الشرق الأوسط — جودة عالية', 'Al-Sharq Nitrile Gloves — High Quality', '2026-06-15 09:00:00', '2026-12-10 09:00:00'),
(2, 1, 2,  7900.00, NULL,     'YER', 120, 10, 'NS-NR-100L', 'TWP-0000102', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-06-15 09:05:00', '2026-11-01 09:00:00'),
(3, 1, 3,  9500.00, 10500.00, 'YER', 40,  5,  'NS-SG-M50',  'TWP-0000103', 'active', FALSE, 1, 20, '[]', NULL, NULL, '2026-06-20 10:00:00', '2026-11-05 10:00:00'),
(4, 1, 4,  350.00,  400.00,   'YER', 300, 20,  'NS-GZ-25',   'TWP-0000104', 'active', FALSE, 1, 0,
 '[{"qty":100,"price":330}]', NULL, NULL, '2026-06-25 11:00:00', '2026-11-20 11:00:00'),
(5, 1, 5,  9800.00, 11000.00, 'YER', 25,  5,   'NS-SAN-5L',  'TWP-0000105', 'active', TRUE, 1, 10, '[]', 'معقم الخليج الجالون — عرض المؤسسات', 'Gulf Sanitizer Gallon — Institutions Offer', '2026-07-01 12:00:00', '2026-12-05 12:00:00'),
(6, 1, 6,  6500.00, 7000.00,  'YER', 4,   5,   'NS-TH-01',   'TWP-0000106', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-07-10 13:00:00', '2026-12-18 13:00:00'),
(7, 1, 20, 850.00,  950.00,   'YER', 500, 30,   'NS-WD-10',   'TWP-0000120', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-08-01 14:00:00', '2026-11-25 14:00:00'),
-- متجر الشفاء فارم
(8, 2, 7,  7500.00, 8200.00,  'YER', 160, 10,  'SF-NM-100M', 'TWP-0000107', 'active', TRUE, 1, 0, '[]', 'قفازات سيفميد السوداء — عروض جيدة', 'SafeMed Black Gloves — Great Value', '2026-07-05 09:00:00', '2026-12-08 09:00:00'),
(9, 2, 8,  3200.00, 3600.00,  'YER', 180, 20,  'SF-SM-50',   'TWP-0000108', 'active', TRUE, 1, 0,
 '[{"qty":20,"price":3000}]', 'كمامات سيفميد — توصيل مجاني للكميات', 'SafeMed Masks — Free Bulk Delivery', '2026-07-08 09:30:00', '2026-12-12 09:30:00'),
(10, 2, 9, 2900.00, 3200.00,  'YER', 199, 10,  'SF-SAN-1L',  'TWP-0000109', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-07-12 10:00:00', '2026-12-05 10:00:00'),
(11, 2, 10, 4800.00, 5200.00, 'YER', 140, 10,  'SF-SY-5',    'TWP-0000110', 'active', FALSE, 1, 0,
 '[{"qty":10,"price":4600}]', NULL, NULL, '2026-07-15 10:30:00', '2026-12-12 10:30:00'),
(12, 2, 11, 3500.00, 3900.00, 'YER', 55,  10,  'SF-N95-20',  'TWP-0000111', 'active', TRUE, 1, 0, '[]', NULL, NULL, '2026-07-20 11:00:00', '2026-12-15 11:00:00'),
(13, 2, 12, 1450.00, NULL,    'YER', 240, 20,  'SF-IV-01',   'TWP-0000112', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-08-01 11:30:00', '2026-11-30 11:30:00'),
(14, 2, 13, 950.00,  1050.00, 'YER', 80,  10,  'SF-ED-100',  'TWP-0000113', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-08-10 12:00:00', '2026-12-01 12:00:00'),
-- بيت الحياة الطبي
(15, 3, 14, 8200.00, 8800.00, 'YER', 90,  10,  'HY-NG-100M', 'TWP-0000114', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-08-20 09:00:00', '2026-12-01 09:00:00'),
(16, 3, 15, 48000.00, 52000.00,'YER', 11,  3,   'HY-BPM-D1',  'TWP-0000115', 'active', TRUE, 1, 0, '[]', 'جهاز ضغط الأمل — ضمان سنتين', 'Al-Amal BP Monitor — 2-Year Warranty', '2026-08-22 09:30:00', '2026-12-10 09:30:00'),
(17, 3, 6,  6200.00, 6800.00, 'YER', 3,   5,   'HY-TH-01',   'TWP-0000106', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-08-24 10:00:00', '2026-12-20 10:00:00'),
(18, 3, 16, 1650.00, 1900.00, 'YER', 70,  10,  'HY-O2-S',    'TWP-0000117', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-08-26 10:30:00', '2026-12-01 10:30:00'),
(19, 3, 18, 1200.00, 1350.00, 'YER', 190, 20,  'HY-BP-6090', 'TWP-0000118', 'active', FALSE, 1, 0,
 '[{"qty":50,"price":1100}]', NULL, NULL, '2026-09-01 11:00:00', '2026-12-15 11:00:00'),
(20, 3, 19, 620.00,  700.00,   'YER', 45,  5,   'HY-SUT-36',  'TWP-0000119', 'draft',  FALSE, 1, 0, '[]', NULL, NULL, '2026-12-18 12:00:00', '2026-12-18 12:00:00'),
(21, 3, 20, 800.00,  900.00,   'YER', 260, 20,  'HY-WD-10',   'TWP-0000120', 'active', FALSE, 1, 0, '[]', NULL, NULL, '2026-09-05 12:30:00', '2026-12-05 12:30:00'),
(22, 3, 21, 6900.00, NULL,     'YER', 0,   10,  'HY-LT-100M', 'TWP-0000121', 'out_of_stock', FALSE, 1, 0, '[]', NULL, NULL, '2026-09-10 13:00:00', '2026-12-01 13:00:00');

-- ═══ 8) الدفعات (FEFO — الوثيقة §6.4) ═══
-- الكميات = الكمية الحالية بعد المبيعات (متسقة مع حركات المخزون أدناه)

INSERT INTO batches (id, vendor_product_id, batch_no, production_date, expiry_date, qty, received_at, status) VALUES
(1,  1,  'NS-M-2603',   '2026-03-10', '2028-05-31', 148, '2026-04-02 09:00:00', 'active'),
(2,  2,  'NS-L-2603',   '2026-03-10', '2028-05-31', 120, '2026-04-02 09:10:00', 'active'),
(3,  3,  'SG-M-2506',   '2025-06-15', '2027-06-30', 40,  '2025-08-01 10:00:00', 'active'),
(4,  4,  'NP-GZ-2601',  '2026-01-20', '2029-01-15', 300, '2026-02-15 11:00:00', 'active'),
(5,  5,  'GM-SAN-2604', '2026-04-01', '2028-03-31', 25,  '2026-05-10 12:00:00', 'active'),
(6,  7,  'AM-WD-2605',  '2026-05-12', '2029-05-11', 500, '2026-06-20 14:00:00', 'active'),
(7,  8,  'SM-NM-2511A', '2025-11-05', '2027-01-20', 60,  '2025-12-10 09:00:00', 'active'),
(8,  8,  'SM-NM-2606B', '2026-06-18', '2028-11-30', 100, '2026-08-01 09:00:00', 'active'),
(9,  9,  'SM-SM-2512A', '2025-12-01', '2027-02-15', 60,  '2026-01-05 10:00:00', 'active'),
(10, 9,  'SM-SM-2606B', '2026-06-10', '2028-06-30', 120, '2026-08-05 10:00:00', 'active'),
(11, 10, 'SM-SAN-2601', '2026-01-15', '2028-08-31', 199, '2026-02-20 11:00:00', 'active'),
(12, 11, 'NP-SY-2605',  '2026-05-02', '2029-04-30', 140, '2026-07-01 12:00:00', 'active'),
(13, 12, 'SM-N95-2509', '2025-09-14', '2027-09-13', 55,  '2025-11-01 13:00:00', 'active'),
(14, 13, 'NP-IV-2602',  '2026-02-08', '2028-12-31', 240, '2026-04-05 14:00:00', 'active'),
(15, 14, 'NP-ED-2604',  '2026-04-11', '2027-08-31', 80,  '2026-06-15 15:00:00', 'active'),
(16, 15, 'AM-NG-2601',  '2026-01-25', '2028-01-24', 90,  '2026-03-30 16:00:00', 'active'),
(17, 18, 'AM-O2-2606',  '2026-06-30', '2029-06-29', 70,  '2026-08-28 16:30:00', 'active'),
(18, 19, 'AM-BP-2602',  '2026-02-14', '2029-02-13', 190, '2026-04-28 17:00:00', 'active'),
(19, 20, 'AM-SUT-2603', '2026-03-19', '2029-03-18', 45,  '2026-05-25 18:00:00', 'active'),
(20, 21, 'AM-WD-2607',  '2026-07-05', '2029-07-04', 260, '2026-09-01 19:00:00', 'active'),
(21, 22, 'NS-LT-2505',  '2025-05-10', '2026-11-30', 0,   '2025-07-01 20:00:00', 'expired');

-- ═══ 9) العملاء (الوثيقة §2.4 و§18.2) ═══

INSERT INTO customers (id, phone, email, name, password_hash, addresses, verified, status, created_at) VALUES
(1, '+967-771-234-567', 'ahmad.alsharaabi@example.com', 'أحمد الشرعبي',
 'sha256:5fde15904a1db242062ce1e06d0a22c38e59a217eb0479b9b7e9f3c8ab231a78',
 '[{"label":"المنزل","addr":"صنعاء - شارع حدة - جوار مركز الشفاء الطبي","city":"صنعاء","phone":"+967-771-234-567"},{"label":"العمل","addr":"صنعاء - شارع علي عبدالمغني - مبنى النور","city":"صنعاء","phone":"+967-771-111-222"}]',
 TRUE, 'active', '2026-12-01 10:00:00'),
(2, '+967-773-987-654', 'info@thiqa-hospital.example.ye', 'مستشفى الثقة العام',
 'sha256:67008d7c5bd308557931ff9648b20633c7f15358d402422985bf77d212ef078f',
 '[{"label":"المستشفى","addr":"عدن - كريتر - شارع الميدان - مستشفى الثقة العام","city":"عدن","phone":"+967-773-987-654"}]',
 TRUE, 'active', '2026-12-03 09:00:00'),
(3, '+967-712-345-678', 'suad.alqudsi@example.com', 'سعاد القدسي',
 'sha256:753ce24ae5fe1bc7f46d96c320805d9119a694b08ad21fc8f59e84280cfd1bf4',
 '[{"label":"المنزل","addr":"صنعاء - شارع الزبيري - عمارة القدسي","city":"صنعاء","phone":"+967-712-345-678"}]',
 TRUE, 'active', '2026-12-10 15:00:00'),
(4, '+967-735-222-111', NULL, 'محمد الحكيمي', NULL, '[]', FALSE, 'awaiting_otp', '2026-12-21 20:00:00');

-- رمز OTP بانتظار الإدخال (الرمز التجريبي في README)
INSERT INTO customer_otp (id, customer_id, channel, code_hash, expires_at, attempts, created_at) VALUES
(1, 4, 'whatsapp', 'sha256:8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-12-23 18:00:00', 0, '2026-12-22 18:05:00');

INSERT INTO customer_status_history (id, customer_id, from_status, to_status, note, changed_by_admin_id, created_at) VALUES
(1, 1, NULL, 'pending', 'طلب تسجيل جديد: الاسم + الهاتف', NULL, '2026-12-01 10:00:00'),
(2, 1, 'pending', 'under_review', 'إحالة للمصادقة', 1, '2026-12-01 14:00:00'),
(3, 1, 'under_review', 'awaiting_otp', 'تمت الموافقة وإرسال رمز التحقق عبر SMS', 1, '2026-12-01 14:05:00'),
(4, 1, 'awaiting_otp', 'active', 'أدخل الرمز وحدد كلمة المرور — أصبح الحساب مفعلاً', NULL, '2026-12-02 09:30:00'),
(5, 4, NULL, 'pending', 'طلب تسجيل جديد: الاسم + الهاتف', NULL, '2026-12-21 20:00:00'),
(6, 4, 'pending', 'awaiting_otp', 'تمت المصادقة وإرسال رمز التحقق عبر واتساب', 1, '2026-12-22 18:05:00');

-- ═══ 10) الطلبات وبنودها (الأسعار بالريال القديم) ═══

INSERT INTO orders (id, code, customer_id, status, payment_method, subtotal, shipping, total, shipping_address, created_at, updated_at) VALUES
(1, 'ORD-2026-0001', 1, 'delivered', 'cod', 16940.00, 3000.00, 19940.00,
 '{"label":"المنزل","addr":"صنعاء - شارع حدة - جوار مركز الشفاء الطبي","city":"صنعاء","phone":"+967-771-234-567"}',
 '2026-12-05 11:20:00', '2026-12-08 16:00:00'),
(2, 'ORD-2026-0002', 2, 'shipped', 'cod', 466000.00, 0.00, 466000.00,
 '{"label":"المستشفى","addr":"عدن - كريتر - شارع الميدان - مستشفى الثقة العام","city":"عدن","phone":"+967-773-987-654"}',
 '2026-12-12 09:45:00', '2026-12-16 10:30:00'),
(3, 'ORD-2026-0003', 3, 'pending', 'cod', 48000.00, 1500.00, 49500.00,
 '{"label":"المنزل","addr":"صنعاء - شارع الزبيري - عمارة القدسي","city":"صنعاء","phone":"+967-712-345-678"}',
 '2026-12-18 21:10:00', '2026-12-18 21:10:00'),
(4, 'ORD-2026-0004', 2, 'paid', 'card', 29500.00, 3000.00, 32500.00,
 '{"label":"المستشفى","addr":"عدن - كريتر - شارع الميدان - مستشفى الثقة العام","city":"عدن","phone":"+967-773-987-654"}',
 '2026-12-15 12:30:00', '2026-12-15 13:00:00'),
(5, 'ORD-2026-0005', 1, 'cancelled', 'cod', 6200.00, 1500.00, 7700.00,
 '{"label":"المنزل","addr":"صنعاء - شارع حدة - جوار مركز الشفاء الطبي","city":"صنعاء","phone":"+967-771-234-567"}',
 '2026-12-20 18:40:00', '2026-12-21 08:00:00');

-- تثبيت سعر الصرف لحظة الطلب (الوثيقة §4.4)
INSERT INTO order_currency_snapshot (order_id, display_currency, rate_to_old_yer, created_at) VALUES
(1, 'YER', 1.0000,    '2026-12-05 11:20:00'),
(2, 'YER', 1.0000,    '2026-12-12 09:45:00'),
(3, 'SAR', 576.0000,  '2026-12-18 21:10:00'),
(4, 'USD', 2160.0000, '2026-12-15 12:30:00'),
(5, 'YER', 1.0000,    '2026-12-20 18:40:00');

INSERT INTO order_items (id, order_id, vendor_id, vendor_product_id, product_id, title_snapshot, price_snapshot, qty, subtotal) VALUES
(1, 1, 1, 1,  1,  'قفاز فحص طبي نتريل مقاس M خالٍ من البودرة (علبة 100) — متجر النور للمستلزمات الطبية [خصم إعلان 10%]', 7020.00, 2,  14040.00),
(2, 1, 2, 10, 9,   'معقم أيدي كحولي 1 لتر — متجر الشفاء فارم', 2900.00, 1, 2900.00),
(3, 2, 1, 1,  1,  'قفاز فحص طبي نتريل مقاس M خالٍ من البودرة (علبة 100) — متجر النور [تسعير متدرج 50+]', 7200.00, 50, 360000.00),
(4, 2, 2, 9,  8,   'كمامة جراحية 3 طبقات برباط أذن (علبة 50) — متجر الشفاء فارم [تسعير متدرج 20+]', 3000.00, 20, 60000.00),
(5, 2, 2, 11, 10,  'سرنجة ثلاثية 5 مل (علبة 100) — متجر الشفاء فارم [تسعير متدرج 10+]', 4600.00, 10, 46000.00),
(6, 3, 3, 16, 15,  'جهاز قياس ضغط دم رقمي — بيت الحياة الطبي', 48000.00, 1, 48000.00),
(7, 4, 2, 12, 11,  'قناع N95 بدون صمام (علبة 20) — متجر الشفاء فارم', 3500.00, 5, 17500.00),
(8, 4, 3, 19, 18,  'واقٍ سريري 60×90 سم (عبوة 10) — بيت الحياة الطبي', 1200.00, 10, 12000.00),
(9, 5, 3, 17, 6,  'ترمومتر طبي رقمي — بيت الحياة الطبي', 6200.00, 1, 6200.00);

INSERT INTO order_status_history (id, order_id, from_status, to_status, note, created_at) VALUES
(1,  1, NULL, 'pending', 'استلام الطلب', '2026-12-05 11:20:00'),
(2,  1, 'pending', 'confirmed', 'تأكيد الطلب هاتفياً', '2026-12-05 14:00:00'),
(3,  1, 'confirmed', 'shipped', 'الشحن من المخزن المركزي — صنعاء', '2026-12-06 10:00:00'),
(4,  1, 'shipped', 'delivered', 'تم التسليم واستلام المبلغ نقداً', '2026-12-08 16:00:00'),
(5,  2, NULL, 'pending', 'استلام الطلب', '2026-12-12 09:45:00'),
(6,  2, 'pending', 'confirmed', 'تأكيد طلب مؤسسي — مستشفى الثقة العام', '2026-12-12 12:00:00'),
(7,  2, 'confirmed', 'shipped', 'الشحن من المخزن المركزي — صنعاء', '2026-12-16 10:30:00'),
(8,  3, NULL, 'pending', 'استلام الطلب — بانتظار التأكيد', '2026-12-18 21:10:00'),
(9,  4, NULL, 'pending', 'استلام الطلب', '2026-12-15 12:30:00'),
(10, 4, 'pending', 'paid', 'تم الدفع بالبطاقة', '2026-12-15 13:00:00'),
(11, 5, NULL, 'pending', 'استلام الطلب', '2026-12-20 18:40:00'),
(12, 5, 'pending', 'cancelled', 'ألغى العميل الطلب قبل الشحن', '2026-12-21 08:00:00');

-- ═══ 11) الإعلانات (الوثيقة §11) ═══

INSERT INTO ads (id, code, title_ar, title_en, desc_ar, desc_en, type, created_by_type,
                 created_by_vendor_id, discount_type, discount_value, min_qty,
                 starts_at, ends_at, status, priority, terms, max_impressions_per_customer,
                 alt_text, rejection_reason, reviewed_by_admin_id, created_at, updated_at) VALUES
(1, 'AD-2026-0001', 'خصم 10% على قفازات النتريل', '10% Off Nitrile Gloves',
 'خصم 10% على جميع عروض قفازات الفحص الطبية النتريل من متجر النور للمستلزمات الطبية.',
 '10% off all nitrile examination glove offers from Al-Noor Medical Supplies.',
 'price_discount', 'merchant', 1, 'percent', 10.00, NULL,
 '2026-12-15 00:00:00', '2027-01-15 23:59:59', 'active', 10,
 'الخصم يسري على العروض النشطة حتى نهاية الفترة أو نهاية المخزون.',
 5, 'خصم على قفازات الفحص الطبية النتريل', NULL, 1, '2026-12-14 09:00:00', '2026-12-15 00:05:00'),
(2, 'AD-2026-0002', 'أسبوع التعقيم: خصم 8% على المعقمات', 'Sanitation Week: 8% Off Sanitizers',
 'حملة من توفير بلس: خصم 8% على المعقمات الكحولية ومواد التطهير من المتاجر المشاركة.',
 'Tawfeer Plus campaign: 8% off alcohol sanitizers and disinfection products.',
 'product_group', 'admin', NULL, 'percent', 8.00, NULL,
 '2026-12-20 00:00:00', '2027-01-10 23:59:59', 'active', 5,
 'الخصم يُطبق تلقائياً عند إضافة المنتج للسلة.', 10,
 'حملة خصم على المعقمات ومواد التطهير', NULL, 1, '2026-12-18 10:00:00', '2026-12-20 00:05:00'),
(3, 'AD-2026-0003', 'كميات أكبر بسعر أقل على السرنجات', 'Bulk Discount on Syringes',
 'خصم 5% على سرنجات 5 مل عند شراء 20 علبة فأكثر من متجر الشفاء فارم.',
 '5% off 5ml syringes when buying 20 boxes or more from Al-Shifa Pharma.',
 'qty_discount', 'merchant', 2, 'percent', 5.00, 20,
 '2027-01-01 00:00:00', '2027-01-31 23:59:59', 'in_review', 0,
 'يُطبق الخصم تلقائياً عند بلوغ الكمية.', 0,
 'عرض الكميات على السرنجات الطبية', NULL, NULL, '2026-12-21 15:00:00', '2026-12-21 15:00:00'),
(4, 'AD-2026-0004', 'عرض افتتاحي: خصم 500 ريال على أجهزة الضغط', 'Opening Offer: 500 YER Off BP Monitors',
 'خصم 500 ريال قديم على جهاز قياس الضغط الرقمي من بيت الحياة الطبي.',
 '500 old-rial off the digital BP monitor from Hayat Medical House.',
 'single_product', 'merchant', 3, 'fixed', 500.00, NULL,
 '2026-12-01 00:00:00', '2026-12-10 23:59:59', 'rejected', 0,
 NULL, 0, 'عرض على جهاز قياس ضغط الدم الرقمي',
 'البانر المستخدم غير واضح — يرجى رفع صورة بجودة أعلى وإعادة الإرسال', 1, '2026-11-25 09:00:00', '2026-11-28 11:00:00');

INSERT INTO ad_targets (id, ad_id, target_type, target_id) VALUES
(1, 1, 'vendor_offer', 1),
(2, 2, 'product', 5),
(3, 2, 'product', 9),
(4, 2, 'product', 23),
(5, 3, 'vendor_offer', 11),
(6, 4, 'vendor_offer', 16);

INSERT INTO ad_placements (id, ad_id, placement) VALUES
(1, 1, 'home'),
(2, 1, 'product'),
(3, 2, 'home'),
(4, 2, 'category'),
(5, 3, 'home'),
(6, 3, 'vendor_offers_tab'),
(7, 4, 'home');

INSERT INTO ad_metrics (id, ad_id, stat_date, impressions, clicks, add_to_cart, conversions, revenue) VALUES
(1, 1, '2026-12-15', 340, 85, 28, 3, 21060.00),
(2, 1, '2026-12-16', 420, 104, 33, 4, 28080.00),
(3, 1, '2026-12-17', 490, 121, 34, 5, 35100.00),
(4, 2, '2026-12-20', 510, 98, 30, 2, 5336.00),
(5, 2, '2026-12-21', 640, 130, 40, 4, 10672.00);

-- الخصم المطبق على بند الطلب (بعد جدول الإعلانات — §11.9)
INSERT INTO order_item_discounts (id, order_item_id, ad_id, reason, amount) VALUES
(1, 1, 1, 'إعلان نشط: خصم 10% على قفازات النتريل — متجر النور', 1560.00);

-- ═══ 12) التقييمات (الوثيقة §21.11) ═══

INSERT INTO reviews (id, customer_id, product_id, vendor_product_id, order_item_id, rating, comment, verified_purchase, created_at) VALUES
(1, 1, 1, 1, 1, 4, 'جودة ممتازة والسعر منافس، وصلت الطلبية في وقت قياسي.', TRUE, '2026-12-09 10:00:00'),
(2, 2, 8, 9, 4, 5, 'كمامات بجودة عالية وتغليف محكم، سنتابع الشراء بالجملة.', TRUE, '2026-12-18 09:00:00'),
(3, 3, 15, 16, NULL, 4, 'الجهاز سهل الاستخدام والقياسات دقيقة حسب تجربتي.', FALSE, '2026-12-21 20:00:00');

-- ═══ 13) نظام الرسائل (الوثيقة §19) ═══

INSERT INTO message_threads (id, customer_id, subject, type, ref_type, ref_id, status, priority, assigned_admin_id, created_at, updated_at) VALUES
(1, 3, 'استفسار عن موعد تسليم الطلب ORD-2026-0003', 'order', 'order', 3, 'open', 'normal', 2, '2026-12-19 08:30:00', '2026-12-21 09:00:00'),
(2, 1, 'هل يتوفر قفاز نتريل مقاس XL؟', 'product', 'product', 1, 'closed', 'normal', 2, '2026-12-10 11:00:00', '2026-12-11 10:00:00');

INSERT INTO messages (id, thread_id, sender_type, sender_id, body, read_at, created_at) VALUES
(1, 1, 'customer', 3, 'السلام عليكم، طلبت جهاز قياس الضغط أمس ولم يصلني تأكيد حتى الآن، متى موعد التسليم المتوقع؟', NULL, '2026-12-19 08:30:00'),
(2, 1, 'admin', 2, 'وعليكم السلام، أهلاً بك. طلبك قيد التجهيز وسيتم الشحن من المخزن المركزي خلال يومي عمل بإذن الله، وستصلك رسالة عند الشحن.', '2026-12-19 12:00:00', '2026-12-19 12:00:00'),
(3, 1, 'customer', 3, 'شكراً جزيلاً على التوضيح.', '2026-12-21 09:00:00', '2026-12-20 20:00:00'),
(4, 2, 'customer', 1, 'السلام عليكم، هل يتوفر قفاز فحص نتريل مقاس XL؟ أحتاج 10 علب.', '2026-12-10 15:00:00', '2026-12-10 11:00:00'),
(5, 2, 'admin', 2, 'وعليكم السلام، حالياً متوفر المقاسان M و L. سنعلمك فور توفر مقاس XL، ويمكنك تفعيل تنبيه التوفر من صفحة المنتج.', '2026-12-10 15:00:00', '2026-12-10 15:00:00');

INSERT INTO message_internal_notes (id, thread_id, admin_id, body, created_at) VALUES
(1, 1, 2, 'العميلة من صنعاء (شارع الزبيري) — يفضل التنسيق مع المخزن المركزي بصنعاء لشحن الطلب غداً صباحاً.', '2026-12-19 12:10:00');

-- ═══ 14) الإشعارات (الوثيقة §21.14) ═══

INSERT INTO notifications (id, recipient_type, recipient_id, type, title, body, is_read, created_at) VALUES
(1, 'vendor', 1, 'ad', 'تم اعتماد إعلانك «خصم 10% على قفازات النتريل»', 'الإعلان نشط الآن في الصفحة الرئيسية وصفحة المنتج حتى 2027-01-15', FALSE, '2026-12-15 00:05:00'),
(2, 'admin', 1, 'ad', 'إعلان جديد بانتظار المراجعة', 'إعلان «كميات أكبر بسعر أقل على السرنجات» من متجر الشفاء فارم بانتظار المراجعة', FALSE, '2026-12-21 15:05:00'),
(3, 'customer', 3, 'order', 'طلبك ORD-2026-0003 قيد المعالجة', 'تم استلام طلبك وسنخبرك عند الشحن', TRUE, '2026-12-18 21:15:00'),
(4, 'vendor', 3, 'stock', 'تنبيه مخزون منخفض: الترمومتر الرقمي', 'المتبقي 3 قطع فقط — يرجى تعزيز الكمية من المخزن المركزي', FALSE, '2026-12-20 10:05:00');

-- ═══ 15) حركات المخزون (سجل مخزون متسق مع الأسهم والدفعات) ═══

INSERT INTO vendor_stock_moves (id, vendor_product_id, delta, reason, ref_type, ref_id, note, created_at) VALUES
-- متجر النور
(1,  1,  200, 'restock', 'manual', NULL, 'استلام دفعة NS-M-2603 (200 علبة) — إيصال RCPT-2026-0001', '2026-04-02 09:00:00'),
(2,  1, -2,   'sale',    'order',  1,    'بند من الطلب ORD-2026-0001', '2026-12-05 11:25:00'),
(3,  1, -50,  'sale',    'order',  2,    'بند من الطلب ORD-2026-0002', '2026-12-12 09:50:00'),
(4,  2,  120, 'restock', 'manual', NULL, 'استلام دفعة NS-L-2603 (120 علبة) — إيصال RCPT-2026-0002', '2026-04-02 09:10:00'),
(5,  3,  40,  'adjust',  'manual', NULL, 'تسوية جرد المخزن المركزي', '2026-09-30 17:00:00'),
(6,  4,  300, 'restock', 'manual', NULL, 'استلام دفعة NP-GZ-2601 (300 علبة) — إيصال RCPT-2026-0003', '2026-02-15 11:00:00'),
(7,  5,  25,  'restock', 'manual', NULL, 'استلام دفعة GM-SAN-2604 (25 جالوناً) — إيصال RCPT-2026-0004', '2026-05-10 12:00:00'),
(8,  6,  4,   'restock', 'manual', NULL, 'استلام أجهزة (4 قطع) — إيصال RCPT-2026-0005', '2026-07-10 13:00:00'),
(9,  7,  500, 'restock', 'manual', NULL, 'استلام دفعة AM-WD-2605 (500 عبوة) — إيصال RCPT-2026-0006', '2026-06-20 14:00:00'),
-- متجر الشفاء فارم
(10, 8,  160, 'restock', 'manual', NULL, 'استلام دفعتين: SM-NM-2511A (60) + SM-NM-2606B (100) — إيصال RCPT-2026-0007', '2026-08-01 09:00:00'),
(11, 9,  200, 'restock', 'manual', NULL, 'استلام دفعتين: SM-SM-2512A (80) + SM-SM-2606B (120) — إيصال RCPT-2026-0008', '2026-08-05 10:00:00'),
(12, 9, -20,  'sale',    'order',  2,    'بند من الطلب ORD-2026-0002 (FEFO: من الدفعة SM-SM-2512A)', '2026-12-12 09:50:00'),
(13, 10, 200, 'restock', 'manual', NULL, 'استلام دفعة SM-SAN-2601 (200 زجاجة) — إيصال RCPT-2026-0009', '2026-02-20 11:00:00'),
(14, 10, -1,  'sale',    'order',  1,    'بند من الطلب ORD-2026-0001', '2026-12-05 11:25:00'),
(15, 11, 150, 'restock', 'manual', NULL, 'استلام دفعة NP-SY-2605 (150 علبة) — إيصال RCPT-2026-0010', '2026-07-01 12:00:00'),
(16, 11, -10,  'sale',    'order',  2,    'بند من الطلب ORD-2026-0002', '2026-12-12 09:50:00'),
(17, 12, 60,  'restock', 'manual', NULL, 'استلام دفعة SM-N95-2509 (60 علبة) — إيصال RCPT-2026-0011', '2025-11-01 13:00:00'),
(18, 12, -5,   'sale',    'order',  4,    'بند من الطلب ORD-2026-0004', '2026-12-15 12:35:00'),
(19, 13, 240, 'restock', 'manual', NULL, 'استلام دفعة NP-IV-2602 (240 قطعة) — إيصال RCPT-2026-0012', '2026-04-05 14:00:00'),
(20, 14, 80,  'restock', 'manual', NULL, 'استلام دفعة NP-ED-2604 (80 علبة) — إيصال RCPT-2026-0013', '2026-06-15 15:00:00'),
-- بيت الحياة الطبي
(21, 15, 90,  'restock', 'manual', NULL, 'استلام دفعة AM-NG-2601 (90 علبة) — إيصال RCPT-2026-0014', '2026-03-30 16:00:00'),
(22, 16, 12,  'restock', 'manual', NULL, 'استلام أجهزة (12 قطعة) — إيصال RCPT-2026-0015', '2026-04-28 16:30:00'),
(23, 16, -1,  'sale',    'order',  3,    'بند من الطلب ORD-2026-0003', '2026-12-18 21:15:00'),
(24, 17, 5,   'restock', 'manual', NULL, 'استلام أجهزة (5 قطع) — إيصال RCPT-2026-0016', '2026-05-25 17:30:00'),
(25, 17, -2,  'damage',  'manual', NULL, 'تلف أثناء المناولة في المخزن المركزي', '2026-12-20 10:00:00'),
(26, 18, 70,  'restock', 'manual', NULL, 'استلام دفعة AM-O2-2606 (70 قطعة) — إيصال RCPT-2026-0017', '2026-08-28 16:30:00'),
(27, 19, 200, 'restock', 'manual', NULL, 'استلام دفعة AM-BP-2602 (200 عبوة) — إيصال RCPT-2026-0018', '2026-04-28 17:00:00'),
(28, 19, -10, 'sale',    'order',  4,    'بند من الطلب ORD-2026-0004', '2026-12-15 12:35:00'),
(29, 20, 45,  'restock', 'manual', NULL, 'استلام دفعة AM-SUT-2603 (45 علبة) — إيصال RCPT-2026-0019', '2026-05-25 18:00:00'),
(30, 21, 260, 'restock', 'manual', NULL, 'استلام دفعة AM-WD-2607 (260 عبوة) — إيصال RCPT-2026-0020', '2026-09-01 19:00:00'),
(31, 22, 150, 'restock', 'manual', NULL, 'استلام دفعة NS-LT-2505 (150 علبة) — إيصال RCPT-2026-0021', '2025-07-01 20:00:00'),
(32, 22, -150,'damage',  'manual', NULL, 'دفعة منتهية الصلاحية — إتلاف كامل الكمية', '2026-12-01 13:00:00');

-- إيصالات الاستلام في المخزن المركزي (الوثيقة §6.5)
INSERT INTO inbound_receipts (id, code, vendor_id, vendor_product_id, batch_id, qty, note, received_by_admin_id, created_at) VALUES
(1, 'RCPT-2026-0001', 1, 1, 1, 200, 'استلام قفازات نتريل M دفعة NS-M-2603', 1, '2026-04-02 09:00:00'),
(2, 'RCPT-2026-0002', 1, 2, 2, 120, 'استلام قفازات نتريل L دفعة NS-L-2603', 1, '2026-04-02 09:10:00'),
(3, 'RCPT-2026-0003', 1, 4, 4, 300, 'استلام شاش طبي دفعة NP-GZ-2601', 1, '2026-02-15 11:00:00'),
(4, 'RCPT-2026-0004', 1, 5, 5, 25, 'استلام معقم 5 لتر دفعة GM-SAN-2604', 1, '2026-05-10 12:00:00'),
(5, 'RCPT-2026-0007', 2, 8, 7, 60, 'استلام قفازات سيفميد دفعة SM-NM-2511A', 1, '2025-12-10 09:00:00'),
(6, 'RCPT-2026-0008', 2, 9, 9, 80, 'استلام كمامات دفعة SM-SM-2512A', 1, '2026-01-05 10:00:00'),
(7, 'RCPT-2026-0015', 3, 16, NULL, 12, 'استلام أجهزة ضغط رقمية (بلا دفعات — غير قابلة للانتهاء)', 1, '2026-04-28 16:30:00');

-- ═══ 16) تسويات التجار (الوثيقة §10.3) ═══

INSERT INTO vendor_payouts (id, vendor_id, order_id, subtotal, commission, net_payout, status, paid_at) VALUES
(1, 1, 1, 14040.00, 702.00,   13338.00,  'paid',    '2026-12-10 11:00:00'),
(2, 2, 1, 2900.00,  130.50,   2769.50,   'paid',    '2026-12-10 11:00:00'),
(3, 2, 4, 17500.00, 787.50,   16712.50,  'pending', NULL),
(4, 3, 4, 12000.00, 600.00,   11400.00,  'pending', NULL);

-- ═══ 17) مزامنة التسلسلات بعد الإدخال بمعرفات صريحة ═══

DO $$
DECLARE t text; mx int;
BEGIN
  FOR t IN
    SELECT c.relname
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'id'
    WHERE c.relkind = 'r' AND n.nspname = 'public'
  LOOP
    EXECUTE format('SELECT COALESCE(MAX(id), 0) FROM public.%I', t) INTO mx;
    IF mx > 0 THEN
      PERFORM setval(format('public.%I_id_seq', t)::regclass, mx);
    END IF;
  END LOOP;
END $$;

COMMIT;
