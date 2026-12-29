resource "random_string" "tunnel_secret" {
  length  = 32
  special = true
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "tunnel" {
  for_each = { for k, v in var.tunnels : v.tunnel_name => v }

  account_id = var.account_id
  name       = each.value.tunnel_name
  secret     = base64encode(random_string.tunnel_secret.result)
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "config" {
  for_each = { for k, v in var.tunnels : v.tunnel_name => v }

  account_id = var.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.tunnel[each.value.tunnel_name].id

  config {
    ingress_rule {
      hostname = each.value.ingress_rule.hostname
      path     = each.value.ingress_rule.path
      service  = each.value.ingress_rule.service
    }

    dynamic "ingress_rule" {
      for_each = each.value.extra_routes
      content {
        hostname = ingress_rule.value.hostname
        path     = ingress_rule.value.path
        service  = ingress_rule.value.service
      }
    }

    ingress_rule {
      service = "http_status:404"
    }
  }
}

resource "cloudflare_record" "record" {
  for_each = { for k, v in var.tunnels : v.tunnel_name => v }

  zone_id = each.value.zone_id
  name    = each.value.dns_record_name
  content = "${cloudflare_zero_trust_tunnel_cloudflared.tunnel[each.value.tunnel_name].id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}

resource "cloudflare_record" "extra_record" {
  for_each = {
    for item in flatten([
      for t in var.tunnels : [
        for r in t.extra_routes : {
          key             = "${t.tunnel_name}-${r.dns_record_name}"
          tunnel_name     = t.tunnel_name
          zone_id         = t.zone_id
          dns_record_name = r.dns_record_name
        }
      ]
    ]) : item.key => item
  }

  zone_id = each.value.zone_id
  name    = each.value.dns_record_name
  content = "${cloudflare_zero_trust_tunnel_cloudflared.tunnel[each.value.tunnel_name].id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}
