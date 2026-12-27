// Rising Talents League service worker — match push notifications only.
// No page/API caching here: RTL data must always load fresh from the network.
self.addEventListener('install', event => {
  event.waitUntil(self.skipWaiting());
});

self.addEventListener('activate', event => {
  event.waitUntil(self.clients.claim());
});

function rtlNotificationUrl(value) {
  try {
    const url = new URL(value || './', self.registration.scope);
    // Only ever open pages on this site.
    return url.origin === self.location.origin ? url.href : self.registration.scope;
  } catch (error) {
    return self.registration.scope;
  }
}

self.addEventListener('push', event => {
  let payload = {};
  try {
    payload = event.data ? event.data.json() : {};
  } catch (error) {
    payload = { body: event.data ? event.data.text() : '' };
  }
  const title = payload.title || 'Rising Talents League';
  const options = {
    body: payload.body || 'New RTL match update. Tap to open.',
    icon: new URL('rtl-crest.webp', self.registration.scope).href,
    badge: new URL('rtl-crest.webp', self.registration.scope).href,
    tag: payload.tag || 'rtl-match-update',
    renotify: true,
    vibrate: [120, 60, 120],
    data: { url: rtlNotificationUrl(payload.url) }
  };
  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener('notificationclick', event => {
  event.notification.close();
  const target = rtlNotificationUrl(event.notification.data && event.notification.data.url);
  event.waitUntil((async () => {
    const windows = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const client of windows) {
      if (client.url.startsWith(self.registration.scope) && 'focus' in client) {
        if ('navigate' in client && client.url !== target) {
          try { await client.navigate(target); } catch (error) { /* keep current page */ }
        }
        return client.focus();
      }
    }
    return self.clients.openWindow(target);
  })());
});

// If the browser rotates the push subscription, re-subscribe with the same key.
// The page re-saves the subscription the next time notifications are checked.
self.addEventListener('pushsubscriptionchange', event => {
  const key = event.oldSubscription && event.oldSubscription.options
    ? event.oldSubscription.options.applicationServerKey
    : null;
  if (!key) return;
  event.waitUntil(
    self.registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key })
      .catch(() => undefined)
  );
});
