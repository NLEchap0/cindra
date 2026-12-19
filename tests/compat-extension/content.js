// Content script for the Cindra compatibility smoke extension.
(() => {
  const marker = document.createElement('div');
  marker.id = 'cindra-ext-marker';
  marker.textContent = 'content-script-ok';
  document.documentElement.appendChild(marker);
  window.postMessage({ source: 'cindra-compat', type: 'content-ready' }, '*');
  chrome.runtime.sendMessage({ type: 'ping' })
    .then((res) => window.postMessage({ source: 'cindra-compat', type: 'ping-result', res }, '*'))
    .catch(() => {});
})();
