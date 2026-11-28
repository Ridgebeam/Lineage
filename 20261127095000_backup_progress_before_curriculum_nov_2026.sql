-- Safety snapshot of student progress (with item names) before the curriculum is replaced.
-- Already applied to the live project. On a fresh install it simply creates an empty, locked-down table.
CREATE TABLE IF NOT EXISTS progress_backup_20261127 AS
SELECT p.student_id, s.first_name, s.last_initial, c.sash, c.category, c.name AS item_name, p.status, p.completed, p.completed_at
FROM student_progress p
JOIN curriculum_items c ON c.id = p.item_id
JOIN students s ON s.id = p.student_id;

-- Private: RLS on with no policies, and no API access.
ALTER TABLE progress_backup_20261127 ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON progress_backup_20261127 FROM anon, authenticated;
