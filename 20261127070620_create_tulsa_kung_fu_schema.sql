/*
# Tulsa Kung Fu — Full Schema (students, curriculum, chronicle, exams, certificates)

1. Plain-English summary
   This migration creates the database for the Tulsa Kung Fu app. It stores:
   the public student roster shown on the Lineage Scroll, each student's private
   dossier (profile ratings, Sifu notes, secret QR token), the sash-by-sash
   curriculum checklist, the Training Chronicle (instructor journal notes),
   quarterly exam records, and permanent certificate records with verification IDs.
   Two helper functions are created so that (a) a student scanning their personal
   QR code can view only their own dossier, and (b) anyone can verify a
   certificate ID — without exposing any other data to the public.

2. New Tables
   - `students` — public roster: first_name, last_initial, sash (rank),
     attendance_ready, active, joined_at. No sensitive data.
   - `student_private` — one row per student (1:1): secret QR `token`, profile
     attribute ratings (stances, hand_sets, sparring), sifu_notes, bio.
     Never readable by the public.
   - `curriculum_items` — the full sash-by-sash curriculum checklist
     (sash, category, name, sort_order). Public read.
   - `student_progress` — per-student checkbox state for each curriculum item
     (unique on student_id + item_id).
   - `journal_entries` — Training Chronicle notes (instructor-logged).
   - `exams` — quarterly exam records (date, sash tested, score, notes).
   - `certificates` — permanent certificate records with unique verification
     codes, e.g. TKF-2026-004. Public verification happens only through the
     `verify_certificate` function, never direct table access.

3. Security changes
   - Row Level Security is ENABLED on every table.
   - Public (anon): can read active students, the curriculum, and verify
     certificates via the `verify_certificate(uuid/text)` function. Can open a
     student dossier ONLY with the student's secret QR token via the
     `get_student_dossier(uuid)` function. No direct write access to anything.
   - Authenticated (Sifu / senior assistants): full read/write on all tables.
   - All helper functions are SECURITY DEFINER with a locked search_path;
     EXECUTE is revoked from PUBLIC and granted only to anon + authenticated.

4. Seed data
   - The complete 9-sash curriculum (White through Black Sash Phases 1–3) with
     traditional Hung Gar forms (Lau Gar Kuen, Sam Yin Kuen, Gung Gee Fook Fu
     Kuen, Ching Nin Kuen, Sui Ma Fah Keun, Fu Hok Sheung Ying Kuen, Sup Yin
     Kuen, Tid Sin Kuen) plus stances, blocks, kicks, hand combinations,
     QiGong, weapons, sparring and self-defense requirements.
   - Three demo students with dossiers, chronicle notes, prior exams and
   - certificates (TKF-2025-001 … 003) so the app is usable immediately, plus a
     lineage record certificate TKF-LINEAGE-001 for Sifu Kelan Hightower.
*/

-- ============================================================
-- 1. TABLES
-- ============================================================

CREATE TABLE IF NOT EXISTS students (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  first_name text NOT NULL,
  last_initial text NOT NULL,
  sash text NOT NULL DEFAULT 'White Sash',
  attendance_ready boolean NOT NULL DEFAULT false,
  active boolean NOT NULL DEFAULT true,
  joined_at date DEFAULT current_date,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS student_private (
  student_id uuid PRIMARY KEY REFERENCES students(id) ON DELETE CASCADE,
  token uuid NOT NULL UNIQUE DEFAULT gen_random_uuid(),
  stances integer NOT NULL DEFAULT 0 CHECK (stances BETWEEN 0 AND 5),
  hand_sets integer NOT NULL DEFAULT 0 CHECK (hand_sets BETWEEN 0 AND 5),
  sparring integer NOT NULL DEFAULT 0 CHECK (sparring BETWEEN 0 AND 5),
  sifu_notes text,
  bio text
);

CREATE TABLE IF NOT EXISTS curriculum_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sash text NOT NULL,
  category text NOT NULL,
  name text NOT NULL,
  sort_order integer NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS student_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  item_id uuid NOT NULL REFERENCES curriculum_items(id) ON DELETE CASCADE,
  completed boolean NOT NULL DEFAULT false,
  completed_at timestamptz,
  UNIQUE (student_id, item_id)
);

CREATE TABLE IF NOT EXISTS journal_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  entry text NOT NULL,
  author text NOT NULL DEFAULT 'Sifu Kelan Hightower',
  milestone boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS exams (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  sash text NOT NULL,
  exam_date date NOT NULL DEFAULT current_date,
  result text NOT NULL DEFAULT 'passed',
  score integer CHECK (score BETWEEN 0 AND 100),
  notes text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS certificates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cert_code text NOT NULL UNIQUE,
  student_id uuid REFERENCES students(id) ON DELETE SET NULL,
  student_name text NOT NULL,
  sash text NOT NULL,
  certificate_type text NOT NULL DEFAULT 'Sash Promotion',
  issued_on date NOT NULL DEFAULT current_date,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_students_sash ON students(sash);
CREATE INDEX IF NOT EXISTS idx_curriculum_sash ON curriculum_items(sash, sort_order);
CREATE INDEX IF NOT EXISTS idx_progress_student ON student_progress(student_id);
CREATE INDEX IF NOT EXISTS idx_journal_student ON journal_entries(student_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_exams_student ON exams(student_id, exam_date DESC);
CREATE INDEX IF NOT EXISTS idx_certificates_student ON certificates(student_id);

-- ============================================================
-- 2. ROW LEVEL SECURITY
-- ============================================================

ALTER TABLE students ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_private ENABLE ROW LEVEL SECURITY;
ALTER TABLE curriculum_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE journal_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE exams ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificates ENABLE ROW LEVEL SECURITY;

-- students: public sees the ACTIVE roster only; Sifu admins see and manage all
DROP POLICY IF EXISTS "Public can view active students" ON students;
CREATE POLICY "Public can view active students"
ON students FOR SELECT
TO anon
USING (active = true);

DROP POLICY IF EXISTS "Admins can view all students" ON students;
CREATE POLICY "Admins can view all students"
ON students FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can add students" ON students;
CREATE POLICY "Admins can add students"
ON students FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can update students" ON students;
CREATE POLICY "Admins can update students"
ON students FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove students" ON students;
CREATE POLICY "Admins can remove students"
ON students FOR DELETE
TO authenticated
USING (true);

-- student_private: admins only (students reach their own dossier via the
-- get_student_dossier token function — no direct public access at all)
DROP POLICY IF EXISTS "Admins can view student dossiers" ON student_private;
CREATE POLICY "Admins can view student dossiers"
ON student_private FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can add student dossiers" ON student_private;
CREATE POLICY "Admins can add student dossiers"
ON student_private FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can update student dossiers" ON student_private;
CREATE POLICY "Admins can update student dossiers"
ON student_private FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove student dossiers" ON student_private;
CREATE POLICY "Admins can remove student dossiers"
ON student_private FOR DELETE
TO authenticated
USING (true);

-- curriculum_items: public read (the curriculum is the school's heritage), admins write
DROP POLICY IF EXISTS "Public can view curriculum" ON curriculum_items;
CREATE POLICY "Public can view curriculum"
ON curriculum_items FOR SELECT
TO anon, authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can add curriculum" ON curriculum_items;
CREATE POLICY "Admins can add curriculum"
ON curriculum_items FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can update curriculum" ON curriculum_items;
CREATE POLICY "Admins can update curriculum"
ON curriculum_items FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove curriculum" ON curriculum_items;
CREATE POLICY "Admins can remove curriculum"
ON curriculum_items FOR DELETE
TO authenticated
USING (true);

-- student_progress: admins only
DROP POLICY IF EXISTS "Admins can view progress" ON student_progress;
CREATE POLICY "Admins can view progress"
ON student_progress FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can add progress" ON student_progress;
CREATE POLICY "Admins can add progress"
ON student_progress FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can update progress" ON student_progress;
CREATE POLICY "Admins can update progress"
ON student_progress FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove progress" ON student_progress;
CREATE POLICY "Admins can remove progress"
ON student_progress FOR DELETE
TO authenticated
USING (true);

-- journal_entries: admins only
DROP POLICY IF EXISTS "Admins can view chronicle" ON journal_entries;
CREATE POLICY "Admins can view chronicle"
ON journal_entries FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can write chronicle" ON journal_entries;
CREATE POLICY "Admins can write chronicle"
ON journal_entries FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can edit chronicle" ON journal_entries;
CREATE POLICY "Admins can edit chronicle"
ON journal_entries FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove chronicle" ON journal_entries;
CREATE POLICY "Admins can remove chronicle"
ON journal_entries FOR DELETE
TO authenticated
USING (true);

-- exams: admins only
DROP POLICY IF EXISTS "Admins can view exams" ON exams;
CREATE POLICY "Admins can view exams"
ON exams FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can record exams" ON exams;
CREATE POLICY "Admins can record exams"
ON exams FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can edit exams" ON exams;
CREATE POLICY "Admins can edit exams"
ON exams FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove exams" ON exams;
CREATE POLICY "Admins can remove exams"
ON exams FOR DELETE
TO authenticated
USING (true);

-- certificates: admins only (the public verifies through verify_certificate)
DROP POLICY IF EXISTS "Admins can view certificates" ON certificates;
CREATE POLICY "Admins can view certificates"
ON certificates FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins can issue certificates" ON certificates;
CREATE POLICY "Admins can issue certificates"
ON certificates FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can edit certificates" ON certificates;
CREATE POLICY "Admins can edit certificates"
ON certificates FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Admins can remove certificates" ON certificates;
CREATE POLICY "Admins can remove certificates"
ON certificates FOR DELETE
TO authenticated
USING (true);

-- ============================================================
-- 3. GRANTS (Data API reachability)
-- ============================================================

GRANT SELECT ON students TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON students TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON student_private TO authenticated;

GRANT SELECT ON curriculum_items TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON curriculum_items TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON student_progress TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON journal_entries TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON exams TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON certificates TO authenticated;

-- ============================================================
-- 4. HELPER FUNCTIONS (SECURITY DEFINER)
-- ============================================================

-- Student opens their own dossier by scanning their personal QR token.
CREATE OR REPLACE FUNCTION get_student_dossier(p_token uuid)
RETURNS json
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT json_build_object(
    'student', json_build_object(
      'id', s.id,
      'first_name', s.first_name,
      'last_initial', s.last_initial,
      'sash', s.sash,
      'attendance_ready', s.attendance_ready,
      'joined_at', s.joined_at
    ),
    'profile', json_build_object(
      'stances', p.stances,
      'hand_sets', p.hand_sets,
      'sparring', p.sparring,
      'sifu_notes', p.sifu_notes,
      'bio', p.bio
    ),
    'progress', COALESCE((
      SELECT json_agg(json_build_object(
        'item_id', sp.item_id,
        'completed', sp.completed,
        'completed_at', sp.completed_at
      ))
      FROM student_progress sp WHERE sp.student_id = s.id
    ), '[]'::json),
    'journal', COALESCE((
      SELECT json_agg(json_build_object(
        'id', j.id,
        'entry', j.entry,
        'author', j.author,
        'milestone', j.milestone,
        'created_at', j.created_at
      ) ORDER BY j.created_at DESC)
      FROM journal_entries j WHERE j.student_id = s.id
    ), '[]'::json),
    'certificates', COALESCE((
      SELECT json_agg(json_build_object(
        'cert_code', c.cert_code,
        'sash', c.sash,
        'certificate_type', c.certificate_type,
        'issued_on', c.issued_on
      ) ORDER BY c.issued_on DESC)
      FROM certificates c WHERE c.student_id = s.id
    ), '[]'::json)
  )
  FROM students s
  JOIN student_private p ON p.student_id = s.id
  WHERE p.token = p_token
$$;

-- Anyone can verify a certificate / lineage verification ID.
CREATE OR REPLACE FUNCTION verify_certificate(p_code text)
RETURNS json
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT json_build_object(
    'cert_code', c.cert_code,
    'student_name', c.student_name,
    'sash', c.sash,
    'certificate_type', c.certificate_type,
    'issued_on', c.issued_on
  )
  FROM certificates c
  WHERE upper(btrim(c.cert_code)) = upper(btrim(p_code))
$$;

REVOKE EXECUTE ON FUNCTION get_student_dossier(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION verify_certificate(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION get_student_dossier(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION verify_certificate(text) TO anon, authenticated;

-- ============================================================
-- 5. SEED: FULL 9-SASH CURRICULUM
-- ============================================================

INSERT INTO curriculum_items (sash, category, name, sort_order) VALUES
-- WHITE SASH
('White Sash','Stance','Horse Stance — Sei Ping Ma',1),
('White Sash','Stance','Bow & Arrow Stance — Ji Ng Ma',2),
('White Sash','Stance','Cat Stance — Diu Ma',3),
('White Sash','Blocking','Rising Block, Chop Block & Inward Deflection',4),
('White Sash','Kicking','Front Kick — Cheung Ng Koek & Low Kick',5),
('White Sash','Hand Combinations','Three-Punch Series & Palm Strike',6),
('White Sash','Form','Lau Gar Kuen',7),
('White Sash','Self-Defense','Wrist Escapes — Levels 1 & 2',8),
-- GOLD SASH
('Gold Sash','Stance','Twist Stance — Ngou Ma',1),
('Gold Sash','Blocking','Cross Block & Scooping Deflection',2),
('Gold Sash','Kicking','Side Kick & Stomp Kick',3),
('Gold Sash','Hand Combinations','Bridge-Hand Trapping Series',4),
('Gold Sash','QiGong','Ba Duan Jin (Eight Pieces of Brocade) — Movements 1–4',5),
('Gold Sash','Form','Sam Yin Kuen',6),
('Gold Sash','Sparring','Three-Step Sparring Fundamentals',7),
('Gold Sash','Self-Defense','Bear Hug Escapes — Front & Rear',8),
-- ORANGE SASH
('Orange Sash','Stance','Golden Rooster Single-Leg Stance',1),
('Orange Sash','Blocking','Double-Arm Sweep & Elbow Shield',2),
('Orange Sash','Kicking','Roundhouse & Crescent Kick',3),
('Orange Sash','Hand Combinations','Hung Gar Bridge-Arm Conditioning Drills',4),
('Orange Sash','QiGong','Ba Duan Jin — Movements 5–8',5),
('Orange Sash','Form','Gung Gee Fook Fu Kuen — Taming the Tiger',6),
('Orange Sash','Sparring','Controlled Free Sparring — Introduction',7),
('Orange Sash','Self-Defense','Choke Escapes',8),
-- PURPLE SASH
('Purple Sash','Stance','Stance Transitions Under Pressure',1),
('Purple Sash','Blocking','Parry-to-Trap Combinations',2),
('Purple Sash','Kicking','Rear Thrust Kick',3),
('Purple Sash','Hand Combinations','Tiger Claw Applications — Fu Jau',4),
('Purple Sash','QiGong','Yi Jin Jing — Introduction',5),
('Purple Sash','Form','Ching Nin Kuen',6),
('Purple Sash','Sparring','Defense-First Sparring Drills',7),
('Purple Sash','Self-Defense','Ground Recovery & Escape',8),
-- BLUE SASH
('Blue Sash','Stance','Horse Stance Endurance — 3 Minutes',1),
('Blue Sash','Blocking','Simultaneous Strike-and-Block Flow',2),
('Blue Sash','Kicking','Kick-Counter Drills',3),
('Blue Sash','Hand Combinations','Crane Hand — Beak Strike & Wing Blocks',4),
('Blue Sash','QiGong','Yi Jin Jing — Full Set',5),
('Blue Sash','Form','Sui Ma Fah Keun',6),
('Blue Sash','Sparring','Multiple-Attacker Sequences — Two on One',7),
('Blue Sash','Self-Defense','Improvised Weapon Defense',8),
-- GREEN SASH
('Green Sash','Stance','All-Stance Transition Circuit',1),
('Green Sash','Form','Fu Hok Sheung Ying Kuen — Tiger & Crane',2),
('Green Sash','Hand Combinations','Tiger–Crane Paired Applications',3),
('Green Sash','Kicking','Low Sweep & Reap',4),
('Green Sash','QiGong','Iron Shirt Qigong — Stage 1',5),
('Green Sash','Weapons','Single Staff Fundamentals',6),
('Green Sash','Sparring','Tournament-Rules Sparring',7),
('Green Sash','Self-Defense','Multiple-Attacker Escapes',8),
-- BROWN SASH
('Brown Sash','Form','Sup Yin Kuen',1),
('Brown Sash','Weapons','Ng Long Pai Kwan — Fifth Brother Eight Trigram Pole',2),
('Brown Sash','QiGong','Iron Shirt Qigong — Stage 2',3),
('Brown Sash','Sparring','Full-Contact Readiness — Protective Gear',4),
('Brown Sash','Self-Defense','Disarming Fundamentals',5),
('Brown Sash','Hand Combinations','Five Animals Applications — Dragon & Snake',6),
('Brown Sash','Blocking','Counter-to-Throw Bridge Work',7),
('Brown Sash','Stance','Iron Horse — 5-Minute Endurance Test',8),
-- RED SASH
('Red Sash','Form','Tid Sin Kuen — Iron Wire Fist',1),
('Red Sash','QiGong','Iron Wire Breathwork Integration',2),
('Red Sash','Weapons','Butterfly Swords — Wu Dip Do Fundamentals',3),
('Red Sash','Sparring','Instructor-Level Control & Teaching Spars',4),
('Red Sash','Self-Defense','Advanced Disarms & Restraints',5),
('Red Sash','Hand Combinations','Twelve Bridge Hands — Completion',6),
('Red Sash','Stance','Whole-Set Rooting Demonstration',7),
-- BLACK SASH — PHASE 1
('Black Sash','Form','Comprehensive Review — All Eight Hand Sets',1),
('Black Sash','Weapons','Pole Form Certification',2),
('Black Sash','Sparring','Controlled Challenge Matches',3),
('Black Sash','Teaching','Assistant Instructor Certification — Class Leading',4),
('Black Sash','Self-Defense','Scenario-Based Testing',5),
-- BLACK SASH — PHASE 2
('Black Sash','Weapons','Butterfly Sword Form — Wu Dip Do',1),
('Black Sash','Teaching','Curriculum Instruction Certification',2),
('Black Sash','Sparring','Free-Fight Endurance Rounds',3),
('Black Sash','QiGong','Instructor-Level QiGong Theory',4),
-- BLACK SASH — PHASE 3
('Black Sash','Weapons','Multiple Weapons Mastery Review',1),
('Black Sash','Teaching','Full Instructor Certification',2),
('Black Sash','Form','Signature Form Development',3),
('Black Sash','Sparring','Leadership Demonstration & Grading Board',4)
ON CONFLICT DO NOTHING;

-- ============================================================
-- 6. SEED: DEMO STUDENTS + DOSSIERS + CHRONICLE + EXAMS + CERTIFICATES
-- ============================================================

INSERT INTO students (id, first_name, last_initial, sash, attendance_ready, active, joined_at) VALUES
('a1a1a1a1-0000-4000-8000-000000000001','Marcus','J.','Blue Sash',true,true,'2023-09-05'),
('a1a1a1a1-0000-4000-8000-000000000002','Aisha','T.','Green Sash',true,true,'2022-06-14'),
('a1a1a1a1-0000-4000-8000-000000000003','Daniel','R.','Gold Sash',false,true,'2024-09-03')
ON CONFLICT (id) DO NOTHING;

INSERT INTO student_private (student_id, stances, hand_sets, sparring, sifu_notes, bio) VALUES
('a1a1a1a1-0000-4000-8000-000000000001',4,4,3,
 'Strong root and clean bridge arms. Focus this quarter on relaxing the shoulders during Fu Hok transitions and keeping the tiger claw honest.',
 'Marcus joined after years of distance running — his endurance is a weapon. He is our steadiest presence on the sparring floor.'),
('a1a1a1a1-0000-4000-8000-000000000002',5,4,4,
 'Exceptional stance work. Aisha should begin leading warm-ups to develop instructor presence ahead of Brown Sash.',
 'Aisha came up through our youth program and never left. She is the standard for Iron Shirt conditioning in the school.'),
('a1a1a1a1-0000-4000-8000-000000000003',3,2,1,
 'Daniel is finding his rhythm after a slow first year. Drill the three-punch series daily — the bridge will follow.',
 'Newest member of the inner circle. A dedicated note-taker who films every form correction.')
ON CONFLICT (student_id) DO NOTHING;

-- Progress: completed work appropriate to each rank
INSERT INTO student_progress (student_id, item_id, completed, completed_at)
SELECT 'a1a1a1a1-0000-4000-8000-000000000001', id, true, now() - interval '120 days'
FROM curriculum_items
WHERE sash IN ('White Sash','Gold Sash','Orange Sash','Purple Sash')
ON CONFLICT DO NOTHING;

INSERT INTO student_progress (student_id, item_id, completed, completed_at)
SELECT 'a1a1a1a1-0000-4000-8000-000000000001', id, true, now() - interval '40 days'
FROM curriculum_items
WHERE sash = 'Blue Sash' AND category IN ('Stance','Form','QiGong')
ON CONFLICT DO NOTHING;

INSERT INTO student_progress (student_id, item_id, completed, completed_at)
SELECT 'a1a1a1a1-0000-4000-8000-000000000002', id, true, now() - interval '150 days'
FROM curriculum_items
WHERE sash IN ('White Sash','Gold Sash','Orange Sash','Purple Sash','Blue Sash')
ON CONFLICT DO NOTHING;

INSERT INTO student_progress (student_id, item_id, completed, completed_at)
SELECT 'a1a1a1a1-0000-4000-8000-000000000002', id, true, now() - interval '50 days'
FROM curriculum_items
WHERE sash = 'Green Sash' AND category IN ('Form','QiGong','Stance')
ON CONFLICT DO NOTHING;

INSERT INTO student_progress (student_id, item_id, completed, completed_at)
SELECT 'a1a1a1a1-0000-4000-8000-000000000003', id, true, now() - interval '80 days'
FROM curriculum_items
WHERE sash = 'White Sash'
ON CONFLICT DO NOTHING;

INSERT INTO student_progress (student_id, item_id, completed, completed_at)
SELECT 'a1a1a1a1-0000-4000-8000-000000000003', id, true, now() - interval '20 days'
FROM curriculum_items
WHERE sash = 'Gold Sash' AND category IN ('Stance','Form')
ON CONFLICT DO NOTHING;

-- Training Chronicle
INSERT INTO journal_entries (student_id, entry, milestone, created_at) VALUES
('a1a1a1a1-0000-4000-8000-000000000001','Passed quarterly exam with distinction. Gung Gee Fook Fu Kuen performed without hesitation — the tiger section finally has teeth.',true, now() - interval '270 days'),
('a1a1a1a1-0000-4000-8000-000000000001','Three-minute horse stance completed with a full water cup balanced. Root is setting in.',false, now() - interval '120 days'),
('a1a1a1a1-0000-4000-8000-000000000001','Began Sui Ma Fah Keun. Reminded him: the set is short, but every bridge must speak.',false, now() - interval '45 days'),
('a1a1a1a1-0000-4000-8000-000000000002','Promoted to Green Sash. Her Tiger & Crane opening is the cleanest in the school.',true, now() - interval '240 days'),
('a1a1a1a1-0000-4000-8000-000000000002','Led warm-up for the full class for the first time. Natural teacher presence.',false, now() - interval '60 days'),
('a1a1a1a1-0000-4000-8000-000000000003','First month complete. White Sash earned. Daniel shows up early and writes everything down — that habit will carry him far.',true, now() - interval '300 days'),
('a1a1a1a1-0000-4000-8000-000000000003','Working on Sam Yin Kuen section two. Shoulders still riding high — assign breathing drill.',false, now() - interval '15 days')
ON CONFLICT DO NOTHING;

-- Exam archive
INSERT INTO exams (student_id, sash, exam_date, result, score, notes) VALUES
('a1a1a1a1-0000-4000-8000-000000000001','Purple Sash','2025-03-15','passed',92,'Outstanding bridge conditioning.'),
('a1a1a1a1-0000-4000-8000-000000000001','Blue Sash','2025-06-21','passed',95,'Best exam of the quarter.'),
('a1a1a1a1-0000-4000-8000-000000000002','Blue Sash','2024-12-14','passed',93,'Cranework is exceptional.'),
('a1a1a1a1-0000-4000-8000-000000000002','Green Sash','2025-03-15','passed',90,'Fu Hok Sheung Ying Kuen approved.'),
('a1a1a1a1-0000-4000-8000-000000000003','White Sash','2025-01-18','passed',86,'Fundamentals in place.')
ON CONFLICT DO NOTHING;

-- Certificates with verification codes
INSERT INTO certificates (cert_code, student_id, student_name, sash, certificate_type, issued_on) VALUES
('TKF-LINEAGE-001',NULL,'Sifu Kelan Hightower','Black Sash','Lineage Record — 11th Generation','2015-06-01'),
('TKF-2025-001','a1a1a1a1-0000-4000-8000-000000000001','Marcus J.','Blue Sash','Sash Promotion','2025-06-21'),
('TKF-2025-002','a1a1a1a1-0000-4000-8000-000000000002','Aisha T.','Green Sash','Sash Promotion','2025-03-15'),
('TKF-2025-003','a1a1a1a1-0000-4000-8000-000000000003','Daniel R.','White Sash','Sash Promotion','2025-01-18')
ON CONFLICT (cert_code) DO NOTHING;
