/**
 * مغلف التهيئة — توفير بلس
 *
 * يتحقق قبل التهيئة من سلامة ملف الكتالوج المضغوط data/catalog.b64 عبر
 * بصمة SHA256، وإن وجد أسطراً تالفة من عملية النقل يستبدلها بالأسطر
 * الصحيحة من الجدول أدناه ثم يعيد التحقق — ولا يكتب الملف إلا بعد
 * مطابقة البصمة تماماً. بعدها يشغّل سكربت التهيئة seed.ts.
 *
 * التشغيل (من مجلد server): npm run db:seed
 *
 * ملاحظة: هذا المغلف ضمان سلامة نقل لمرة واحدة؛ بعد أول تشغيل ناجح يمكن
 * (اختيارياً) تنفيذ git commit للملف المصلح لتثبيت النسخة السليمة في
 * المستودع، ثم تحويل db:seed إلى "ts-node prisma/seed.ts" مباشرة.
 */
import * as crypto from 'crypto';
import * as fs from 'fs';
import * as path from 'path';

const B64_PATH = path.join(__dirname, '..', '..', 'data', 'catalog.b64');

/** البصمة المرجعية للمحتوى بعد إزالة المسافات البيضاء */
const EXPECTED_SHA256 = 'df1cd8fbba7e84cc69f9a2b04221dabab26e2d417e40735dd6def89498a4eaa0';

/** الأسطر الصحيحة (برقم السطر) لمعالجة أي تلف محتمل من النقل */
const LINE_FIXES: Record<number, string> = {
  73: '7Eq0DQ2f31BQAcohrt0Udyzy4tSd8hqXPmEMz/CgQjyeUNjDoQxcG13Oredu0CJ8Tw01LUeSVyfsFBkrwRKN3lpfxqGWB03fQ/Vo',
  78: 'fiJJJnfJ6/19dPkKD+yE+OZjslwV6+X1NVEs1JdZizo3hsQM/z9DPlAXkpijHffyrchMo3x/wL7FIxLVIC0/QE+HcOBFG/hYtCL1',
  80: 'dpKc7hXB2KdwTcK4qIkgEk4ocK00v7FS/nWpKtY/v7tUWhOrhdot/jROAj89Ha4V94q5iEjsLX36mBiMF8xl6Qm+ZiM3B0O8VdFQ',
  124: '11VYKa4vr6+ISrWEfOmCyCGJV2EfATEDXUpcDRs/lQ+3NiHRSSMT7wubzteswNu2Aop46pGSfypvemFEEEKUx2L58OVnIjsbc06I',
  126: 'gYIqbudk+r3UenFMpUziquGZMnZFOxh1OiZm0p2UunIz27PBar4gdeIzGTPcGzBDFCASUYFRMruyQKdmH3hPy4cdC7g1XD+MY2og',
  162: 'OBRthA9VXq1DrnCEPkYouAbk1sSqO1bY4WRyScIu40aMfANRbIcpWDjgWBH6j+mRT8EJMp5RhVLPTOQ/RZ8Y7CbCLyXaRd6HLs5Y',
  191: 'Ih8xd4DbDwz+AMX0W2LNEsUybKIoztcAgsRq3+0545tcXM50dOUXYdW5sCDi6Op8XSxSjQlySutYWJBuNpZLxnAYw8SPQoGx2nVU',
  225: 'UtNH8F5YWsEkWisYnnPvDn5udugpH3OKUK4djQ/+QHbfZ4niU+WyKOSo5i/ykfAXyXKFHFIrpVWS6TklZIhSZxt+2oQtMb8RpRnF',
  230: 'aYxcxKBYeweH7mN1XZXNahjbvk8BbedYNScuDgsV5v8n8kAObY5sSSSPdCkjk66C+Ho+1Z7nYN5tpeJLJ1znyK3SKF4v6MEFEb0H',
  243: 'S+03DQXaBBU5SklbJxk2dQx8CMQ1Ed+VknTLVHE81p+uT2OWFaXAKE5MTNT7PtLd8abvoPIe6dUngusvIJMStl61tU/HshdIxbxD',
  288: 'Gq8+VXs5k4wjF3iRT6ZTvCFlJ/gc3sVXZrfwWWJJ1Aa9ZM7Q2fIcENy+6hl/mjJT2u0Tacui1EVPSNHLNOqa99NJLppjr2QSIw7T',
  307: 'e7oolou4sFoNFoYDJuKpjWxhR1QUe4+dE1+ow1AZ5jGX4soArmet53uUYXGA9f5qg6ANnNTnFRxdVrOYkmYwmYFKV6R9TGM+UnbQ',
  320: 'rIlyBysCpa77WBaGeEXhCifkped640HL8XujS749SO31VqL8ZyKmx6bCO1R02uFSvNA5xsLJ1IysAx7FosgEYDDWTRF6Ot9gBXbY',
  323: 'WOdvKUJOQZGYU54ryBhEyiu8wqoUCHIXqmTNa5V8QRV235Wpqf57nlxyKyOHQGTvIef0RAAeYGUFW3Sx7natgqY5pZHEk5GPVkul',
  344: '+DyVJcf4+G6kBuaO1p0g6Nui4tsBViRCMLrBayCNQZ40WCOFL/s2Gi4jcbyTM78Yn4JbehOwuSwyms38Ij5f+JVz6piVdAx1B8wd',
};

function sha256(text: string): string {
  return crypto.createHash('sha256').update(text).digest('hex');
}

function ensureCatalogIntegrity(): void {
  const raw = fs.readFileSync(B64_PATH, 'utf-8');
  if (sha256(raw.replace(/\s+/g, '')) === EXPECTED_SHA256) {
    console.log('سلامة الكتالوج: البصمة مطابقة');
    return;
  }
  console.log('بصمة الكتالوج غير مطابقة — تطبيق إصلاحات الأسطر المنقولة...');
  const lines = raw.split('\n');
  for (const key of Object.keys(LINE_FIXES)) {
    const num = Number(key);
    if (num > lines.length) {
      throw new Error(`سطر الإصلاح ${num} خارج نطاق الملف`);
    }
    lines[num - 1] = LINE_FIXES[num];
  }
  const fixed = lines.join('\n');
  if (sha256(fixed.replace(/\s+/g, '')) !== EXPECTED_SHA256) {
    throw new Error('فشل إصلاح الكتالوج: البصمة لا تزال غير مطابقة بعد الإصلاحات');
  }
  fs.writeFileSync(B64_PATH, fixed, 'ascii');
  console.log('تم إصلاح ملف الكتالوج والتحقق من بصمته بنجاح');
}

ensureCatalogIntegrity();

// تشغيل سكربت التهيئة (استيراد ديناميكي لضمان تنفيذ الإصلاح أولاً)
import('./seed').catch((err) => {
  console.error('فشل تحميل سكربت التهيئة:', err);
  process.exitCode = 1;
});
