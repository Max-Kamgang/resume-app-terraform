# Public URL of the website
output "site_url" {
  description = "Public URL of the website"
  value       = "https://${var.subdomain}.${var.domain_name}"
}

# CloudFront domain name — useful for debugging or DNS verification
output "cloudfront_domain" {
  description = "CloudFront distribution domain name (useful for debugging)"
  value       = aws_cloudfront_distribution.site.domain_name
}

# CloudFront distribution ID — useful for cache invalidation
output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.site.id
}

# S3 bucket name hosting the static files
output "s3_bucket_name" {
  description = "Name of the S3 bucket hosting the static website files"
  value       = aws_s3_bucket.site.id
}

# ACM certificate ARN — useful for reference or auditing
output "acm_certificate_arn" {
  description = "ARN of the ACM certificate used by CloudFront"
  value       = aws_acm_certificate.site.arn
}