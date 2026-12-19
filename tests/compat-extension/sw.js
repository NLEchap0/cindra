// Service worker for the Cindra compatibility smoke extension.
const ALARM_NAME = 'cindra-test';

chrome.runtime.onInstalled.addListener(async () => {
  const current = await chrome.storage.local.get(['installedAt', 'counter']);
  if (!current.installedAt) {
    await chrome.storage.local.set({ installedAt: Date.now(), counter: 0 });
  }
  await chrome.alarms.create(ALARM_NAME, { delayInMinutes: 0.5, periodInMinutes: 0.5 });
});

chrome.alarms.onAlarm.addListener(async (alarm) => {
  if (alarm.name !== ALARM_NAME) return;
  const current = await chrome.storage.local.get(['alarms']);
  await chrome.storage.local.set({ alarms: (current.alarms || 0) + 1 });
});

chrome.runtime.onMessage.addListener((message, sender, sendResponse) => {
  if (message && message.type === 'ping') {
    sendResponse({ ok: true, from: sender.tab ? 'content' : 'extension' });
    return true;
  }
  if (message && message.type === 'increment') {
    (async () => {
      const current = await chrome.storage.local.get(['counter']);
      const next = (current.counter || 0) + 1;
      await chrome.storage.local.set({ counter: next });
      sendResponse({ ok: true, counter: next });
    })();
    return true;
  }
  return false;
});
