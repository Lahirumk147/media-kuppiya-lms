-- Media Kuppiya LMS — initial Supabase schema
-- Run in Supabase SQL Editor after creating a project.
create extension if not exists pgcrypto;

create type public.app_role as enum ('student','admin');
create type public.payment_status as enum ('pending','paid','rejected','failed');
create type public.enrollment_status as enum ('pending','active','rejected','expired');
create type public.content_kind as enum ('video','zoom','pdf','quiz');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null,
  nic text not null unique,
  district text not null,
  role public.app_role not null default 'student',
  account_active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint nic_format check (length(nic) between 10 and 12)
);
create table public.batches (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text unique not null,
  description text not null default '',
  monthly_fee_lkr numeric(10,2) not null default 0 check(monthly_fee_lkr>=0),
  thumbnail_url text,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.enrollments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  batch_id uuid not null references public.batches(id) on delete cascade,
  status public.enrollment_status not null default 'pending',
  approved_by uuid references public.profiles(id),
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  unique(student_id,batch_id)
);
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id),
  batch_id uuid not null references public.batches(id),
  amount_lkr numeric(10,2) not null check(amount_lkr>0),
  method text not null check(method in ('bank','payhere')),
  status public.payment_status not null default 'pending',
  bank_slip_path text,
  gateway_order_id text unique,
  gateway_reference text,
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.course_content (
  id uuid primary key default gen_random_uuid(),
  batch_id uuid not null references public.batches(id) on delete cascade,
  kind public.content_kind not null,
  title text not null,
  description text not null default '',
  resource_url text,
  scheduled_at timestamptz,
  sort_order integer not null default 0,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.quizzes (
  id uuid primary key default gen_random_uuid(),
  content_id uuid not null references public.course_content(id) on delete cascade,
  pass_mark integer not null default 0
);
create table public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  question text not null,
  options jsonb not null check(jsonb_typeof(options)='array' and jsonb_array_length(options)=4),
  explanation text not null default '',
  sort_order integer not null default 0
);
create table public.quiz_answer_keys (
  question_id uuid primary key references public.quiz_questions(id) on delete cascade,
  correct_option smallint not null check(correct_option between 0 and 3)
);
create table public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id),
  student_id uuid not null references public.profiles(id),
  score integer not null,
  total integer not null,
  answers jsonb not null default '{}',
  created_at timestamptz not null default now()
);
create table public.notices (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  published_at timestamptz,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  rating smallint not null check(rating between 1 and 5),
  body text not null,
  is_approved boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.faqs (
  id uuid primary key default gen_random_uuid(),
  question text not null,
  answer text not null,
  sort_order integer not null default 0,
  is_published boolean not null default true
);
create table public.site_settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create table public.device_sessions (
  student_id uuid primary key references public.profiles(id) on delete cascade,
  session_hash text not null,
  last_seen_at timestamptz not null default now(),
  reset_by uuid references public.profiles(id)
);

-- Create profile records at signup. Metadata keys are written by register page.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles(id,full_name,phone,nic,district)
  values(new.id, coalesce(new.raw_user_meta_data->>'full_name','Student'), coalesce(new.raw_user_meta_data->>'phone',''), upper(coalesce(new.raw_user_meta_data->>'nic','PENDING-'||substr(new.id::text,1,8))), coalesce(new.raw_user_meta_data->>'district','Not set'));
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$
  select exists(select 1 from public.profiles where id=auth.uid() and role='admin' and account_active=true);
$$;

alter table public.profiles enable row level security;
alter table public.batches enable row level security;
alter table public.enrollments enable row level security;
alter table public.payments enable row level security;
alter table public.course_content enable row level security;
alter table public.quizzes enable row level security;
alter table public.quiz_questions enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.quiz_answer_keys enable row level security;
alter table public.notices enable row level security;
alter table public.reviews enable row level security;
alter table public.faqs enable row level security;
alter table public.site_settings enable row level security;
alter table public.device_sessions enable row level security;

create policy "profile self or admin read" on public.profiles for select using(id=auth.uid() or public.is_admin());
-- No client-side profile UPDATE policy: students must not be able to alter role, NIC or verification fields.
create policy "published batches public" on public.batches for select using(is_published or public.is_admin());
create policy "admin manages batches" on public.batches for all using(public.is_admin()) with check(public.is_admin());
create policy "student sees own enrollments" on public.enrollments for select using(student_id=auth.uid() or public.is_admin());
create policy "student creates own enrollment" on public.enrollments for insert with check(student_id=auth.uid() and status='pending');
create policy "admin manages enrollments" on public.enrollments for all using(public.is_admin()) with check(public.is_admin());
create policy "student sees own payments" on public.payments for select using(student_id=auth.uid() or public.is_admin());
create policy "student submits own bank payment" on public.payments for insert with check(student_id=auth.uid() and status='pending');
create policy "admin manages payments" on public.payments for all using(public.is_admin()) with check(public.is_admin());
create policy "enrolled students see course content" on public.course_content for select using(is_published and (public.is_admin() or exists(select 1 from public.enrollments e where e.batch_id=course_content.batch_id and e.student_id=auth.uid() and e.status='active')));
create policy "admin manages course content" on public.course_content for all using(public.is_admin()) with check(public.is_admin());
create policy "published quizzes visible to enrolled" on public.quizzes for select using(public.is_admin() or exists(select 1 from public.course_content c join public.enrollments e on e.batch_id=c.batch_id where c.id=quizzes.content_id and c.is_published and e.student_id=auth.uid() and e.status='active'));
create policy "admin manages quizzes" on public.quizzes for all using(public.is_admin()) with check(public.is_admin());
create policy "questions visible to enrolled" on public.quiz_questions for select using(public.is_admin() or exists(select 1 from public.quizzes q join public.course_content c on c.id=q.content_id join public.enrollments e on e.batch_id=c.batch_id where q.id=quiz_questions.quiz_id and e.student_id=auth.uid() and e.status='active'));
create policy "admin manages questions" on public.quiz_questions for all using(public.is_admin()) with check(public.is_admin());
create policy "only admins can read answer keys" on public.quiz_answer_keys for select using(public.is_admin());
create policy "only admins manage answer keys" on public.quiz_answer_keys for all using(public.is_admin()) with check(public.is_admin());
create policy "student sees own attempts" on public.quiz_attempts for select using(student_id=auth.uid() or public.is_admin());
create policy "student submits own attempts" on public.quiz_attempts for insert with check(student_id=auth.uid());
create policy "admin sees all attempts" on public.quiz_attempts for all using(public.is_admin()) with check(public.is_admin());
create policy "published notices public" on public.notices for select using(is_published or public.is_admin());
create policy "admin manages notices" on public.notices for all using(public.is_admin()) with check(public.is_admin());
create policy "approved reviews public" on public.reviews for select using(is_approved or student_id=auth.uid() or public.is_admin());
create policy "student submits review" on public.reviews for insert with check(student_id=auth.uid() and is_approved=false);
create policy "admin manages reviews" on public.reviews for all using(public.is_admin()) with check(public.is_admin());
create policy "published faqs public" on public.faqs for select using(is_published or public.is_admin());
create policy "admin manages faqs" on public.faqs for all using(public.is_admin()) with check(public.is_admin());
create policy "site settings public read" on public.site_settings for select using(true);
create policy "admin manages site settings" on public.site_settings for all using(public.is_admin()) with check(public.is_admin());
create policy "student sees own device session" on public.device_sessions for select using(student_id=auth.uid() or public.is_admin());
create policy "admin manages device sessions" on public.device_sessions for all using(public.is_admin()) with check(public.is_admin());

insert into public.batches(title,slug,description,monthly_fee_lkr,is_published) values
('2027 A/L Theory Class','2027-theory','Complete Sinhala-medium theory programme.',1200,true),
('2027 A/L Revision Class','2027-revision','Exam-focused revision and structured notes.',1200,true),
('Paper Class','paper-class','MCQ and essay paper practice.',800,true)
on conflict(slug) do nothing;
