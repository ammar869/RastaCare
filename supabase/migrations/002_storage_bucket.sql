-- Create private road-media bucket (2 MB limit, image/jpeg, image/webp, image/png)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'road-media',
    'road-media',
    false,
    2097152,
    ARRAY['image/jpeg', 'image/webp', 'image/png']
)
ON CONFLICT (id) DO UPDATE SET
    public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Allow authenticated users to upload & read objects in road-media via signed URLs / user JWT
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'road_media_authenticated_insert'
    ) THEN
        CREATE POLICY road_media_authenticated_insert ON storage.objects
            FOR INSERT TO authenticated
            WITH CHECK (bucket_id = 'road-media');
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'road_media_authenticated_select'
    ) THEN
        CREATE POLICY road_media_authenticated_select ON storage.objects
            FOR SELECT TO authenticated
            USING (bucket_id = 'road-media');
    END IF;
END $$;
