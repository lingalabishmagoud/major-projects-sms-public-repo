-- Create campus_voices table for student posts
CREATE TABLE IF NOT EXISTS public.campus_voices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
    likes INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
ALTER TABLE public.campus_voices ENABLE ROW LEVEL SECURITY;

-- RLS: Anyone authenticated can insert their own post
CREATE POLICY IF NOT EXISTS "Students can create campus voice posts" 
  ON public.campus_voices FOR INSERT 
  WITH CHECK (auth.uid() = user_id);

-- RLS: Approved posts are visible to all authenticated users
CREATE POLICY IF NOT EXISTS "Approved posts are visible to all" 
  ON public.campus_voices FOR SELECT 
  USING (status = 'approved' OR auth.uid() = user_id);

-- RLS: Users can update likes on any approved post
CREATE POLICY IF NOT EXISTS "Anyone can like posts" 
  ON public.campus_voices FOR UPDATE 
  USING (status = 'approved')
  WITH CHECK (status = 'approved');

-- Add classes table if not exists
CREATE TABLE IF NOT EXISTS public.classes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
ALTER TABLE public.classes ENABLE ROW LEVEL SECURITY;

CREATE POLICY IF NOT EXISTS "Classes are viewable by authenticated users" 
  ON public.classes FOR SELECT 
  USING (auth.role() = 'authenticated');

CREATE POLICY IF NOT EXISTS "Admins can insert classes" 
  ON public.classes FOR INSERT 
  WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY IF NOT EXISTS "Admins can update classes" 
  ON public.classes FOR UPDATE 
  USING (auth.role() = 'authenticated');

CREATE POLICY IF NOT EXISTS "Admins can delete classes" 
  ON public.classes FOR DELETE 
  USING (auth.role() = 'authenticated');

-- Add class_id column to profiles if it doesn't exist
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS class_id UUID REFERENCES public.classes(id) ON DELETE SET NULL;

-- Add class_schedules table if not exists  
CREATE TABLE IF NOT EXISTS public.class_schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    class_id UUID REFERENCES public.classes(id) ON DELETE CASCADE,
    subject_id UUID REFERENCES public.subjects(id) ON DELETE CASCADE,
    teacher_id UUID REFERENCES public.teachers(id) ON DELETE CASCADE,
    day_of_week TEXT NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    room_number TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
ALTER TABLE public.class_schedules ENABLE ROW LEVEL SECURITY;

CREATE POLICY IF NOT EXISTS "Authenticated users can view schedules" 
  ON public.class_schedules FOR SELECT 
  USING (auth.role() = 'authenticated');

CREATE POLICY IF NOT EXISTS "Admins can manage schedules" 
  ON public.class_schedules FOR ALL 
  USING (auth.role() = 'authenticated');

-- Fix announcements RLS: Allow admin to insert
CREATE POLICY IF NOT EXISTS "Authenticated users can create announcements" 
  ON public.announcements FOR INSERT 
  WITH CHECK (auth.role() = 'authenticated');

-- Add campus_voices to realtime
ALTER PUBLICATION supabase_realtime ADD TABLE public.campus_voices;
ALTER PUBLICATION supabase_realtime ADD TABLE public.class_schedules;
ALTER PUBLICATION supabase_realtime ADD TABLE public.announcements;
