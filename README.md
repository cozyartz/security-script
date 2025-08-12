# Cloudflare Security Script

Comprehensive security configuration script for Cloudflare-protected websites. Automatically applies industry-standard security settings to protect your domains.

## 🔒 What It Does

This script applies the following security configurations:

- **SSL/TLS**: Full (strict) mode with TLS 1.3
- **HTTPS Enforcement**: Always Use HTTPS + automatic rewrites
- **HSTS**: HTTP Strict Transport Security (1 year, includeSubDomains, preload)
- **WAF**: Cloudflare Managed Ruleset deployment
- **Security Headers**: Browser Integrity Check, high security level
- **Protocol Security**: Minimum TLS 1.2

## 🚀 Quick Start

### Prerequisites

1. **Cloudflare Account** with domains
2. **Global API Key** from [Cloudflare Dashboard](https://dash.cloudflare.com/profile/api-tokens)
3. **jq** installed (`brew install jq`)

### Setup

```bash
# Clone the repository
git clone https://github.com/cozyartz/security-script.git
cd security-script

# Set your Cloudflare credentials
export CLOUDFLARE_EMAIL=your@email.com
export CLOUDFLARE_API_KEY=your_global_api_key

# Make scripts executable
chmod +x *.sh
```

### Apply Security to Any Domain

```bash
# Apply comprehensive security settings
./universal-security-fix.sh yourdomain.com

# Verify the configuration
./universal-verify.sh yourdomain.com
```

## 📁 Files

- **`universal-security-fix.sh`** - Main script to apply security settings
- **`universal-verify.sh`** - Verification script to check current settings
- **`security-headers-worker.js`** - Cloudflare Worker for additional security headers
- **`wrangler.toml`** - Worker configuration (update with your domain)

## 🛡️ Security Features Applied

### SSL/TLS Configuration
- **Encryption Mode**: Full (strict)
- **Always Use HTTPS**: Forces HTTP to HTTPS redirects
- **TLS Version**: 1.3 enabled, minimum 1.2 required
- **Automatic HTTPS Rewrites**: Prevents mixed content errors

### Security Headers (via Worker)
- **HSTS**: `max-age=31536000; includeSubDomains; preload`
- **X-Frame-Options**: `DENY` (prevents clickjacking)
- **X-Content-Type-Options**: `nosniff`
- **Content-Security-Policy**: Restrictive CSP
- **Referrer-Policy**: `strict-origin-when-cross-origin`
- **Permissions-Policy**: Disables unnecessary browser features

### Web Application Firewall
- **Cloudflare Managed Ruleset**: Protection against OWASP Top 10
- **Security Level**: High
- **Browser Integrity Check**: Enabled

## 🔧 Advanced Usage

### Deploy Security Headers Worker

```bash
# Update wrangler.toml with your domain
# Then deploy the worker
npx wrangler deploy
```

### Batch Process Multiple Domains

```bash
# Create a domains list
echo "domain1.com" > domains.txt
echo "domain2.com" >> domains.txt

# Apply to all domains
while read domain; do
  ./universal-security-fix.sh "$domain"
done < domains.txt
```

## ✅ Verification

After running the script, test your security at:

- **Security Headers**: https://securityheaders.com/?q=https://yourdomain.com
- **SSL Labs**: https://www.ssllabs.com/ssltest/analyze.html?d=yourdomain.com
- **Mozilla Observatory**: https://observatory.mozilla.org/analyze/yourdomain.com

Expected results:
- **SSL Labs**: A+ rating
- **Security Headers**: A or A+ rating
- **Mozilla Observatory**: A+ rating

## 🚨 Important Notes

### Origin Server Requirements

- Your origin server **must support HTTPS** for Full (strict) mode
- If you don't have an SSL certificate on your origin:
  - Use Cloudflare's [Origin CA certificates](https://developers.cloudflare.com/ssl/origin-configuration/origin-ca/)
  - Or change the script to use `"full"` instead of `"strict"`

### HSTS Considerations

- **HSTS is permanent**: Once enabled with `preload`, browsers will cache this for the max-age period
- **Subdomain impact**: `includeSubDomains` affects all subdomains
- **Before disabling**: You must wait for the max-age period or browsers may become inaccessible

## 🛠️ Troubleshooting

### Common Issues

**502 Bad Gateway after applying:**
- Check if your origin supports HTTPS
- Consider using `"full"` instead of `"strict"` SSL mode

**API Authentication Errors:**
- Verify your Global API Key is correct
- Ensure your email matches your Cloudflare account

**Zone Not Found:**
- Domain must be added to your Cloudflare account
- DNS must be pointing to Cloudflare (orange cloud)

### Debug Mode

```bash
# Run with verbose output
bash -x ./universal-security-fix.sh yourdomain.com
```

## 📄 License

MIT License - feel free to modify and use for your projects.

## 🤝 Contributing

Issues and pull requests welcome! Help make the web more secure.

---

**⚠️ Disclaimer**: Test thoroughly before applying to production domains. These settings implement strict security measures that may affect functionality if your origin server isn't properly configured.
