// Popup logic: renders storage state and increments the counter through the SW.
document.addEventListener('DOMContentLoaded', async () => {
  const status = document.getElementById('status');
  const render = async () => {
    const state = await chrome.storage.local.get(['counter', 'installedAt']);
    status.textContent =
      'counter=' + (state.counter || 0) + ' installed=' + (state.installedAt ? 'yes' : 'no');
  };
  document.getElementById('inc').addEventListener('click', async () => {
    const res = await chrome.runtime.sendMessage({ type: 'increment' });
    status.textContent = 'counter=' + res.counter + ' installed=yes';
  });
  await render();
});
