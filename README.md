# إدارة مكتب المحاماة (Lawyer Office Management)

مشروع متكامل لإدارة مكتب المحاماة باللغة العربية (**RTL**) مبني بالتقنيات التالية:

- **قاعدة البيانات:** `PostgreSQL` + `pgAdmin 4` (`database/schema_and_demo.sql`)
- **الباك إند:** `Java 17` + `Spring Boot 3` + `Maven` (`spring-boot-backend/`)
- **تطبيق الهاتف:** `Flutter` + `Dart` + `Gradle` (`flutter-app/`)

---

## حساب التجربة (Demo Account)
- **البريد الإلكتروني:** `demo@lawyer-app.local`
- **كلمة المرور:** `Test@12345`

---

## خطوات التشغيل بالترتيب

### 1. قاعدة البيانات (`PostgreSQL + pgAdmin 4`)
1. أنشئ قاعدة بيانات باسم `lawyer_app` داخل **pgAdmin 4**.
2. نفّذ الملف `database/schema_and_demo.sql` داخل **Query Tool** لإنشاء الجداول الخمسة وحساب التجربة والبيانات الأولية.

### 2. الباك إند (`Java Spring Boot + Maven`)
```bash
cd spring-boot-backend
DB_HOST=localhost DB_PORT=5432 DB_NAME=lawyer_app DB_USER=postgres DB_PASSWORD=كلمة_مرور_postgres APP_JWT_SECRET="MyLocalSecretKeyAtLeast32CharsLong123456" mvn spring-boot:run
```

### 3. تطبيق الهاتف (`Flutter + Dart + Gradle`)
```bash
cd flutter-app
flutter pub get
# لتوصيل الهاتف عبر USB بالباك إند المحلي:
adb reverse tcp:8080 tcp:8080
flutter run
# لإنتاج ملف APK:
flutter build apk --release
```
