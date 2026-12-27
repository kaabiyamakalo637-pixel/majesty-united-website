// Cloudflare Pages Function: approximate visitor country/region only.
// Returns the labels Cloudflare already derives for the request
// (request.cf). The IP address is never read, returned or stored.
export function onRequest(context) {
  const cf = context.request.cf || {};
  const body = {
    country: cf.country || "Unknown",
    region: cf.region || "Unknown",
  };
  return new Response(JSON.stringify(body), {
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
    },
  });
}
