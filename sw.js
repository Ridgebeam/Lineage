self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('fetch', (event) => {
  // Lets all Supabase and web requests pass straight through to the network
});
