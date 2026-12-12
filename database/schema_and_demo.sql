-- =============================================================================
-- إدارة مكتب المحاماة - PostgreSQL Schema & Demo Account Script (pgAdmin 4)
-- =============================================================================
-- ملاحظة: شغّل هذا السكربت داخل قاعدة بيانات مخصصة مثل: lawyer_app
-- يحتوي على الجداول الخمسة + حساب تجربة جاهز لاختبار التطبيق:
--   Email    : demo@lawyer-app.local
--   Password : Test@12345
-- =============================================================================

CREATE TABLE IF NOT EXISTS lawyers (
  id SERIAL PRIMARY KEY,
  uid TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT,
  phone TEXT NOT NULL DEFAULT '',
  office_name TEXT,
  address TEXT,
  appointment_alerts BOOLEAN NOT NULL DEFAULT TRUE,
  case_alerts BOOLEAN NOT NULL DEFAULT TRUE,
  reminder_days_ahead INTEGER NOT NULL DEFAULT 14,
  seeded BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS clients (
  id SERIAL PRIMARY KEY,
  lawyer_id INTEGER NOT NULL REFERENCES lawyers(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  address TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS cases (
  id SERIAL PRIMARY KEY,
  lawyer_id INTEGER NOT NULL REFERENCES lawyers(id) ON DELETE CASCADE,
  client_id INTEGER NOT NULL REFERENCES clients(id) ON DELETE RESTRICT,
  case_number TEXT NOT NULL,
  title TEXT NOT NULL,
  court_name TEXT NOT NULL DEFAULT '',
  case_type TEXT,
  status TEXT NOT NULL DEFAULT 'OPEN',
  start_date TEXT,
  next_hearing_date TEXT,
  notes TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS appointments (
  id SERIAL PRIMARY KEY,
  lawyer_id INTEGER NOT NULL REFERENCES lawyers(id) ON DELETE CASCADE,
  case_id INTEGER REFERENCES cases(id) ON DELETE RESTRICT,
  description TEXT NOT NULL,
  appointment_date TEXT NOT NULL,
  appointment_time TEXT NOT NULL,
  location TEXT,
  status TEXT NOT NULL DEFAULT 'SCHEDULED',
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS notification_reads (
  id SERIAL PRIMARY KEY,
  lawyer_id INTEGER NOT NULL REFERENCES lawyers(id) ON DELETE CASCADE,
  alert_key TEXT NOT NULL,
  read_at TIMESTAMP DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS notification_reads_lawyer_key_idx
  ON notification_reads(lawyer_id, alert_key);

-- -----------------------------------------------------------------------------
-- إدخال حساب التجربة وبيانات عربيّة تجريبية (يعمل لمرة واحدة فقط)
-- -----------------------------------------------------------------------------
INSERT INTO lawyers (
  uid, full_name, email, password_hash, phone, office_name, address,
  appointment_alerts, case_alerts, reminder_days_ahead, seeded
)
VALUES (
  'demo-lawyer-001',
  'أ. كريم عبد الرحمن',
  'demo@lawyer-app.local',
  '$2b$10$K7pJfkhIfSaDEY/MHQb6y.qQYQotr30uxpIjhohkacDsvsMsRD7rC',
  '01012345678',
  'مكتب العدالة للمحاماة والاستشارات',
  'القاهرة - وسط البلد - شارع قصر النيل',
  TRUE,
  TRUE,
  14,
  TRUE
)
ON CONFLICT (uid) DO NOTHING;

DO $$
DECLARE
  v_lawyer_id INTEGER;
  v_c1 INTEGER;
  v_c2 INTEGER;
  v_c3 INTEGER;
  v_case1 INTEGER;
  v_case2 INTEGER;
BEGIN
  SELECT id INTO v_lawyer_id FROM lawyers WHERE uid = 'demo-lawyer-001';

  IF v_lawyer_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM clients WHERE lawyer_id = v_lawyer_id
  ) THEN
    INSERT INTO clients (lawyer_id, full_name, phone, email, address, notes)
    VALUES (
      v_lawyer_id,
      'خالد إبراهيم السيد',
      '01098765432',
      'khaled.ibrahim@example.com',
      'القاهرة - مدينة نصر',
      'عميل دائم في القضايا التجارية'
    ) RETURNING id INTO v_c1;

    INSERT INTO clients (lawyer_id, full_name, phone, email, address, notes)
    VALUES (
      v_lawyer_id,
      'سارة محمد عبد الله',
      '01123456789',
      'sara.mohamed@example.com',
      'الجيزة - المهندسين',
      ''
    ) RETURNING id INTO v_c2;

    INSERT INTO clients (lawyer_id, full_name, phone, email, address, notes)
    VALUES (
      v_lawyer_id,
      'طارق حسن مصطفى',
      '01234567890',
      'tarek.hassan@example.com',
      'الإسكندرية - سموحة',
      ''
    ) RETURNING id INTO v_c3;

    INSERT INTO cases (
      lawyer_id, client_id, case_number, title, court_name, case_type,
      status, start_date, next_hearing_date, notes, description
    )
    VALUES (
      v_lawyer_id, v_c1, '2026/104', 'دعوى تعويض عقد توريد',
      'محكمة القاهرة الاقتصادية', 'تجاري', 'IN_PROGRESS',
      TO_CHAR(CURRENT_DATE - INTERVAL '30 days', 'YYYY-MM-DD'),
      TO_CHAR(CURRENT_DATE + INTERVAL '2 days', 'YYYY-MM-DD'),
      'تجهيز حافظة المستندات النهائية',
      'مطالبة بتعويض مالي عن الإخلال ببنود عقد توريد بضائع'
    ) RETURNING id INTO v_case1;

    INSERT INTO cases (
      lawyer_id, client_id, case_number, title, court_name, case_type,
      status, start_date, next_hearing_date, notes, description
    )
    VALUES (
      v_lawyer_id, v_c2, '2026/218', 'نزاع ملكية عقارية',
      'محكمة الجيزة الابتدائية', 'مدني', 'OPEN',
      TO_CHAR(CURRENT_DATE - INTERVAL '10 days', 'YYYY-MM-DD'),
      TO_CHAR(CURRENT_DATE + INTERVAL '7 days', 'YYYY-MM-DD'),
      'استخراج شهادة تصرفات عقارية',
      'إثبات ملكية وحدة سكنية وفق العقود المسجلة'
    ) RETURNING id INTO v_case2;

    INSERT INTO cases (
      lawyer_id, client_id, case_number, title, court_name, case_type,
      status, start_date, next_hearing_date, notes, description
    )
    VALUES (
      v_lawyer_id, v_c3, '2025/890', 'استئناف حكم عمالي',
      'محكمة استئناف الإسكندرية', 'عمالي', 'CLOSED',
      TO_CHAR(CURRENT_DATE - INTERVAL '120 days', 'YYYY-MM-DD'),
      NULL,
      'صدر الحكم لصالح الموكل',
      'استئناف تعويض إنهاء خدمة تعسفي'
    );

    INSERT INTO appointments (
      lawyer_id, case_id, description, appointment_date, appointment_time, location, status
    )
    VALUES
    (
      v_lawyer_id,
      v_case1,
      'مراجعة مستندات دعوى التعويض مع الموكل',
      TO_CHAR(CURRENT_DATE + INTERVAL '1 day', 'YYYY-MM-DD'),
      '11:30',
      'مقر المكتب',
      'SCHEDULED'
    ),
    (
      v_lawyer_id,
      v_case2,
      'حضور جلسة تقديم المذكرات',
      TO_CHAR(CURRENT_DATE + INTERVAL '5 days', 'YYYY-MM-DD'),
      '09:30',
      'محكمة الجيزة الابتدائية - قاعة 4',
      'SCHEDULED'
    );
  END IF;
END $$;
