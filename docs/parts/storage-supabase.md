# Part 5: Image Storage — Supabase Storage

## 1. Responsibilities
Supabase Storage stores all binary image evidence for road defects, inspections, and completed repairs while keeping the PostgreSQL database lightweight and fast.

Key responsibilities:
- Isolate raw defect evidence from verified repair proofs using clear bucket/folder conventions.
- Enforce strict upload size, MIME type, and authentication checks via signed URLs.
- Strip or sanitize unnecessary EXIF metadata while preserving upload integrity.

## 2. Bucket Layout & Path Conventions

| Bucket Name | Visibility | Purpose | Max File Size | Allowed MIME Types |
| :--- | :--- | :--- | :--- | :--- |
| `road-media` | Private (Signed URLs) | All report, inspection, and repair proof photos | 2 MB | `image/jpeg`, `image/webp`, `image/png` |

### Folder Structure inside `road-media`
```text
road-media/
├── reports/
│   └── {year}/{month}/{report_id}/{uuid}.jpg
├── work-orders/
│   └── {work_order_id}/after/{uuid}.jpg
└── inspections/
    └── {road_segment_id}/{uuid}.jpg
```

Why private bucket + signed URLs?
- Prevents public scraping of citizen-uploaded images that might accidentally contain license plates or bystanders.
- Allows the TypeScript backend to verify who is uploading/viewing and enforce file quotas.

## 3. Upload & Download Workflow

### 3.1 Upload Pipeline (Client -> Backend -> Storage)
1. **Client Compression (Flutter)**:
   - Resize image so the longest edge is `<= 1600px`.
   - Compress to JPEG (`quality: 80`), targeting `250 KB – 800 KB`.
   - Extract GPS coordinates from device location (and fallback EXIF if user picks from gallery) before stripping sensitive camera metadata.
2. **Signed URL Request**:
   - Flutter calls `POST /api/v1/uploads/sign` with `{ purpose: "report", mimeType: "image/jpeg", sizeBytes: 420000 }`.
   - TypeScript validates MIME type and size (`<= 2 MB`), generates a deterministic object path, and calls `supabase.storage.from('road-media').createSignedUploadUrl(path)`.
3. **Direct Binary Upload**:
   - Flutter uploads the binary directly to the signed URL via `PUT`, bypassing the TypeScript server so Node.js memory/bandwidth is never saturated by image payloads.
4. **Metadata Commit**:
   - Flutter submits `POST /api/v1/reports` referencing the verified `storage_path`.

### 3.2 Retrieval Pipeline
- When fetching report or work-order details, the TypeScript backend generates short-lived signed read URLs (`expiresIn: 3600` seconds) or batch-signs paths using `createSignedUrls(paths, 3600)`.
- Optionally apply Supabase Image Transformations (`width: 400, quality: 75`) for map preview thumbnails and full resolution on detail tap.

## 4. Storage Security Policies & Lifecycle
- **Storage RLS**: Direct anonymous uploads are disabled. Clients upload strictly via backend-issued signed upload tokens.
- **Orphan Cleanup**: A scheduled weekly job in the TypeScript backend checks `road-media` objects older than 24 hours that have no matching row in `report_photos` and deletes them.
- **Retention**: Closed `resolved` report photos can be archived or downscaled after 12 months based on municipal compliance rules.
