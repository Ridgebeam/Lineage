/*
# Add next_cert_code() — sequential Verification ID generator

1. Plain-English summary
   Creates a helper function the Sifu's "Promote / Pass Exam" button calls to get
   the next unused verification ID for the current year, e.g. TKF-2026-001,
   TKF-2026-002, … It counts the certificates already issued this year and
   returns the next number in the sequence.

2. New functions
   - `next_cert_code()` returns text — SECURITY DEFINER, locked search_path.
     Callable only by authenticated Sifu admins.

3. Security changes
   - EXECUTE revoked from PUBLIC and anon; granted to authenticated only.
   - The certificates table itself stays closed to the public: verification
     still happens only through the existing verify_certificate() function.
*/

CREATE OR REPLACE FUNCTION next_cert_code()
RETURNS text
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_year text := to_char(now(), 'YYYY');
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM certificates
  WHERE cert_code LIKE 'TKF-' || v_year || '-%';
  RETURN 'TKF-' || v_year || '-' || lpad((v_count + 1)::text, 3, '0');
END;
$$;

REVOKE EXECUTE ON FUNCTION next_cert_code() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION next_cert_code() TO authenticated;
