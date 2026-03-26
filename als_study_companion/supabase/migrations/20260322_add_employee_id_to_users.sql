-- Migration: add employee_id column to public.users
--
-- Context: teacher registrations were incorrectly writing the employee ID into
-- the student_id_number column. This migration:
--   1. Adds a dedicated employee_id column.
--   2. Back-fills it from student_id_number for existing teacher rows.
--   3. Clears student_id_number for those rows so the columns no longer overlap.
--
-- Run order: after 20260311_fix_schema_and_policies.sql

-- Step 1: Add the new column (idempotent — safe to re-run)
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS employee_id TEXT;

-- Step 2: Back-fill from the misused column for existing teacher records.
-- Only copies rows where student_id_number looks like an employee ID
-- (i.e. the user is a teacher and employee_id is not yet set).
UPDATE public.users
SET
  employee_id      = student_id_number,
  student_id_number = NULL,
  updated_at        = NOW()
WHERE
  role             = 'teacher'
  AND student_id_number IS NOT NULL
  AND employee_id IS NULL;

-- Step 3: Add a comment so future developers know what each column is for.
COMMENT ON COLUMN public.users.student_id_number IS
  'Learner reference number — populated for students only.';

COMMENT ON COLUMN public.users.employee_id IS
  'DepEd employee ID — populated for teachers only.';
