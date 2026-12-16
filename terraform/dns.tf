# fwbcloud.de is registered with Route 53 Domains in this account, which
# creates its hosted zone. The zone is looked up rather than managed here so
# that a destroy or refactor can never delete the zone the registration
# points at. Register the domain before this file is applied.

locals {
  fwbcloud_zone_name = "fwbcloud.de"
  fe2_fwbcloud_fqdn  = "alamos.${local.fwbcloud_zone_name}"
}

data "aws_route53_zone" "fwbcloud" {
  name         = local.fwbcloud_zone_name
  private_zone = false
}

# Separate certificate so the existing email-validated alamos.fw-binzen.de
# certificate is not replaced. DNS validation renews without anyone acting.
resource "aws_acm_certificate" "fe2_fwbcloud" {
  domain_name       = local.fe2_fwbcloud_fqdn
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = local.common_tags
}

resource "aws_route53_record" "fe2_fwbcloud_validation" {
  for_each = {
    for dvo in aws_acm_certificate.fe2_fwbcloud.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      type   = dvo.resource_record_type
      record = dvo.resource_record_value
    }
  }

  zone_id         = data.aws_route53_zone.fwbcloud.zone_id
  name            = each.value.name
  type            = each.value.type
  records         = [each.value.record]
  ttl             = 300
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "fe2_fwbcloud" {
  certificate_arn         = aws_acm_certificate.fe2_fwbcloud.arn
  validation_record_fqdns = [for r in aws_route53_record.fe2_fwbcloud_validation : r.fqdn]
}

# Served next to the default certificate; the ALB picks it by SNI.
resource "aws_lb_listener_certificate" "fe2_fwbcloud" {
  listener_arn    = aws_lb_listener.https.arn
  certificate_arn = aws_acm_certificate_validation.fe2_fwbcloud.certificate_arn
}

resource "aws_route53_record" "fe2_fwbcloud" {
  zone_id = data.aws_route53_zone.fwbcloud.zone_id
  name    = local.fe2_fwbcloud_fqdn
  type    = "A"

  alias {
    name                   = aws_lb.app.dns_name
    zone_id                = aws_lb.app.zone_id
    evaluate_target_health = true
  }
}

output "fwbcloud_name_servers" {
  value = data.aws_route53_zone.fwbcloud.name_servers
}
