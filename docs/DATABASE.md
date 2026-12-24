# مخطط قاعدة البيانات — توفير بلس

قاعدة البيانات: PostgreSQL، وتدار عبر Prisma (المصدر الرسمي: `server/prisma/schema.prisma`).

## المخطط العلائقي

```mermaid
erDiagram
    USER ||--o| MERCHANT : "يملك حساب تاجر"
    USER ||--o{ ORDER : "يطلب"
    USER ||--o{ WALLET_TRANSACTION : "محفظته"
    MERCHANT ||--o{ PRODUCT : "يقدم"
    CATEGORY ||--o{ PRODUCT : "يصنف"
    CATEGORY ||--o{ CATEGORY : "فئة فرعية"
    PRODUCT ||--o{ ORDER_ITEM : "يُطلب"
    ORDER ||--|{ ORDER_ITEM : "يحتوي"
    ORDER ||--o{ ORDER_STATUS_HISTORY : "سجل الحالات"
    MERCHANT ||--o{ ORDER_ITEM : "جزء التاجر من الطلب"
```

## الجداول

### users — المستخدمون
| العمود | النوع | ملاحظات |
|---|---|---|
| id | UUID | مفتاح أساسي |
| phone | varchar(20) | فريد، معرّف الدخول |
| name | varchar(120) | |
| password_hash | varchar(255) | bcrypt |
| role | enum | customer / merchant / admin / delivery |
| is_org_customer | boolean | عميل مؤسسي (يحصل على سعر الجملة) |
| wallet_balance | integer | بالريال، عدد صحيح بدون كسور |
| created_at / updated_at | timestamptz | |

### merchants — التجار
| العمود | النوع | ملاحظات |
|---|---|---|
| id | UUID | |
| user_id | UUID FK | المستخدم المالك |
| store_name | varchar(120) | اسم المؤسسة التجارية |
| license_no | varchar(60) | رقم الترخيص أو السجل التجاري |
| branch_type | enum | pharmacy / medical_store / clinic / hospital |
| status | enum | pending / approved / rejected / suspended |
| commission_rate | decimal(5,2) | نسبة العمولة، افتراضي 5.00 |
| created_at / updated_at | timestamptz | |

### categories — الفئات
| العمود | النوع |
|---|---|
| id | UUID |
| name_ar | varchar(80) |
| slug | varchar(80) فريد |
| icon | varchar(40) اختياري |
| parent_id | UUID FK اختياري |

الفئات الجذرية للمرحلة الأولى: مستهلكات طبية، أجهزة قياس منزلية، التنقل والإسعاف، التعقيم والعناية، مستلزمات العيادات والمستشفيات.

### products — المنتجات
| العمود | النوع | ملاحظات |
|---|---|---|
| id | UUID | |
| merchant_id | UUID FK | التاجر المالك |
| category_id | UUID FK | |
| name_ar | varchar(160) | |
| description | text | |
| sku | varchar(60) | فريد لكل تاجر |
| unit | varchar(40) | علبة / لفة / جهاز ... |
| price_retail | integer | سعر التجزئة بالريال |
| price_wholesale | integer | سعر الجملة للمؤسسات بالريال |
| stock | integer | الكمية المتوفرة |
| status | enum | draft / pending_review / approved / rejected |
| reject_reason | text | عند الرفض |
| images | jsonb | مصفوفة روابط |
| is_active | boolean | تفعيل/تعطيل دون حذف |
| created_at / updated_at | timestamptz | |

### orders — الطلبات
| العمود | النوع | ملاحظات |
|---|---|---|
| id | UUID | |
| order_number | varchar(20) | فريد بصيغة TP-YYMMDD-XXXX |
| customer_id | UUID FK | |
| status | enum | pending / confirmed / preparing / out_for_delivery / delivered / cancelled / returned |
| payment_method | enum | cod / wallet / jawali / one_cash / m_floos / cash_wallet |
| payment_status | enum | unpaid / awaiting_confirmation / paid / refunded |
| payment_receipt_url | text | إيصال المحافظ اليمنية |
| subtotal | integer | مجموع البنود |
| delivery_fee | integer | 1000 أو 0 عند تجاوز الحد |
| discount | integer | حفظياً للمرحلة القادمة |
| total | integer | subtotal + delivery_fee - discount |
| city | varchar(60) | صنعاء في المرحلة الأولى |
| address | text | |
| phone | varchar(20) | |
| notes | text | اختياري |
| created_at / updated_at | timestamptz | |

### order_items — بنود الطلب
| العمود | النوع | ملاحظات |
|---|---|---|
| id | UUID | |
| order_id | UUID FK | |
| product_id | UUID FK | |
| merchant_id | UUID FK | لفصل مستحقات كل تاجر |
| qty | integer | |
| unit_price | integer | السعر اللحظي عند الطلب |
| price_type | enum | retail / wholesale |
| line_total | integer | qty × unit_price |

### order_status_history — سجل حالات الطلب
| العمود | النوع |
|---|---|
| id | UUID |
| order_id | UUID FK |
| from_status / to_status | enum |
| changed_by | UUID FK اختياري |
| note | text اختياري |
| created_at | timestamptz |

### wallet_transactions — عمليات المحافظ
| العمود | النوع | ملاحظات |
|---|---|---|
| id | UUID | |
| user_id | UUID FK | صاحب المحفظة (عميل أو تاجر) |
| type | enum | topup / purchase / refund / payout |
| amount | integer | موجب دائماً، الاتجاه يحدده النوع |
| method | varchar(30) | jawali / one_cash / m_floos / cash_wallet / cod / system |
| receipt_url | text | للشحن عبر المحافظ اليمنية |
| status | enum | pending / confirmed / rejected |
| order_id | UUID FK اختياري | عند ارتباط العملية بطلب |
| note | text | |
| created_at | timestamptz | |

## قواعد سلامة مالية

- كل المبالغ بالريال اليمني كأعداد صحيحة (ريال كامل، بلا كسور) لتفادي أخطاء الفواصل العشرية.
- الخصم من المحفظة داخل معاملة (transaction) مع إنشاء الطلب وبنوده معاً: نجاح الجميع أو فشل الجميع.
- لا يُسمح بتأكيد دفع `paid` إلا من مسار إداري، ويُسجَّل من قام بتأكيده.
