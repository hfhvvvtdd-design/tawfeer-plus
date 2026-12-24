/**
 * سكربت التهيئة الأولية — توفير بلس (المرحلة الأولى)
 *
 * ماذا يفعل:
 *   1) ينشئ 4 حسابات تجريبية: مسؤول + تاجر + عميل + عميل مؤسسي
 *   2) ينشئ متجراً تجريبياً معتمداً بنسبة عمولة 5%
 *   3) ينشئ 5 فئات جذرية (وفق docs/DATABASE.md) و31 فئة فرعية من الكتالوج
 *   4) يفك ضغط data/catalog.b64 (كتالوج 715 منتجاً بصيغة gzip+base64 مع تحقق
 *      SHA256) ويستورد منتجاته بحالة draft وسعر 0 (المصدر لا يتضمن أسعاراً)
 *   5) يضيف 12 منتجاً تجريبياً معتمداً بأسعار واقعية (موسومة "تجريبية")
 *   6) ينشئ طلباً تجريبياً واحداً مع سجل حالات + عملية شحن محفظة عبر جوالي
 *
 * التشغيل (من مجلد server بعد ضبط .env وتنفيذ أول مهاجرة):
 *   npm run db:seed
 *
 * السكربت قابل لإعادة التشغيل: يحذف البيانات القديمة أولاً بترتيب
 * يحترم المفاتيح الأجنبية.
 */

import {
  PrismaClient,
  BranchType,
  MerchantStatus,
  OrderStatus,
  PaymentMethod,
  PaymentStatus,
  PriceType,
  ProductStatus,
  Role,
  WalletTxType,
  WalletTxStatus,
} from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import * as crypto from 'crypto';
import * as fs from 'fs';
import * as path from 'path';
import * as zlib from 'zlib';

const prisma = new PrismaClient();

/** كلمة المرور الموحدة للحسابات التجريبية — للتطوير فقط */
const DEMO_PASSWORD = 'Tawfeer@2026';

/** حد أقصى احترازي لعدد منتجات الكتالوج */
const CATALOG_LIMIT = 2000;

/** بصمة سلامة ملف الكتالوج المضغوط (محسوبة على النص بدون المسافات البيضاء) */
const CATALOG_B64_SHA256 = 'df1cd8fbba7e84cc69f9a2b04221dabab26e2d417e40735dd6def89498a4eaa0';

// ─── الفئات الجذرية للمرحلة الأولى (من docs/DATABASE.md) ───

const ROOT_CATEGORIES: Array<{ slug: string; nameAr: string; icon: string }> = [
  { slug: 'consumables', nameAr: 'مستهلكات طبية', icon: 'package' },
  { slug: 'home-measurement', nameAr: 'أجهزة قياس منزلية', icon: 'gauge' },
  { slug: 'mobility-first-aid', nameAr: 'التنقل والإسعاف', icon: 'ambulance' },
  { slug: 'sterilization-care', nameAr: 'التعقيم والعناية', icon: 'shield' },
  { slug: 'clinics-hospitals', nameAr: 'مستلزمات العيادات والمستشفيات', icon: 'stethoscope' },
];

/**
 * ربط الفئات المقترحة في الكتالوج (31 فئة) بالفئات الجذرية الخمس.
 * ربط اجتهادي أولي قابل للمراجعة من الإدارة.
 * الفئات غير المذكورة والمنتجات بلا فئة تذهب إلى "مستلزمات طبية عامة".
 */
const ROOT_OF_SUGGESTED: Record<string, string> = {
  // التعقيم والعناية
  'معقمات ومطهرات اليدين والجسم': 'sterilization-care',
  'معقمات الأدوات الطبية والأسطح': 'sterilization-care',
  'مستلزمات التعقيم والتغليف الطبي': 'sterilization-care',
  'مستلزمات العناية بالجروح': 'sterilization-care',
  'مستلزمات العناية بالأقدام (سيليكون الأقدام)': 'sterilization-care',
  // مستهلكات طبية
  'الضمادات والمستلزمات الاستهلاكية': 'consumables',
  'معدات الحماية الشخصية': 'consumables',
  'المحاقن والإبر': 'consumables',
  // التنقل والإسعاف
  'الطوارئ والإسعافات الأولية': 'mobility-first-aid',
  // مستلزمات العيادات والمستشفيات
  'مستلزمات المستشفيات العامة': 'clinics-hospitals',
  'أدوات ومستلزمات الجراحة': 'clinics-hospitals',
  'معدات التشخيص والفحص': 'clinics-hospitals',
  'مستهلكات المختبرات وسحب العينات': 'clinics-hospitals',
  'القساطر والأنابيب الطبية': 'clinics-hospitals',
  'الكيمياء السريرية': 'clinics-hospitals',
  'الكواشف المصلية': 'clinics-hospitals',
  'كواشف عدّ خلايا الدم (CBC)': 'clinics-hospitals',
  'مستلزمات الأكسجين والتنفس': 'clinics-hospitals',
  'الصبغات والأحياء الدقيقة': 'clinics-hospitals',
  'أدوات مجرى الهواء والتنبيب': 'clinics-hospitals',
  'الخيوط الجراحية وإبر الجراحة': 'clinics-hospitals',
  'مستلزمات غرف العمليات': 'clinics-hospitals',
  'كواشف فئات الدم والتخثر': 'clinics-hospitals',
  'الأوراق الحرارية ومستلزمات الأجهزة': 'clinics-hospitals',
  'الأجهزة البصرية والتدريب الطبي': 'clinics-hospitals',
  'محاليل الأشعة وحفظ الأنسجة': 'clinics-hospitals',
  'المحاليل والصبغات المخبرية': 'clinics-hospitals',
  'مستلزمات تخطيط القلب (ECG)': 'clinics-hospitals',
  'أجهزة ومستلزمات الأسنان': 'clinics-hospitals',
  'مستلزمات طبية عامة': 'clinics-hospitals',
};

/** الفئة الفرعية الافتراضية للمنتجات بلا فئة مقترحة (27 منتجاً في المصدر) */
const DEFAULT_CATEGORY = 'مستلزمات طبية عامة';

// ─── تحميل الكتالوج المضغوط ───

/** منتج الكتالوج بعد فك الضغط — كل الحقول التي تدخل قاعدة البيانات */
interface CatalogProduct {
  name_ar: string;
  name_en?: string;
  description_ar?: string;
  description_en?: string;
  brand?: string;
  suggested_category_ar?: string;
  suggested_category_en?: string;
  notes?: string;
  unit: string;
  sizes?: string;
}

/** بنية الملف المضغوط قبل تحويل جداوله (pools) */
interface CompactCatalog {
  v: number;
  count: number;
  categories: string[][];
  units: string[];
  sizes: string[];
  notes: string[];
  brands: string[];
  products: Array<Array<string | number>>;
}

/**
 * يقرأ data/catalog.b64 (715 منتجاً مضغوطة بـ gzip+base64)، يتحقق من
 * سلامته عبر SHA256، ثم يحوله إلى الصيغة الكاملة.
 * لتجديد الكتالوج: أعد توليد الملف وأدخل بصمته الجديدة في CATALOG_B64_SHA256.
 */
function loadCatalog(): CatalogProduct[] {
  const b64Path = path.join(__dirname, '..', '..', 'data', 'catalog.b64');
  if (!fs.existsSync(b64Path)) {
    throw new Error(`لم يتم العثور على ملف الكتالوج ${b64Path}`);
  }
  const b64 = fs.readFileSync(b64Path, 'utf-8').replace(/\s+/g, '');
  const sha = crypto.createHash('sha256').update(b64).digest('hex');
  if (sha !== CATALOG_B64_SHA256) {
    throw new Error('فشل تحقق سلامة ملف الكتالوج (SHA256) — أعد تنزيل data/catalog.b64 من المستودع');
  }
  const compact: CompactCatalog = JSON.parse(
    zlib.gunzipSync(Buffer.from(b64, 'base64')).toString('utf-8'),
  );
  if (!Array.isArray(compact.products) || compact.products.length === 0) {
    throw new Error('ملف الكتالوج لا يحتوي منتجات');
  }
  return compact.products.map((row) => {
    const [n, e, b, c, u, s, o, ...rest] = row;
    const cat = typeof c === 'number' && c >= 0 ? compact.categories[c] : undefined;
    return {
      name_ar: String(n ?? ''),
      name_en: e ? String(e) : undefined,
      description_ar: rest[0] ? String(rest[0]) : undefined,
      description_en: rest[1] ? String(rest[1]) : undefined,
      brand: typeof b === 'number' && b >= 0 ? compact.brands[b] : undefined,
      suggested_category_ar: cat ? cat[0] : undefined,
      suggested_category_en: cat && cat[1] ? cat[1] : undefined,
      notes: typeof o === 'number' && o >= 0 ? compact.notes[o] : undefined,
      unit: (typeof u === 'number' && u >= 0 ? compact.units[u] : undefined) ?? 'عبوة',
      sizes: typeof s === 'number' && s >= 0 ? compact.sizes[s] : undefined,
    };
  });
}

// ─── أدوات مساعدة ───

function text(v: string | undefined): string | undefined {
  const s = (v ?? '').trim();
  return s.length > 0 ? s : undefined;
}

function slugify(input: string): string {
  return input
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

function buildDescription(p: CatalogProduct): string {
  const parts: string[] = [];
  const en = text(p.name_en);
  if (en) parts.push(`الاسم الإنجليزي: ${en}`);
  const brand = text(p.brand);
  if (brand) parts.push(`العلامة التجارية: ${brand}`);
  const sizes = p.sizes;
  if (sizes) parts.push(`المقاسات/العبوات: ${sizes}`);
  const desc = text(p.description_ar) ?? text(p.description_en);
  if (desc) parts.push(desc);
  const notes = text(p.notes);
  if (notes) parts.push(`ملاحظات المصدر: ${notes}`);
  return parts.join('\n');
}

// ─── منتجات العرض التجريبية (أسعار واقعية للتطوير والمعاينة فقط) ───

const DEMO_PRODUCTS: Array<{
  sku: string;
  nameAr: string;
  description: string;
  root: string;
  unit: string;
  retail: number;
  wholesale: number;
  stock: number;
}> = [
  {
    sku: 'TP-DEMO-0001',
    nameAr: 'كمامة طبية 3 طبقات (علبة 50 كمامة)',
    description: 'منتج تجريبي لعرض المتجر. كمامة جراحية بثلاث طبقات ورباط أذن مريح.',
    root: 'consumables',
    unit: 'علبة',
    retail: 1500,
    wholesale: 1200,
    stock: 500,
  },
  {
    sku: 'TP-DEMO-0002',
    nameAr: 'قفازات فحص لاتكس مقاس M (علبة 100 قفاز)',
    description: 'منتج تجريبي لعرض المتجر. قفازات فحص طبي لاتكس غير معقمة.',
    root: 'consumables',
    unit: 'علبة',
    retail: 2200,
    wholesale: 1800,
    stock: 300,
  },
  {
    sku: 'TP-DEMO-0003',
    nameAr: 'سرنجات يمكن التخلص منها 5 مل (علبة 100 سرنجة)',
    description: 'منتج تجريبي لعرض المتجر. سرنجات ثلاثية يمكن التخلص منها مع إبرة.',
    root: 'consumables',
    unit: 'علبة',
    retail: 1800,
    wholesale: 1500,
    stock: 400,
  },
  {
    sku: 'TP-DEMO-0004',
    nameAr: 'ميزان حرارة ديجيتال',
    description: 'منتج تجريبي لعرض المتجر. ميزان حرارة طبي رقمي بقياس سريع.',
    root: 'home-measurement',
    unit: 'جهاز',
    retail: 3500,
    wholesale: 3000,
    stock: 80,
  },
  {
    sku: 'TP-DEMO-0005',
    nameAr: 'جهاز قياس ضغط دم ديجيتال (علوي)',
    description: 'منتج تجريبي لعرض المتجر. جهاز قياس ضغط رقمي للذراع مع شاشة كبيرة.',
    root: 'home-measurement',
    unit: 'جهاز',
    retail: 24000,
    wholesale: 21000,
    stock: 30,
  },
  {
    sku: 'TP-DEMO-0006',
    nameAr: 'جهاز قياس سكر بالدم مع 10 شرائط',
    description: 'منتج تجريبي لعرض المتجر. جهاز قياس سكر منزلي مع شرائط وإبر.',
    root: 'home-measurement',
    unit: 'جهاز',
    retail: 12000,
    wholesale: 10500,
    stock: 50,
  },
  {
    sku: 'TP-DEMO-0007',
    nameAr: 'حقيبة إسعافات أولية منزلية مجهزة',
    description: 'منتج تجريبي لعرض المتجر. حقيبة إسعافات أولية بمستلزمات أساسية.',
    root: 'mobility-first-aid',
    unit: 'حقيبة',
    retail: 7500,
    wholesale: 6500,
    stock: 40,
  },
  {
    sku: 'TP-DEMO-0008',
    nameAr: 'عكاز ألمنيوم قابل لتعديل الطول',
    description: 'منتج تجريبي لعرض المتجر. عكاز طبي ألمنيوم مع مقبض مريح.',
    root: 'mobility-first-aid',
    unit: 'قطعة',
    retail: 12000,
    wholesale: 10500,
    stock: 25,
  },
  {
    sku: 'TP-DEMO-0009',
    nameAr: 'كرسي متحرك طبي قياسي قابل للطي',
    description: 'منتج تجريبي لعرض المتجر. كرسي متحرك طبي قياسي للبالغين.',
    root: 'mobility-first-aid',
    unit: 'قطعة',
    retail: 95000,
    wholesale: 88000,
    stock: 8,
  },
  {
    sku: 'TP-DEMO-0010',
    nameAr: 'معقم يدين كحولي 70% (500 مل)',
    description: 'منتج تجريبي لعرض المتجر. معقم يدين كحولي بتركيز 70%.',
    root: 'sterilization-care',
    unit: 'عبوة',
    retail: 1000,
    wholesale: 800,
    stock: 600,
  },
  {
    sku: 'TP-DEMO-0011',
    nameAr: 'رباط شاش طبي معقم (10 سم × 10 م)',
    description: 'منتج تجريبي لعرض المتجر. رباط شاش معقم جاهز للاستخدام.',
    root: 'sterilization-care',
    unit: 'لفة',
    retail: 600,
    wholesale: 450,
    stock: 500,
  },
  {
    sku: 'TP-DEMO-0012',
    nameAr: 'محلول كلوريد الصوديوم 0.9% (500 مل)',
    description: 'منتج تجريبي لعرض المتجر. محلول ملحي معقم للغسيل والتسريب.',
    root: 'clinics-hospitals',
    unit: 'عبوة',
    retail: 900,
    wholesale: 750,
    stock: 200,
  },
];

// ─── الرئيسية ───

async function main(): Promise<void> {
  console.log('== تهيئة قاعدة بيانات توفير بلس ==');

  // 0) تنظيف بترتيب يحترم المفاتيح الأجنبية
  console.log('[0] حذف البيانات القديمة...');
  await prisma.orderStatusHistory.deleteMany();
  await prisma.orderItem.deleteMany();
  await prisma.order.deleteMany();
  await prisma.walletTransaction.deleteMany();
  await prisma.product.deleteMany();
  await prisma.category.deleteMany();
  await prisma.merchant.deleteMany();
  await prisma.user.deleteMany();

  // 1) الحسابات التجريبية
  console.log('[1] إنشاء الحسابات التجريبية...');
  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 10);

  const admin = await prisma.user.create({
    data: { phone: '777000001', name: 'إدارة توفير بلس', passwordHash, role: Role.admin },
  });

  const merchantUser = await prisma.user.create({
    data: { phone: '777000002', name: 'مدير متجر الشفاء', passwordHash, role: Role.merchant },
  });

  const customer = await prisma.user.create({
    data: { phone: '777000003', name: 'أحمد الشرعبي', passwordHash, role: Role.customer, walletBalance: 50000 },
  });

  const orgCustomer = await prisma.user.create({
    data: { phone: '777000004', name: 'مستشفى الأمل الخاص', passwordHash, role: Role.customer, isOrgCustomer: true },
  });

  // 2) المتجر التجريبي
  console.log('[2] إنشاء المتجر التجريبي...');
  const merchant = await prisma.merchant.create({
    data: {
      userId: merchantUser.id,
      storeName: 'مؤسسة الشفاء للتجهيزات الطبية',
      licenseNo: 'TRD-2026-1001',
      branchType: BranchType.medical_store,
      status: MerchantStatus.approved,
      commissionRate: 5,
    },
  });

  // 3) شجرة الفئات: الجذور الخمسة ثم الفرعيات من الكتالوج
  console.log('[3] إنشاء شجرة الفئات...');
  const rootIds: Record<string, string> = {};
  for (const root of ROOT_CATEGORIES) {
    const created = await prisma.category.create({
      data: { nameAr: root.nameAr, slug: root.slug, icon: root.icon },
    });
    rootIds[root.slug] = created.id;
  }

  const catalog = loadCatalog();
  if (catalog.length === 0) {
    throw new Error('الكتالوج فارغ — تأكد من وجود ملف data/catalog.b64');
  }
  if (catalog.length > CATALOG_LIMIT) {
    throw new Error(`عدد المنتجات ${catalog.length} يتجاوز الحد الاحترازي ${CATALOG_LIMIT}`);
  }

  const subByAr: Record<string, string> = {};
  const usedSlugs = new Set(ROOT_CATEGORIES.map((r) => r.slug));
  const ensureSub = async (arName: string, enName?: string): Promise<string> => {
    const existing = subByAr[arName];
    if (existing) return existing;
    const rootSlug = ROOT_OF_SUGGESTED[arName] ?? 'clinics-hospitals';
    let slug = slugify(enName ?? '');
    if (!slug || usedSlugs.has(slug)) {
      slug = `sub-${Object.keys(subByAr).length + 1}`;
    }
    usedSlugs.add(slug);
    const created = await prisma.category.create({
      data: { nameAr: arName, slug, parentId: rootIds[rootSlug] },
    });
    subByAr[arName] = created.id;
    return created.id;
  };

  // الفئات الفرعية بالترتيب الذي تظهر به في الكتالوج
  const seenCats = new Set<string>();
  for (const p of catalog) {
    const ar = text(p.suggested_category_ar) ?? DEFAULT_CATEGORY;
    if (!seenCats.has(ar)) {
      seenCats.add(ar);
      await ensureSub(ar, text(p.suggested_category_en));
    }
  }
  if (!subByAr[DEFAULT_CATEGORY]) {
    await ensureSub(DEFAULT_CATEGORY, 'General Medical Supplies');
  }

  // 4) منتجات الكتالوج (715) — مسودات بسعر 0 لغياب الأسعار في المصدر
  console.log(`[4] استيراد ${catalog.length} منتجاً من الكتالوج (حالة draft)...`);
  const defaultCatId = subByAr[DEFAULT_CATEGORY] as string;
  const rows = catalog.map((p, i) => {
    const catAr = text(p.suggested_category_ar) ?? DEFAULT_CATEGORY;
    const categoryId = subByAr[catAr] ?? defaultCatId;
    return {
      merchantId: merchant.id,
      categoryId,
      nameAr: (text(p.name_ar) ?? `منتج طبي ${i + 1}`).slice(0, 160),
      description: buildDescription(p) || undefined,
      sku: `TP-CAT-${String(i + 1).padStart(4, '0')}`,
      unit: (p.unit ?? 'عبوة').slice(0, 40),
      priceRetail: 0,
      priceWholesale: 0,
      stock: 0,
      status: ProductStatus.draft,
      isActive: true,
    };
  });
  await prisma.product.createMany({ data: rows });

  // 5) منتجات العرض التجريبية (12) — معتمدة بأسعار واقعية
  console.log('[5] إنشاء 12 منتجاً تجريبياً معتمداً...');
  const demoIds: Record<string, string> = {};
  for (const d of DEMO_PRODUCTS) {
    const created = await prisma.product.create({
      data: {
        merchantId: merchant.id,
        categoryId: rootIds[d.root],
        nameAr: d.nameAr,
        description: d.description,
        sku: d.sku,
        unit: d.unit,
        priceRetail: d.retail,
        priceWholesale: d.wholesale,
        stock: d.stock,
        status: ProductStatus.approved,
        isActive: true,
      },
    });
    demoIds[d.sku] = created.id;
  }

  // 6) طلب تجريبي واحد: كمامة ×2 + معقم ×3 (دفع عند الاستلام)
  console.log('[6] إنشاء الطلب التجريبي...');
  const now = new Date();
  const yy = String(now.getFullYear()).slice(2);
  const mm = String(now.getMonth() + 1).padStart(2, '0');
  const dd = String(now.getDate()).padStart(2, '0');
  const orderNumber = `TP-${yy}${mm}${dd}-0001`;

  await prisma.order.create({
    data: {
      orderNumber,
      customerId: customer.id,
      status: OrderStatus.pending,
      paymentMethod: PaymentMethod.cod,
      paymentStatus: PaymentStatus.unpaid,
      subtotal: 6000,
      deliveryFee: 1000,
      discount: 0,
      total: 7000,
      city: 'صنعاء',
      address: 'صنعاء — شارع حدة — مجمع النخيل التجاري',
      phone: customer.phone,
      notes: 'طلب تجريبي من سكربت التهيئة — الدفع عند الاستلام',
      items: {
        create: [
          {
            productId: demoIds['TP-DEMO-0001'],
            merchantId: merchant.id,
            qty: 2,
            unitPrice: 1500,
            priceType: PriceType.retail,
            lineTotal: 3000,
          },
          {
            productId: demoIds['TP-DEMO-0010'],
            merchantId: merchant.id,
            qty: 3,
            unitPrice: 1000,
            priceType: PriceType.retail,
            lineTotal: 3000,
          },
        ],
      },
      statusHistory: {
        create: [
          {
            fromStatus: null,
            toStatus: OrderStatus.pending,
            changedBy: customer.id,
            note: 'إنشاء الطلب من تطبيق المتجر',
          },
        ],
      },
    },
  });

  // 7) عملية شحن محفظة مطابقة لرصيد العميل
  console.log('[7] إنشاء عملية شحن المحفظة...');
  await prisma.walletTransaction.create({
    data: {
      userId: customer.id,
      type: WalletTxType.topup,
      amount: 50000,
      method: 'jawali',
      status: WalletTxStatus.confirmed,
      note: 'شحن تجريبي عبر محفظة جوالي — من سكربت التهيئة',
    },
  });

  // ملخص
  const [users, merchants, categories, products, orders, walletTx] = await Promise.all([
    prisma.user.count(),
    prisma.merchant.count(),
    prisma.category.count(),
    prisma.product.count(),
    prisma.order.count(),
    prisma.walletTransaction.count(),
  ]);
  console.log('== اكتملت التهيئة ==');
  console.log(`المستخدمون: ${users} | التجار: ${merchants} | الفئات: ${categories} (5 جذور + ${categories - 5} فرعية)`);
  console.log(`المنتجات: ${products} (${catalog.length} مسودة + ${DEMO_PRODUCTS.length} تجريبية)`);
  console.log(`الطلبات: ${orders} (${orderNumber}) | عمليات المحفظة: ${walletTx}`);
  console.log(`كلمة مرور الحسابات التجريبية: ${DEMO_PASSWORD}`);
  console.log('تنبيه: أسعار المنتجات التجريبية الاثني عشر افتراضية لأغراض العرض فقط.');
}

main()
  .catch((e) => {
    console.error('فشلت التهيئة:', e);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
