// ============================================================
// MAJESTY DIGITAL SHOP — MODEM PAY CONFIG (EDIT ONLY THIS FILE)
// ============================================================
// 1) Omar: paste your PUBLIC key below. Public key only (pk_test_ / pk_live_).
//    NEVER paste the secret key (sk_...) here or anywhere in the website.
// 2) Test first with pk_test_, then switch MODE to "live" + pk_live_
//    only after Modem Pay KYC is approved.
// Docs verified 28 Dec 2026: https://docs.modempay.com/documentation/quickstart
// Test HTML Checkout endpoint (from docs): https://test.checkout.modempay.com/api/pay
// The docs do NOT state a different live endpoint — they say replace test
// keys with live keys. Confirm the live form endpoint in your Modem Pay
// dashboard / with Modem Pay support before switching MODE to "live".
window.MAJESTY_SHOP_CONFIG = {
  MODE: "manual-wave-live", // manual Wave LIVE; Modem Pay later after TIN/KYC.
  PUBLIC_KEY: "pk_test_REPLACE_WITH_OMAR_PUBLIC_KEY",
  TEST_ENDPOINT: "https://test.checkout.modempay.com/api/pay",
  LIVE_ENDPOINT: "", // TODO: confirm in Modem Pay dashboard before go-live. Do not guess.
  SHOP_URL: "https://majestyunitedfa.com/shop/",
  RETURN_URL: "https://majestyunitedfa.com/shop/success.html",
  CANCEL_URL: "https://majestyunitedfa.com/shop/cancel.html",
  WHATSAPP: "491781273801", // Omar, receives WhatsApp proof
  WAVE_NUMBER: "833588503", // Coach Jallow Wave (Gambia)
  WAVE_DISPLAY: "+220 833 588503",
  PROMO_CODE: "MATCHSTARTER", // Buy any Match Detail Book, free Academy Starter Pack
  PROMO_EXPIRY: "2027-01-02T00:00:00Z" // Offer ends 1 January 2027 (end of day, Gambia)
};
