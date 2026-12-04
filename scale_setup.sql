-- ============================================================
-- Wyze scale scans alongside InBody
-- Run ONCE in Supabase → SQL Editor → New query → Run
-- Safe to re-run (idempotent).
-- ============================================================

-- 1. Which machine took the scan. Existing rows are InBody.
ALTER TABLE inbody_scans ADD COLUMN IF NOT EXISTS device text NOT NULL DEFAULT 'inbody';
ALTER TABLE inbody_scans ADD COLUMN IF NOT EXISTS visceral_fat numeric;

-- 2. Primary key becomes (date, profile, device) so an InBody and a
--    Wyze scan on the same day don't overwrite each other.
DO $$
DECLARE pk text;
BEGIN
  SELECT conname INTO pk FROM pg_constraint
   WHERE conrelid = 'inbody_scans'::regclass AND contype = 'p';
  IF pk IS NOT NULL THEN
    EXECUTE format('ALTER TABLE inbody_scans DROP CONSTRAINT %I', pk);
  END IF;
  ALTER TABLE inbody_scans ADD PRIMARY KEY (date, profile, device);
END $$;

-- 3. First Wyze scan (Dec 4 2026, 9:33 am).
INSERT INTO inbody_scans (date, profile, device, weight, smm, bfm, pbf, lbm, tbw, bmr, bmi, visceral_fat)
VALUES ('2026-12-04', 'samir', 'wyze', 82.0, 36.9, 17.4, 21.2, 64.6, 47.4, 1767, 25.6, 6)
ON CONFLICT (date, profile, device) DO UPDATE SET
  weight = EXCLUDED.weight, smm = EXCLUDED.smm, bfm = EXCLUDED.bfm, pbf = EXCLUDED.pbf,
  lbm = EXCLUDED.lbm, tbw = EXCLUDED.tbw, bmr = EXCLUDED.bmr, bmi = EXCLUDED.bmi,
  visceral_fat = EXCLUDED.visceral_fat;

NOTIFY pgrst, 'reload schema';
