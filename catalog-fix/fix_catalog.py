#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""إصلاح أسطر ملف data/catalog.b64 (الكتالوج المضغوط) والتحقق من بصمته.

يعمل داخل GitHub Actions: يقرأ الملف الحالي، يستبدل الأسطر التالفة بالصحيحة،
ثم يتحقق من SHA256 للمحتوى (بعد إزالة المسافات) — يفشل صراحة ولا يكتب
أي تغيير عند عدم التطابق."""
import hashlib
import sys

EXPECTED_SHA256 = 'df1cd8fbba7e84cc69f9a2b04221dabab26e2d417e40735dd6def89498a4eaa0'
PATH = 'data/catalog.b64'

# أرقام الأسطر التالفة -> الأسطر الصحيحة
FIXES = {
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
}

with open(PATH, encoding='ascii') as f:
    lines = f.read().split('\n')

for num, correct in FIXES.items():
    if num > len(lines):
        print('سطر خارج النطاق:', num)
        sys.exit(1)
    lines[num - 1] = correct

content = '\n'.join(lines)
stripped = ''.join(content.split())
actual = hashlib.sha256(stripped.encode('ascii')).hexdigest()
print('stripped sha256:', actual)
if actual != EXPECTED_SHA256:
    print('فشل التحقق: البصمة غير مطابقة — لن تُكتب أي تغييرات')
    sys.exit(1)
with open(PATH, 'w', encoding='ascii') as f:
    f.write(content)
print('تم إصلاح الملف والتحقق من بصمته بنجاح')
