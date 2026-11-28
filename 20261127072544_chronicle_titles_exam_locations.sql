/*
# Chronicle focus titles and exam locations

1. Plain-English summary
   Two small record-keeping upgrades:
   - Chronicle (journal) notes can now carry a short focus-area title
     (e.g. "Refining Sam Yin Kuen") above the note text.
   - Exam records record where the examination took place (defaults to
     "Main Kwoon" for existing and future rows).

2. Modified tables
   - `journal_entries`: new nullable column `title` (text).
   - `exams`: new column `location` (text, NOT NULL, default 'Main Kwoon').

3. Functions
   - `get_student_dossier` recreated to include each chronicle entry's title.

4. Security changes
   - None. New columns are covered by existing grants and policies.

5. Seed data
   - Backfills fitting titles onto the existing demo chronicle entries.
*/

ALTER TABLE journal_entries ADD COLUMN IF NOT EXISTS title text;
ALTER TABLE exams ADD COLUMN IF NOT EXISTS location text NOT NULL DEFAULT 'Main Kwoon';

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
        'title', j.title,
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

-- Backfill titles onto the seeded demo chronicle
UPDATE journal_entries SET title = 'Quarterly Examination Passed'
WHERE title IS NULL AND milestone = true;
UPDATE journal_entries SET title = 'Form Refinement'
WHERE title IS NULL AND milestone = false;
