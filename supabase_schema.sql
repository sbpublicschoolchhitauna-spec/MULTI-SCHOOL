-- ============================================================================
-- Apna School — Full Relational Database Schema (Supabase PostgreSQL)
-- Covers EVERY module: Schools, School Settings, Classes, Sections, Students,
-- Teachers, Salary Payments, Exams, Subjects, Grade Rules, Marksheets,
-- Fee Accounts, Fee Payments, Admission Requests, Complaints, Notifications,
-- Notices, and Platform App Settings.
--
-- Run this complete script in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- Project URL: https://zwrxerznqlpmuljjwbvb.supabase.co
-- ============================================================================

-- Helper trigger function for updated_at
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- 1. SCHOOLS (Master directory + website SEO/APK config)
create table if not exists public.schools (
  id text primary key,
  owner_name text not null,
  school_name text not null,
  email text not null,
  username text not null unique,
  password text not null,
  mobile text not null,
  address text not null,
  status text not null default 'Pending Approval'
    check (status in ('Pending Approval', 'Approved', 'Rejected')),
  active boolean not null default false,
  monthly_subscription integer not null default 1500,
  registered_at text not null,
  approved_at text,
  theme_accent text not null default 'blue'
    check (theme_accent in ('blue', 'indigo', 'violet')),
  profile jsonb not null default '{}'::jsonb,
  website jsonb,
  updated_at timestamptz not null default now()
);

create index if not exists idx_schools_username on public.schools (lower(username));
create index if not exists idx_schools_status on public.schools (status);
create index if not exists idx_schools_active on public.schools (active);
create index if not exists idx_schools_website_slug
  on public.schools (lower(website->>'slug'))
  where website is not null;

-- 2. SCHOOL SETTINGS (Principal login, signature, logo, session label)
create table if not exists public.school_settings (
  school_id text primary key references public.schools(id) on delete cascade,
  school_name text not null default '',
  address text not null default '',
  mobile text not null default '',
  email text not null default '',
  logo_url text not null default '',
  principal_name text not null default '',
  principal_id text not null default '',
  principal_password text not null default '',
  principal_signature_url text not null default '',
  session_label text not null default 'Academic Session 2026–27',
  updated_at timestamptz not null default now()
);

-- 3. CLASSES
create table if not exists public.school_classes (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  name text not null,
  default_session_fee numeric not null default 0,
  primary key (school_id, id)
);

-- 4. SECTIONS
create table if not exists public.school_sections (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  class_id text not null,
  name text not null,
  class_teacher_id text,
  primary key (school_id, id)
);
create index if not exists idx_school_sections_class on public.school_sections (school_id, class_id);

-- 5. STUDENTS (with documents JSONB array)
create table if not exists public.students (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  roll_number text not null,
  name text not null,
  email text not null default '',
  class_id text not null default '',
  section_id text not null default '',
  father_name text not null default '',
  mother_name text not null default '',
  mobile text not null default '',
  address text not null default '',
  photo_url text not null default '',
  admission_date text not null default '',
  documents jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (school_id, id)
);
create index if not exists idx_students_school_roll on public.students (school_id, roll_number);
create index if not exists idx_students_school_class on public.students (school_id, class_id, section_id);

-- 6. TEACHERS
create table if not exists public.teachers (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  teacher_id text not null,
  name text not null,
  subject text not null default '',
  assigned_class_id text not null default '',
  assigned_section_id text not null default '',
  email text not null default '',
  mobile text not null default '',
  monthly_salary numeric not null default 0,
  photo_url text not null default '',
  joined_date text not null default '',
  updated_at timestamptz not null default now(),
  primary key (school_id, id)
);
create index if not exists idx_teachers_school_tid on public.teachers (school_id, teacher_id);

-- 7. TEACHER SALARY PAYMENTS
create table if not exists public.salary_payments (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  teacher_id text not null,
  month text not null,
  date text not null,
  amount numeric not null default 0,
  note text not null default '',
  primary key (school_id, id)
);
create index if not exists idx_salary_payments_teacher on public.salary_payments (school_id, teacher_id, month);

-- 8. EXAMS
create table if not exists public.exams (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  name text not null,
  academic_year text not null default '',
  date_label text not null default '',
  primary key (school_id, id)
);

-- 9. SUBJECT ASSIGNMENTS (per class)
create table if not exists public.subject_assignments (
  school_id text not null references public.schools(id) on delete cascade,
  class_id text not null,
  subjects jsonb not null default '[]'::jsonb,
  primary key (school_id, class_id)
);

-- 10. GRADE RULES
create table if not exists public.grade_rules (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  grade text not null,
  min_percent numeric not null default 0,
  max_percent numeric not null default 100,
  remark text not null default '',
  primary key (school_id, id)
);

-- 11. MARKSHEETS
create table if not exists public.marksheets (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  student_id text not null,
  exam_id text not null,
  class_id text not null default '',
  section_id text not null default '',
  marks jsonb not null default '{}'::jsonb,
  updated_at text not null default '',
  primary key (school_id, id)
);
create index if not exists idx_marksheets_student_exam on public.marksheets (school_id, student_id, exam_id);

-- 12. FEE ACCOUNTS (total session fee per student)
create table if not exists public.fee_accounts (
  school_id text not null references public.schools(id) on delete cascade,
  student_id text not null,
  total_session_fee numeric not null default 0,
  updated_at timestamptz not null default now(),
  primary key (school_id, student_id)
);

-- 13. FEE PAYMENTS (installments & receipts)
create table if not exists public.fee_payments (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  student_id text not null,
  date text not null,
  amount numeric not null default 0,
  mode text not null default 'Cash',
  receipt_no text not null default '',
  note text not null default '',
  primary key (school_id, id)
);
create index if not exists idx_fee_payments_student on public.fee_payments (school_id, student_id);

-- 14. ADMISSION REQUESTS (from public school website)
create table if not exists public.admission_requests (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  student_name text not null,
  class_id text not null default '',
  section_id text not null default '',
  father_name text not null default '',
  mother_name text not null default '',
  mobile text not null default '',
  email text not null default '',
  address text not null default '',
  previous_school text not null default '',
  submitted_at text not null default '',
  status text not null default 'Pending'
    check (status in ('Pending', 'Approved', 'Rejected')),
  assigned_roll_number text,
  primary key (school_id, id)
);

-- 15. STUDENT COMPLAINTS
create table if not exists public.complaints (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  student_id text not null,
  roll_number text not null default '',
  student_name text not null default '',
  class_id text not null default '',
  class_name text not null default '',
  section_id text not null default '',
  section_name text not null default '',
  class_teacher_id text,
  class_teacher_name text not null default 'Unassigned',
  category text not null default 'Other',
  subject text not null default '',
  message text not null default '',
  submitted_by text not null default '',
  submitted_at text not null default '',
  status text not null default 'Open'
    check (status in ('Open', 'In Review', 'Resolved')),
  primary key (school_id, id)
);

-- 16. NOTIFICATIONS (Admin & Class Teacher alerts)
create table if not exists public.notifications (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  type text not null default 'system'
    check (type in ('admission', 'complaint', 'system')),
  title text not null default '',
  message text not null default '',
  target_role text not null default 'admin'
    check (target_role in ('admin', 'teacher', 'both')),
  target_teacher_id text,
  target_teacher_name text,
  related_id text,
  created_at text not null default '',
  read boolean not null default false,
  primary key (school_id, id)
);

-- 17. NOTICES (Admin & Principal announcements for apps)
create table if not exists public.notices (
  school_id text not null references public.schools(id) on delete cascade,
  id text not null,
  title text not null default '',
  message text not null default '',
  audience text not null default 'all'
    check (audience in ('all', 'students', 'teachers')),
  created_by_role text not null default 'admin'
    check (created_by_role in ('admin', 'principal')),
  created_by_name text not null default '',
  created_at text not null default '',
  primary key (school_id, id)
);

-- 18. PLATFORM APP SETTINGS (e.g. Windows .exe download URL)
create table if not exists public.app_settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- Updated_at Triggers
drop trigger if exists trg_schools_updated_at on public.schools;
create trigger trg_schools_updated_at before update on public.schools
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_school_settings_updated_at on public.school_settings;
create trigger trg_school_settings_updated_at before update on public.school_settings
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_students_updated_at on public.students;
create trigger trg_students_updated_at before update on public.students
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_teachers_updated_at on public.teachers;
create trigger trg_teachers_updated_at before update on public.teachers
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_fee_accounts_updated_at on public.fee_accounts;
create trigger trg_fee_accounts_updated_at before update on public.fee_accounts
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_app_settings_updated_at on public.app_settings;
create trigger trg_app_settings_updated_at before update on public.app_settings
  for each row execute function public.handle_updated_at();

-- Enable Row Level Security + Open Browser Policies
-- NOTE: Move authentication to Supabase Auth / Edge Functions and tighten
-- policies with auth.uid() before storing sensitive real student PII in production.
do $$
declare
  tbl text;
  all_tables text[] := array[
    'schools', 'school_settings', 'school_classes', 'school_sections',
    'students', 'teachers', 'salary_payments', 'exams',
    'subject_assignments', 'grade_rules', 'marksheets',
    'fee_accounts', 'fee_payments', 'admission_requests',
    'complaints', 'notifications', 'notices', 'app_settings'
  ];
begin
  foreach tbl in array all_tables loop
    execute format('alter table public.%I enable row level security;', tbl);
    execute format('drop policy if exists "Allow anon read %1$s" on public.%1$s;', tbl);
    execute format('drop policy if exists "Allow anon write %1$s" on public.%1$s;', tbl);
    execute format('drop policy if exists "Allow anon update %1$s" on public.%1$s;', tbl);
    execute format('drop policy if exists "Allow anon delete %1$s" on public.%1$s;', tbl);
    execute format('create policy "Allow anon read %1$s" on public.%1$s for select using (true);', tbl);
    execute format('create policy "Allow anon write %1$s" on public.%1$s for insert with check (true);', tbl);
    execute format('create policy "Allow anon update %1$s" on public.%1$s for update using (true) with check (true);', tbl);
    execute format('create policy "Allow anon delete %1$s" on public.%1$s for delete using (true);', tbl);

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = tbl
    ) then
      execute format('alter publication supabase_realtime add table public.%I;', tbl);
    end if;
  end loop;
end $$;
