-- RDRPS Security, RLS Recursion Fix, Dynamic Report Code, and Triggers

-- 1. Helper function to read the current user's role without triggering RLS recursion
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT role FROM public.profiles WHERE id = auth.uid() LIMIT 1;
$$;

-- 2. Fix infinite recursion on public.profiles SELECT policy
DROP POLICY IF EXISTS "profiles_read_own_or_staff" ON public.profiles;
CREATE POLICY "profiles_read_own_or_staff" ON public.profiles
    FOR SELECT TO authenticated
    USING (
        id = auth.uid()
        OR public.current_user_role() IN ('admin', 'supervisor')
    );

-- 3. Auto-create public.profiles row on Supabase Auth signup (always defaults to 'citizen')
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    INSERT INTO public.profiles (id, full_name, role)
    VALUES (
        NEW.id,
        COALESCE(NULLIF(TRIM(NEW.raw_user_meta_data ->> 'full_name'), ''), NEW.email, 'User'),
        'citizen'
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

-- 4. Automatic updated_at trigger for road_reports and road_segments
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_road_reports_updated_at ON public.road_reports;
CREATE TRIGGER trg_road_reports_updated_at
    BEFORE UPDATE ON public.road_reports
    FOR EACH ROW
    EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_road_segments_updated_at ON public.road_segments;
CREATE TRIGGER trg_road_segments_updated_at
    BEFORE UPDATE ON public.road_segments
    FOR EACH ROW
    EXECUTE FUNCTION public.set_updated_at();

-- 5. Replace hardcoded 'RDR-2026-' default with dynamic current year
ALTER TABLE public.road_reports
    ALTER COLUMN report_code
    SET DEFAULT (
        'RDR-' || EXTRACT(YEAR FROM NOW())::INT::TEXT || '-' || LPAD(nextval('public.report_code_seq')::TEXT, 4, '0')
    );
