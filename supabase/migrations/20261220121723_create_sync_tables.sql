/*
# Create cloud-sync tables for the طاعة (TAA'A) mobile app

1. Plain-English explanation
   The app stores each user's data locally on the device and mirrors it to the
   cloud so it can be restored on a new device. This migration creates one
   cloud table per data category, where each row holds a single user's JSON
   payload for that category.

2. New tables (all share the same shape)
   - `profiles`, `bookmarks`, `reading_progress`, `favorite_verses`,
     `favorite_hadiths`, `favorite_surahs`, `user_preferences`,
     `adhkar_progress`, `khatma_progress`, `personal_notes`, `hifz_progress`,
     `playlists`, `daily_activity`, `notifications`
   - `user_id` (uuid): the signed-in owner of the data, defaults to the
     current authenticated user.
   - `payload` (jsonb): the actual data (bookmarks list, preferences, ...).
   - `updated_at` (timestamptz): last write time, refreshed automatically.
   - Primary key on `user_id` so each user has exactly one row per table.

3. Security
   - Row Level Security enabled on every table.
   - Grants: SELECT, INSERT, UPDATE, DELETE for `authenticated` only.
   - Policies: authenticated users may only see and change their own rows
     (auth.uid() = user_id). Anonymous visitors get nothing.
   - No table is exposed to anonymous users.

4. Notes
   - Matches the web app's sync contract:
     upsert { user_id, payload, updated_at } and select payload by user_id.
*/

CREATE TABLE IF NOT EXISTS profiles (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bookmarks (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS reading_progress (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS favorite_verses (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS favorite_hadiths (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS favorite_surahs (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS user_preferences (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS adhkar_progress (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS khatma_progress (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS personal_notes (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS hifz_progress (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS playlists (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS daily_activity (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS notifications (
  user_id uuid PRIMARY KEY NOT NULL DEFAULT auth.uid(),
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Keep updated_at fresh on every write.
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DO $$ 
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'profiles','bookmarks','reading_progress','favorite_verses',
    'favorite_hadiths','favorite_surahs','user_preferences',
    'adhkar_progress','khatma_progress','personal_notes','hifz_progress',
    'playlists','daily_activity','notifications'
  ] 
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS set_updated_at_%s ON public.%I', t, t);
    EXECUTE format(
      'CREATE TRIGGER set_updated_at_%s BEFORE UPDATE ON public.%I
       FOR EACH ROW EXECUTE FUNCTION public.set_updated_at()', t, t);

    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE tablename = t AND policyname = 'Users can read own data'
    ) THEN
      EXECUTE format(
        'CREATE POLICY "Users can read own data" ON public.%I FOR SELECT
         TO authenticated USING (auth.uid() = user_id)', t);
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE tablename = t AND policyname = 'Users can insert own data'
    ) THEN
      EXECUTE format(
        'CREATE POLICY "Users can insert own data" ON public.%I FOR INSERT
         TO authenticated WITH CHECK (auth.uid() = user_id)', t);
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE tablename = t AND policyname = 'Users can update own data'
    ) THEN
      EXECUTE format(
        'CREATE POLICY "Users can update own data" ON public.%I FOR UPDATE
         TO authenticated USING (auth.uid() = user_id)
         WITH CHECK (auth.uid() = user_id)', t);
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE tablename = t AND policyname = 'Users can delete own data'
    ) THEN
      EXECUTE format(
        'CREATE POLICY "Users can delete own data" ON public.%I FOR DELETE
         TO authenticated USING (auth.uid() = user_id)', t);
    END IF;

    EXECUTE format(
      'GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated', t);
  END LOOP;
END $$;
