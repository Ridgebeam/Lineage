/*
# Tighten anon grants — revoke unused write privileges

1. Plain-English summary
   The public (anon) role should only ever READ the student roster and the
   curriculum. Write privileges were granted broadly by the first migration,
   but no policy ever allowed anon writes. This removes those unused grants so
   the privilege surface matches the app exactly.

2. Security changes
   - Revokes INSERT / UPDATE / DELETE from anon on all seven tables.
   - Public keeps SELECT on students and curriculum_items only.
   - No policy changes: RLS already blocked these writes.
*/

REVOKE INSERT, UPDATE, DELETE ON students FROM anon;
REVOKE INSERT, UPDATE, DELETE ON student_private FROM anon;
REVOKE INSERT, UPDATE, DELETE ON curriculum_items FROM anon;
REVOKE INSERT, UPDATE, DELETE ON student_progress FROM anon;
REVOKE INSERT, UPDATE, DELETE ON journal_entries FROM anon;
REVOKE INSERT, UPDATE, DELETE ON exams FROM anon;
REVOKE INSERT, UPDATE, DELETE ON certificates FROM anon;
