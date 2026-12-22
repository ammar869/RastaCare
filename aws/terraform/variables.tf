variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "eu-north-1"
}

variable "environment_name" {
  description = "Deployment environment name"
  type        = string
  default     = "prod"
}

variable "cors_origin" {
  description = "Allowed CORS origin for API Gateway and S3"
  type        = string
  default     = "*"
}

variable "database_url" {
  description = "PostgreSQL connection string"
  type        = string
  default     = ""
  sensitive   = true
}

variable "supabase_url" {
  description = "Supabase project URL"
  type        = string
}

variable "supabase_anon_key" {
  description = "Supabase anonymous key"
  type        = string
  sensitive   = true
}

variable "supabase_service_role_key" {
  description = "Supabase service role key"
  type        = string
  default     = ""
  sensitive   = true
}

variable "supabase_jwt_secret" {
  description = "Supabase JWT secret"
  type        = string
  default     = ""
  sensitive   = true
}
