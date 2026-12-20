# RaastaCare – AWS Deployment Guide ($0 Free-Tier Architecture)

## Architecture Overview
- **Backend**: TypeScript Fastify API on **AWS Lambda** (`nodejs22.x`, `arm64`) + **Amazon API Gateway (HTTP API)**
- **Image Storage**: Private **Amazon S3** bucket using presigned `PUT`/`GET` URLs (2 MB max, `jpeg`/`webp`/`png` only)
- **Database & Auth**: Existing **Supabase PostgreSQL + PostGIS + Auth + RLS** (unchanged)
- **Frontend**: **Flutter Web** hosted on **AWS Amplify Hosting** (or S3 + CloudFront) with HTTPS
- **Monitoring & Cost Control**: **Amazon CloudWatch** (7-day log retention) + **AWS Budgets** ($1/month alert)

## Prerequisites
1. Install [AWS CLI](https://aws.amazon.com/cli/) and [AWS SAM CLI](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html).
2. Configure credentials: `aws configure` (recommended region: `ap-south-1` or `us-east-1`).

## Step 1: Build & Deploy Backend (Lambda + API Gateway + Private S3)
```powershell
cd backend
npm install
npm run build
cd ../aws
sam deploy --guided
```
During `sam deploy --guided`, provide your Supabase `DatabaseUrl`, `SupabaseUrl`, `SupabaseAnonKey`, `SupabaseServiceRoleKey`, and `SupabaseJwtSecret`.
Note the `ApiEndpoint` output (e.g. `https://abc123.execute-api.ap-south-1.amazonaws.com`).

## Step 2: Build & Deploy Flutter Web
Build the production Flutter Web bundle pointing to your AWS API Gateway URL:
```powershell
cd mobile
flutter build web --release `
  --dart-define=API_BASE_URL=https://<YOUR-API-ID>.execute-api.<REGION>.amazonaws.com/api/v1 `
  --dart-define=SUPABASE_URL=https://vnttgnfytohsisgdognx.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<YOUR_SUPABASE_ANON_KEY>
```
Deploy `mobile/build/web/` to **AWS Amplify Hosting** (drag-and-drop or GitHub CI/CD) or an **S3 + CloudFront** distribution for automatic HTTPS.

## Step 3: Lock Down CORS
Once you have your production HTTPS frontend URL, redeploy SAM with `CorsOrigin=https://<your-frontend-domain>` so only your website can call the API and upload to S3.
