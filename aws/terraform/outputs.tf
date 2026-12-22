output "api_endpoint" {
  description = "API Gateway HTTP API Base URL (append /api/v1 for Flutter API_BASE_URL)"
  value       = aws_apigatewayv2_api.http_api.api_endpoint
}

output "media_bucket_name" {
  description = "Private S3 Bucket for road damage images"
  value       = aws_s3_bucket.road_media.bucket
}

output "web_bucket_name" {
  description = "Private S3 Bucket for Flutter Web static files"
  value       = aws_s3_bucket.web_hosting.bucket
}

output "web_distribution_url" {
  description = "Public HTTPS CloudFront URL for Flutter Web"
  value       = "https://${aws_cloudfront_distribution.web_distribution.domain_name}"
}
