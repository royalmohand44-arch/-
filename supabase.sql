-- MR1 طاعة | TAA'A — Supabase Schema (RLS Enabled)
-- نفّذ هذا الملف في مشروع Supabase جديد عبر SQL Editor.
-- ملاحظة: في حال وجود جدول profiles ببنية مختلفة مسبقاً، استخدم schema مخصصاً أو راجع الجداول الموجودة قبل التنفيذ.

do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles',
    'bookmarks',
    'reading_progress',
    'favorite_verses',
    'favorite_hadiths',
    'favorite_surahs',
    'user_preferences',
    'adhkar_progress',
    'khatma_progress',
    'personal_notes',
    'hifz_progress',
    'playlists',
    'daily_activity',
    'notifications'
  ] loop
    execute format(
      'create table if not exists public.%I (
        user_id uuid primary key references auth.users(id) on delete cascade,
        payload jsonb not null default ''{}''::jsonb,
        updated_at timestamptz not null default now()
      )',
      t
    );
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('drop policy if exists own_data on public.%I', t);
    execute format(
      'create policy own_data on public.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))',
      t
    );
  end loop;
end $$;
