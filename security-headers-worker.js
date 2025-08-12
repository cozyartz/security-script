/**
 * Universal Security Headers Worker
 * Adds comprehensive security headers and enforces HTTPS for any domain
 */

export default {
  async fetch(request) {
    // Security headers configuration
    const SECURITY_HEADERS = {
      'Strict-Transport-Security': 'max-age=31536000; includeSubDomains; preload',
      'X-Frame-Options': 'DENY',
      'X-Content-Type-Options': 'nosniff',
      'X-XSS-Protection': '0',
      'Referrer-Policy': 'strict-origin-when-cross-origin',
      'Permissions-Policy': 'camera=(), microphone=(), geolocation=(), payment=(), usb=(), interest-cohort=()',
      'Content-Security-Policy': "default-src 'self'; script-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net https://unpkg.com; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; img-src 'self' data: https:; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none';",
      'Cross-Origin-Embedder-Policy': 'require-corp',
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Resource-Policy': 'same-origin'
    };

    // Headers to remove for security
    const HEADERS_TO_REMOVE = [
      'Server',
      'X-Powered-By',
      'X-AspNet-Version',
      'X-AspNetMvc-Version',
      'X-Generator'
    ];

    // Get the response from origin
    const response = await fetch(request);
    
    // Create new response with security headers
    const newResponse = new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers: response.headers
    });

    // Add security headers
    Object.entries(SECURITY_HEADERS).forEach(([key, value]) => {
      newResponse.headers.set(key, value);
    });

    // Remove insecure headers
    HEADERS_TO_REMOVE.forEach(header => {
      newResponse.headers.delete(header);
    });

    // Ensure HTTPS redirect (this should be handled by Cloudflare settings too)
    const url = new URL(request.url);
    if (url.protocol !== 'https:' && request.headers.get('x-forwarded-proto') !== 'https') {
      return Response.redirect(`https://${url.host}${url.pathname}${url.search}`, 301);
    }

    return newResponse;
  }
};
