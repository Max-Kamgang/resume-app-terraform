// Origin Access Control — secures S3 access so only CloudFront can fetch objects
// Uses SigV4 signing, which is required for private S3 buckets with OAC
resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.subdomain}.${var.domain_name}-oac"
  description                       = "OAC for ${var.subdomain}.${var.domain_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"   # Always sign requests to S3
  signing_protocol                  = "sigv4"    # AWS Signature Version 4
}

// CloudFront distribution — serves the static website globally via CDN
resource "aws_cloudfront_distribution" "site" {
  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html"              # Served when hitting the root URL
  aliases             = ["${var.subdomain}.${var.domain_name}"]  # Custom domain
  price_class         = "PriceClass_100"          # Edge locations in US, Canada and Europe only (cheapest)
  wait_for_deployment = false                     # Don't block Terraform — null_resource handles the wait

  //S3 bucket as the origin — uses regional domain to avoid redirect issues
  origin {
    domain_name              = aws_s3_bucket.site.bucket_regional_domain_name
    origin_id                = "s3-${aws_s3_bucket.site.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id  # Link OAC
  }


  default_cache_behavior {
    target_origin_id       = "s3-${aws_s3_bucket.site.id}"
    viewer_protocol_policy = "redirect-to-https"  # Force HTTPS, redirect HTTP
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true                 # Gzip/Brotli compression enabled
    cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"  # AWS managed: CachingOptimized
  }

  custom_error_response {
    error_code            = 403
    response_code         = 200
    response_page_path    = "/index.html"
  }
  custom_error_response {
    error_code            = 404
    response_code         = 200
    response_page_path    = "/index.html"
  }


  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  // Use the ACM certificate validated in acm.tf — enforces TLS 1.2 minimum
  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.site.certificate_arn
    ssl_support_method       = "sni-only"           # SNI is free, IP-based SSL costs extra
    minimum_protocol_version = "TLSv1.2_2021"       # Modern and secure TLS version
  }

  tags = {
    Name = "${var.subdomain}.${var.domain_name}"
  }
}

// Waits for CloudFront to reach "Deployed" status before creating dependent resources
// (Route53 records and S3 bucket policy)
// Uses AWS CLI polling every 10s instead of Terraform's native wait
// which fails when the local DNS drops during long deployments (~3-5 min)
resource "null_resource" "wait_cloudfront" {
  depends_on = [aws_cloudfront_distribution.site]

  provisioner "local-exec" {
    command = <<-EOT
      echo "Waiting for CloudFront deployment..."
      for i in $(seq 1 60); do
        STATUS=$(aws cloudfront get-distribution --id ${aws_cloudfront_distribution.site.id} --query "Distribution.Status" --output text 2>/dev/null)
        echo "CloudFront status: $STATUS (attempt $i/60)"
        if [ "$STATUS" = "Deployed" ]; then
          echo "CloudFront is Deployed!"
          exit 0
        fi
        sleep 10
      done
      # After 10 min, continue anyway — distribution is likely deployed but unreachable
      echo "CloudFront still not Deployed after 10 min, continuing anyway..."
      exit 0
    EOT
    interpreter = ["bash", "-c"]
  }
}