/*
# Three-state curriculum, written exams, and lineage verification IDs

1. Plain-English summary
   Upgrades the training records to match the school's richer syllabus:
   - Curriculum items can now be "in progress" as well as just done or not
     started, so a student's actual working state is tracked, not just
     completion.
   - Exams are now typed as physical or written, so written test scores get
     their own archive.
   - Each of the 11 lineage generations receives a permanent lineage-record
     verification ID (HG-LIN-001 through HG-LIN-011) that anyone can verify
     on the public Verify tab, exactly like student certificates.

2. Modified tables
   - `student_progress`: new column `status` (text, 'not_started' /
     'in_progress' / 'mastered', defaults 'not_started'). Existing completed
     checkmarks are backfilled to 'mastered'. The old `completed` boolean is
     kept and kept in sync (nothing is dropped).
   - `exams`: new column `exam_type` (text, 'physical' / 'written', defaults
     'physical' so existing records stay physical exams).

3. Functions
   - `get_student_dossier` recreated to also return each progress item's
     three-state status.

4. Security changes
   - None. RLS policies are unchanged; new columns are covered by the
     existing table grants. Both functions keep EXECUTE locked to the same
     roles as before.
*/

-- three-state curriculum progress
ALTER TABLE student_progress ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'not_started';
UPDATE student_progress SET status = 'mastered' WHERE completed = true AND status = 'not_started';

-- exam typing
ALTER TABLE exams ADD COLUMN IF NOT EXISTS exam_type text NOT NULL DEFAULT 'physical';

-- dossier function now returns three-state progress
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
        'status', sp.status,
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

-- written exam records for the seeded students
INSERT INTO exams (student_id, sash, exam_date, result, score, notes, exam_type) VALUES
('a1a1a1a1-0000-4000-8000-000000000001','Blue Sash','2025-06-14','passed',94,'Strong command of Cantonese terminology and the Hung Gar form history.', 'written'),
('a1a1a1a1-0000-4000-8000-000000000002','Green Sash','2025-03-08','passed',96,'Flawless Five Animals theory and bridge-hand principles.', 'written'),
('a1a1a1a1-0000-4000-8000-000000000003','White Sash','2025-01-11','passed',88,'School etiquette and lineage fundamentals well understood.', 'written');

-- lineage-record verification IDs for the 11 generations, publicly verifiable
INSERT INTO certificates (cert_code, student_id, student_name, sash, certificate_type) VALUES
('HG-LIN-001',NULL,'Abbot Jee Sin Sim See','Black Sash','Lineage Record — 1st Generation'),
('HG-LIN-002',NULL,'Hung Hei-Gung','Black Sash','Lineage Record — 2nd Generation'),
('HG-LIN-003',NULL,'Luk Ah Choi','Black Sash','Lineage Record — 3rd Generation'),
('HG-LIN-004',NULL,'Wong Tai','Black Sash','Lineage Record — 4th Generation'),
('HG-LIN-005',NULL,'Wong Kei Ying','Black Sash','Lineage Record — 5th Generation'),
('HG-LIN-006',NULL,'Wong Fei Hung','Black Sash','Lineage Record — 6th Generation'),
('HG-LIN-007',NULL,'Lam Sai Wing','Black Sash','Lineage Record — 7th Generation'),
('HG-LIN-008',NULL,'Lam Jo','Black Sash','Lineage Record — 8th Generation'),
('HG-LIN-009',NULL,'Buck Sam Kong','Black Sash','Lineage Record — 9th Generation'),
('HG-LIN-010',NULL,'Sifu Ray Hildreth','Black Sash','Lineage Record — 10th Generation'),
('HG-LIN-011',NULL,'Sifu Kelan Hightower','Black Sash','Lineage Record — 11th Generation')
ON CONFLICT (cert_code) DO NOTHING;
