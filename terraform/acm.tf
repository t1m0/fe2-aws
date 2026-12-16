resource "aws_acm_certificate" "app" {
  domain_name       = "alamos.fw-binzen.de"
  validation_method = "EMAIL"

  subject_alternative_names = [
    "alamos.fw-binzen.de",
  ]

  lifecycle {
    create_before_destroy = true
  }

  tags = local.common_tags
}

# No aws_acm_certificate_validation for this certificate: with EMAIL
# validation it can only wait for someone to approve the mail, and the
# certificate expired on 2026-12-06 without a renewal approval. Re-add it
# when the certificate is reissued (see fixes.md #8).
