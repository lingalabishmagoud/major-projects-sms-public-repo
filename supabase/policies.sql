-- Helper function to get the current user's role
CREATE OR REPLACE FUNCTION auth_user_role() RETURNS text AS $$
  SELECT role::text FROM public.profiles WHERE id = auth.uid();
$$ LANGUAGE sql SECURITY DEFINER;

-- Helper to check if user is admin
CREATE OR REPLACE FUNCTION auth_is_admin() RETURNS boolean AS $$
  SELECT (auth_user_role() = 'admin');
$$ LANGUAGE sql SECURITY DEFINER;

-- Helper to check if user is teacher
CREATE OR REPLACE FUNCTION auth_is_teacher() RETURNS boolean AS $$
  SELECT (auth_user_role() = 'teacher');
$$ LANGUAGE sql SECURITY DEFINER;

-- 1. Departments & Subjects (Read All, Write Admin)
CREATE POLICY "Public read departments" ON public.departments FOR SELECT USING (true);
CREATE POLICY "Admin write departments" ON public.departments FOR ALL USING (auth_is_admin());

CREATE POLICY "Public read subjects" ON public.subjects FOR SELECT USING (true);
CREATE POLICY "Admin write subjects" ON public.subjects FOR ALL USING (auth_is_admin());

-- 2. Students & Teachers (Read All, Write Admin)
CREATE POLICY "Public read students" ON public.students FOR SELECT USING (true);
CREATE POLICY "Admin write students" ON public.students FOR ALL USING (auth_is_admin());
-- Allow users to read their own student record specifically (redundant with public read but good for secure setups)
-- For now, public read is fine for directories.

CREATE POLICY "Public read teachers" ON public.teachers FOR SELECT USING (true);
CREATE POLICY "Admin write teachers" ON public.teachers FOR ALL USING (auth_is_admin());

-- 3. Enrollment & Classes
CREATE POLICY "Read enrollments" ON public.enrollments FOR SELECT USING (true); -- Simplified
CREATE POLICY "Admin write enrollments" ON public.enrollments FOR ALL USING (auth_is_admin());

CREATE POLICY "Read teacher_subjects" ON public.teacher_subjects FOR SELECT USING (true);
CREATE POLICY "Admin write teacher_subjects" ON public.teacher_subjects FOR ALL USING (auth_is_admin());

-- 4. Attendance
-- Students see their own
CREATE POLICY "Student view own attendance" ON public.attendance FOR SELECT
USING (
  student_id IN (SELECT id FROM public.students WHERE profile_id = auth.uid())
);
-- Teachers see attendance for subjects they teach
CREATE POLICY "Teacher view class attendance" ON public.attendance FOR SELECT
USING (
  subject_id IN (
    SELECT subject_id FROM public.teacher_subjects 
    WHERE teacher_id IN (SELECT id FROM public.teachers WHERE profile_id = auth.uid())
  )
);
-- Teachers mark attendance
CREATE POLICY "Teacher mark attendance" ON public.attendance FOR INSERT
WITH CHECK (
  subject_id IN (
    SELECT subject_id FROM public.teacher_subjects 
    WHERE teacher_id IN (SELECT id FROM public.teachers WHERE profile_id = auth.uid())
  )
);
-- Admins do all
CREATE POLICY "Admin manage attendance" ON public.attendance FOR ALL USING (auth_is_admin());


-- 5. Grades
-- Students view own
CREATE POLICY "Student view own grades" ON public.grades FOR SELECT
USING (
  student_id IN (SELECT id FROM public.students WHERE profile_id = auth.uid())
);
-- Teachers view/add grades for their subjects
CREATE POLICY "Teacher manage grades" ON public.grades FOR ALL
USING (
  subject_id IN (
    SELECT subject_id FROM public.teacher_subjects 
    WHERE teacher_id IN (SELECT id FROM public.teachers WHERE profile_id = auth.uid())
  )
);

-- 6. Announcements
-- Everyone reads (already existed, but redefining is safe if dropped first)
DROP POLICY IF EXISTS "Everyone can read announcements" ON public.announcements;
CREATE POLICY "Everyone read announcements" ON public.announcements FOR SELECT USING (true);
-- Admins/Teachers create
CREATE POLICY "Staff create announcements" ON public.announcements FOR INSERT
WITH CHECK (auth_is_admin() OR auth_is_teacher());
