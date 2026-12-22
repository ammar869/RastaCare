terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}

# ---------------------------------------------------------------------------
# 1. Private S3 Bucket for Road Damage Images
# ---------------------------------------------------------------------------
resource "aws_s3_bucket" "road_media" {
  bucket_prefix = "raastacare-media-${var.environment_name}-"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "road_media" {
  bucket = aws_s3_bucket.road_media.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "road_media" {
  bucket                  = aws_s3_bucket.road_media.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_cors_configuration" "road_media" {
  bucket = aws_s3_bucket.road_media.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["PUT", "GET", "HEAD"]
    allowed_origins = [var.cors_origin]
    max_age_seconds = 3600
  }
}

# ---------------------------------------------------------------------------
# 2. CloudWatch Log Group (7-day retention)
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "api_logs" {
  name              = "/aws/lambda/raastacare-api-${var.environment_name}"
  retention_in_days = 7
}

# ---------------------------------------------------------------------------
# 3. IAM Role & Policies for Lambda
# ---------------------------------------------------------------------------
resource "aws_iam_role" "lambda_exec" {
  name = "raastacare-lambda-role-${var.environment_name}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "lambda_s3_access" {
  name = "raastacare-lambda-s3-${var.environment_name}"
  role = aws_iam_role.lambda_exec.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.road_media.arn}/*"
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# 4. Lambda Deployment Package & Function
# ---------------------------------------------------------------------------
resource "aws_lambda_function" "raastacare_api" {
  function_name    = "raastacare-api-${var.environment_name}"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "dist/lambda.handler"
  runtime          = "nodejs22.x"
  architectures    = ["arm64"]
  memory_size      = 256
  timeout          = 15
  filename         = "${path.module}/.terraform/raastacare-api.zip"
  source_code_hash = filebase64sha256("${path.module}/.terraform/raastacare-api.zip")

  environment {
    variables = {
      NODE_ENV                  = "production"
      LOG_LEVEL                 = "info"
      CORS_ORIGIN               = var.cors_origin
      DATABASE_URL              = var.database_url
      SUPABASE_URL              = var.supabase_url
      SUPABASE_ANON_KEY         = var.supabase_anon_key
      SUPABASE_SERVICE_ROLE_KEY = var.supabase_service_role_key
      SUPABASE_JWT_SECRET       = var.supabase_jwt_secret
      S3_BUCKET_NAME            = aws_s3_bucket.road_media.bucket
      SIGNED_URL_EXPIRES_IN     = "3600"
      DUPLICATE_RADIUS_METERS   = "25"
    }
  }

  depends_on = [aws_cloudwatch_log_group.api_logs]
}

# ---------------------------------------------------------------------------
# 5. HTTP API Gateway (v2)
# ---------------------------------------------------------------------------
resource "aws_apigatewayv2_api" "http_api" {
  name          = "raastacare-api-${var.environment_name}"
  protocol_type = "HTTP"

  cors_configuration {
    allow_origins = [var.cors_origin]
    allow_methods = ["GET", "POST", "PATCH", "PUT", "DELETE", "OPTIONS"]
    allow_headers = ["Authorization", "Content-Type"]
  }
}

resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id                 = aws_apigatewayv2_api.http_api.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.raastacare_api.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "proxy_route" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "ANY /{proxy+}"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_lambda_permission" "api_gw" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.raastacare_api.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}

# ---------------------------------------------------------------------------
# 6. AWS Budgets Zero-Spend Alert ($1 threshold)
# ---------------------------------------------------------------------------
resource "aws_budgets_budget" "zero_spend" {
  name         = "raastacare-zero-spend-${var.environment_name}"
  budget_type  = "COST"
  limit_amount = "1"
  limit_unit   = "USD"
  time_unit    = "MONTHLY"
}

# ---------------------------------------------------------------------------
# 7. Private S3 Bucket & CloudFront Distribution for Flutter Web Hosting
# ---------------------------------------------------------------------------
resource "aws_s3_bucket" "web_hosting" {
  bucket_prefix = "raastacare-web-${var.environment_name}-"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "web_hosting" {
  bucket = aws_s3_bucket.web_hosting.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "web_hosting" {
  bucket                  = aws_s3_bucket.web_hosting.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_cloudfront_origin_access_control" "web_oac" {
  name                              = "raastacare-web-oac-${var.environment_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "web_distribution" {
  enabled             = true
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  origin {
    domain_name              = aws_s3_bucket.web_hosting.bucket_regional_domain_name
    origin_id                = "S3WebOrigin"
    origin_access_control_id = aws_cloudfront_origin_access_control.web_oac.id
  }

  default_cache_behavior {
    target_origin_id       = "S3WebOrigin"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

resource "aws_s3_bucket_policy" "web_hosting_policy" {
  bucket = aws_s3_bucket.web_hosting.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipalReadOnly"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.web_hosting.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.web_distribution.arn
          }
        }
      }
    ]
  })
}
