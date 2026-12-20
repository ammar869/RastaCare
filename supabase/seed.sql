-- Sample seed data for RDRPS (Areas, Repair Teams, Demo User, and Sample Reports)

-- 1. Areas (matching mobile/lib/features/citizen/citizen_data.dart + extra zones)
INSERT INTO public.areas (name, zone_code, traffic_importance) VALUES
    ('F-6', 'F-6', 4),
    ('F-7', 'F-7', 4),
    ('G-10', 'G-10', 3),
    ('I-8', 'I-8', 4),
    ('Blue Area', 'BA-01', 5),
    ('Sector F-10', 'F-10', 4),
    ('Sector G-11', 'G-11', 3),
    ('MCS Campus Roads', 'MCS-01', 3),
    ('Saddar Main Bazaar', 'SDR-01', 5)
ON CONFLICT (name) DO NOTHING;

-- 2. Repair Teams
INSERT INTO public.repair_teams (team_name, specialization, is_active) VALUES
    ('Alpha Road Crew', 'Asphalt & Pothole Patching', TRUE),
    ('Bravo Drainage Unit', 'Flooding & Edge Stabilization', TRUE),
    ('Charlie Signage & Surface Team', 'Road Markings, Signage & Cracks', TRUE)
ON CONFLICT (team_name) DO NOTHING;

-- 3. Demo Reporter Profile & Sample Road Reports (idempotent)
DO $$
DECLARE
    v_user_id UUID := '00000000-0000-0000-0000-000000000001';
    v_f7 UUID;
    v_g10 UUID;
    v_i8 UUID;
    v_blue UUID;
    v_f6 UUID;
    v_alpha_team UUID;
    v_report_1 UUID;
BEGIN
    -- Create demo user in auth.users if not already present
    IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = v_user_id) THEN
        INSERT INTO auth.users (
            id, instance_id, aud, role, email, encrypted_password,
            email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
            created_at, updated_at
        ) VALUES (
            v_user_id,
            '00000000-0000-0000-0000-000000000000',
            'authenticated',
            'authenticated',
            'demo.citizen@rdrps.local',
            '$2a$10$demoPlaceholderHashNotForProductionLogin000000000000',
            NOW(),
            '{"provider":"email","providers":["email"],"role":"citizen"}'::jsonb,
            '{"full_name":"Haseeb Ahmad"}'::jsonb,
            NOW(),
            NOW()
        );
    END IF;

    INSERT INTO public.profiles (id, full_name, role, phone)
    VALUES (v_user_id, 'Haseeb Ahmad', 'citizen', '+92-300-0000000')
    ON CONFLICT (id) DO NOTHING;

    SELECT id INTO v_f7 FROM public.areas WHERE name = 'F-7' LIMIT 1;
    SELECT id INTO v_g10 FROM public.areas WHERE name = 'G-10' LIMIT 1;
    SELECT id INTO v_i8 FROM public.areas WHERE name = 'I-8' LIMIT 1;
    SELECT id INTO v_blue FROM public.areas WHERE name = 'Blue Area' LIMIT 1;
    SELECT id INTO v_f6 FROM public.areas WHERE name = 'F-6' LIMIT 1;
    SELECT id INTO v_alpha_team FROM public.repair_teams WHERE team_name = 'Alpha Road Crew' LIMIT 1;

    IF NOT EXISTS (SELECT 1 FROM public.road_reports WHERE report_code = 'RDR-2026-0148') THEN
        INSERT INTO public.road_reports (
            report_code, reporter_id, area_id, road_name, category,
            reporter_severity, verified_severity, safety_risk_level,
            priority_score, priority_level, status, location, description
        ) VALUES (
            'RDR-2026-0148', v_user_id, v_f7, 'Jinnah Super Market Road', 'pothole',
            'high', 'high', 4, 77.75, 'high', 'in_progress',
            ST_SetSRID(ST_MakePoint(73.0561, 33.7215), 4326)::geography,
            'A deep pothole in the left lane is causing vehicles to swerve near the bus stop.'
        ) RETURNING id INTO v_report_1;

        IF v_alpha_team IS NOT NULL AND v_report_1 IS NOT NULL THEN
            INSERT INTO public.repair_assignments (report_id, team_id, assigned_by, target_date, notes)
            VALUES (v_report_1, v_alpha_team, v_user_id, CURRENT_DATE + INTERVAL '3 days', 'Prioritize morning asphalt patch.');
        END IF;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.road_reports WHERE report_code = 'RDR-2026-0122') THEN
        INSERT INTO public.road_reports (
            report_code, reporter_id, area_id, road_name, category,
            reporter_severity, verified_severity, safety_risk_level,
            priority_score, priority_level, status, location, description
        ) VALUES (
            'RDR-2026-0122', v_user_id, v_g10, 'Khattak Road', 'crack',
            'medium', 'medium', 3, 55.50, 'medium', 'verified',
            ST_SetSRID(ST_MakePoint(73.0185, 33.6798), 4326)::geography,
            'Long cracks are spreading across one lane of the road.'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.road_reports WHERE report_code = 'RDR-2026-0091') THEN
        INSERT INTO public.road_reports (
            report_code, reporter_id, area_id, road_name, category,
            reporter_severity, verified_severity, safety_risk_level,
            priority_score, priority_level, status, location, description
        ) VALUES (
            'RDR-2026-0091', v_user_id, v_i8, 'Service Road East', 'broken_edge',
            'critical', 'critical', 5, 94.00, 'critical', 'completed',
            ST_SetSRID(ST_MakePoint(73.0748, 33.6684), 4326)::geography,
            'The cover is broken and sits below the road surface.'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.road_reports WHERE report_code = 'RDR-2026-0151') THEN
        INSERT INTO public.road_reports (
            report_code, reporter_id, area_id, road_name, category,
            reporter_severity, safety_risk_level,
            priority_score, priority_level, status, location, description
        ) VALUES (
            'RDR-2026-0151', v_user_id, v_blue, 'Jinnah Avenue', 'flooding',
            'high', 4, 83.75, 'critical', 'pending_review',
            ST_SetSRID(ST_MakePoint(73.0501, 33.7077), 4326)::geography,
            'Clogged storm drain causing water pooling along the curb.'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.road_reports WHERE report_code = 'RDR-2026-0152') THEN
        INSERT INTO public.road_reports (
            report_code, reporter_id, area_id, road_name, category,
            reporter_severity, verified_severity, safety_risk_level,
            priority_score, priority_level, status, location, description
        ) VALUES (
            'RDR-2026-0152', v_user_id, v_f6, 'Ataturk Avenue', 'signage',
            'low', 'low', 2, 45.25, 'medium', 'verified',
            ST_SetSRID(ST_MakePoint(73.0752, 33.7294), 4326)::geography,
            'School zone warning sign is bent and barely visible.'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.road_reports WHERE report_code = 'RDR-2026-0153') THEN
        INSERT INTO public.road_reports (
            report_code, reporter_id, area_id, road_name, category,
            reporter_severity, safety_risk_level,
            priority_score, priority_level, status, location, description
        ) VALUES (
            'RDR-2026-0153', v_user_id, v_g10, 'G-10 Markaz Road', 'broken_edge',
            'medium', 3, 55.50, 'medium', 'pending_review',
            ST_SetSRID(ST_MakePoint(73.0252, 33.6835), 4326)::geography,
            'Road edge crumbling beside the service lane turn.'
        );
    END IF;
END $$;
