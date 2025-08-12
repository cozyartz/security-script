#!/bin/bash

# Quick Security Verification for andreacozart.me
# Run with: export CLOUDFLARE_API_TOKEN=your_token && ./quick-verify.sh

ZONE_ID="61748bd6d793ecc0072431e2d875a10d"

if [ -z "$CLOUDFLARE_API_TOKEN" ]; then
    echo "❌ Set your API token first: export CLOUDFLARE_API_TOKEN=your_token"
    exit 1
fi

echo "🔍 Checking andreacozart.me security configuration..."

# Check key settings
api_get() {
    curl -s "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/$1" \
        -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" | jq -r '.result.value // .result.enabled // "error"'
}

echo ""
echo "SSL/TLS Settings:"
echo "• SSL Mode: $(api_get ssl)"
echo "• Always HTTPS: $(api_get always_use_https)"
echo "• TLS 1.3: $(api_get tls_1_3)"
echo "• Min TLS: $(api_get min_tls_version)"

echo ""
echo "Security Settings:"
echo "• Browser Check: $(api_get browser_check)"
echo "• Security Level: $(api_get security_level)"

echo ""
echo "HSTS Status:"
HSTS=$(curl -s "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/settings/security_header" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN")
echo "• HSTS Enabled: $(echo "$HSTS" | jq -r '.result.value.enabled // false')"
echo "• Max Age: $(echo "$HSTS" | jq -r '.result.value.max_age // 0') seconds"

echo ""
echo "WAF Status:"
WAF=$(curl -s "https://api.cloudflare.com/client/v4/zones/$ZONE_ID/rulesets/phases/http_request_firewall_managed/entrypoint" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN")
if echo "$WAF" | jq -e '.result.rules[] | select(.action == "execute")' > /dev/null 2>&1; then
    echo "• WAF Managed Rules: ✅ Deployed"
else
    echo "• WAF Managed Rules: ❌ Not found"
fi

echo ""
echo "🌐 Test your security:"
echo "https://securityheaders.com/?q=https://andreacozart.me"
echo "https://www.ssllabs.com/ssltest/analyze.html?d=andreacozart.me"
