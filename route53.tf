// Look up the existing Route53 hosted zone for the root domain (must already exist in AWS)
data "aws_route53_zone" "main" {
  name         = var.domain_name
  private_zone = false
}

// DNS A record (IPv4) — alias pointing to the CloudFront distribution
// Waits for CloudFront to be fully deployed before being created
resource "aws_route53_record" "site_a" {
  depends_on = [null_resource.wait_cloudfront]

  zone_id = data.aws_route53_zone.main.zone_id
  name    = "${var.subdomain}.${var.domain_name}"
  type    = "A"

  // Alias record instead of a standard A record — no TTL needed, AWS manages it
  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }
}

// DNS AAAA record (IPv6) — same alias pointing to the CloudFront distribution
//Required for full IPv6 support alongside the A record
resource "aws_route53_record" "site_aaaa" {
  depends_on = [null_resource.wait_cloudfront]

  zone_id = data.aws_route53_zone.main.zone_id
  name    = "${var.subdomain}.${var.domain_name}"
  type    = "AAAA"

  // Alias record for IPv6 — mirrors the A record but for AAAA resolution
  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }
}