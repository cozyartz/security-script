#!/bin/bash

# Security Verification Script for andreacozart.me
# Checks if all security settings were applied correctly

set -e

ZONE_ID="61748bd6d793ecc0072431e2d875a10d"
ZONE_NAME="andreacozart.me"

# Get Cloudflare API token from environment
if [ -z "$CLOUDFLARE_API_TOKEN" ]; then
    echo "Please set CLOUDFLARE_API_TOKEN environment variable"
    exit 1
fi

echo "🔍 Verifying security configuration for $ZONE_NAME..."
echo "=================================================="

# Function to make API calls
api_call() {
    local endpoint=$1
    curl -s "https://api.cloudflare.com/client/v4$endpoint" \
        -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
        -H "Content-Type: application/json"
}

# Function to check setting
check_setting() {
    local setting_name=$1
    local expected_value=$2
    local display_name=$3
    
    local response=$(api_call "/zones/$ZONE_ID/settings/$setting_name")
    local current_value=$(echo "$response" | jq -r '.result.value // .result.enabled // "null"')
    
    if [ "$current_value" = "$expected_value" ]; then
        echo "✅ $display_name: $current_value"
        return 0
    else
        echo "❌ $display_name: Expected $expected_value, got $current_value"
        return 1
    fi
}

echo ""
echo "🔐 SSL/TLS Settings:"
echo "-------------------"
check_setting "ssl" "strict" "SSL/TLS Mode"
check_setting "always_use_https" "on" "Always Use HTTPS"
check_setting "automatic_https_rewrites" "on" "Automatic HTTPS Rewrites"
check_setting "tls_1_3" "on" "TLS 1.3"
check_setting "min_tls_version" "1.2" "Minimum TLS Version"

echo ""
echo "🛡️  Security Settings:"
echo "--------------------"
check_setting "browser_check" "on" "Browser Integrity Check"
check_setting "security_level" "high" "Security Level"

echo ""
echo "🔒 HSTS Configuration:"
echo "---------------------"
HSTS_RESPONSE=$(api_call "/zones/$ZONE_ID/settings/security_header")
HSTS_ENABLED=$(echo "$HSTS_RESPONSE" | jq -r '.result.value.enabled // false')
HSTS_MAX_AGE=$(echo "$HSTS_RESPONSE" | jq -r '.result.value.max_age // 0')
HSTS_INCLUDE_SUBDOMAINS=$(echo "$HSTS_RESPONSE" | jq -r '.result.value.include_subdomains // false')
HSTS_PRELOAD=$(echo "$HSTS_RESPONSE" | jq -r '.result.value.preload // false')

if [ "$HSTS_ENABLED" = "true" ]; then
    echo "✅ HSTS Enabled: true"
    echo "✅ HSTS Max Age: $HSTS_MAX_AGE seconds"
    echo "✅ Include Subdomains: $HSTS_INCLUDE_SUBDOMAINS"
    echo "✅ Preload: $HSTS_PRELOAD"
else
    echo "❌ HSTS Enabled: false"
fi

echo ""
echo "🛡️  WAF Configuration:"
echo "--------------------"
WAF_RESPONSE=$(api_call "/zones/$ZONE_ID/rulesets/phases/http_request_firewall_managed/entrypoint")
WAF_EXISTS=$(echo "$WAF_RESPONSE" | jq -r '.result.id // "null"')

if [ "$WAF_EXISTS" != "null" ]; then
    MANAGED_RULES=$(echo "$WAF_RESPONSE" | jq -r '.result.rules[] | select(.action == "execute" and .action_parameters.id == "efb7b8c949ac4650a09736fc376e9aee") | .description // "Found"')
    if [ -n "$MANAGED_RULES" ]; then
        echo "✅ WAF Managed Rules: Deployed"
    else
        echo "❌ WAF Managed Rules: Not found"
    fi
else
    echo "❌ WAF Configuration: Not found"
fi

echo ""
echo "🌐 Workers and Routes:"
echo "--------------------"
WORKERS_RESPONSE=$(api_call "/zones/$ZONE_ID/workers/routes")
SECURITY_WORKER=$(echo "$WORKERS_RESPONSE" | jq -r '.result[] | select(.pattern | contains("andreacozart.me")) | .script // "null"')

if [ "$SECURITY_WORKER" != "null" ] && [ "$SECURITY_WORKER" != "" ]; then
    echo "✅ Security Headers Worker: Deployed"
else
    echo "⚠️  Security Headers Worker: Not found (check if deployed via wrangler)"
fi

echo ""
echo "🌍 External Security Tests:"
echo "-------------------------"
echo "🔗 Test your security configuration at:"
echo "   • Security Headers: https://securityheaders.com/?q=https://$ZONE_NAME"
echo "   • SSL Labs: https://www.ssllabs.com/ssltest/analyze.html?d=$ZONE_NAME"
echo "   • Mozilla Observatory: https://observatory.mozilla.org/analyze/$ZONE_NAME"

echo ""
echo "📊 Quick HTTPS Test:"
echo "------------------"
if curl -s -I "https://$ZONE_NAME" | grep -q "HTTP/"; then
    echo "✅ HTTPS is working"
    
    # Check for basic security headers in response
    echo ""
    echo "🔍 Response Headers Check:"
    HEADERS=$(curl -s -I "https://$ZONE_NAME")
    
    if echo "$HEADERS" | grep -qi "strict-transport-security"; then
        echo "✅ HSTS header present"
    else
        echo "❌ HSTS header missing"
    fi
    
    if echo "$HEADERS" | grep -qi "x-frame-options"; then
        echo "✅ X-Frame-Options present"
    else
        echo "❌ X-Frame-Options missing"
    fi
    
    if echo "$HEADERS" | grep -qi "x-content-type-options"; then
        echo "✅ X-Content-Type-Options present"
    else
        echo "❌ X-Content-Type-Options missing"
    fi
else
    echo "❌ HTTPS test failed"
fi

echo ""
echo "🎯 Summary:"
echo "----------"
echo "Security configuration verification completed!"
echo "Check the results above for any ❌ items that need attention."
echo ""
