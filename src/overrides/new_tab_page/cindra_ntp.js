// Cindra Lava new tab page behaviour. No innerHTML (Trusted Types safe);
// strings follow the system language (Italian and English).
(function () {
  'use strict';

  var STRINGS = {
    it: {
      title: 'Nuova scheda',
      tagline: 'Calmo, veloce, tuo.',
      searchLabel: 'Cerca',
      searchPlaceholder: 'Cerca con Google',
      tilesLabel: 'Collegamenti rapidi',
      footer: 'Cindra'
    },
    en: {
      title: 'New tab',
      tagline: 'Calm, fast, yours.',
      searchLabel: 'Search',
      searchPlaceholder: 'Search with Google',
      tilesLabel: 'Quick links',
      footer: 'Cindra'
    }
  };

  var isItalian = (navigator.language || 'en').toLowerCase().indexOf('it') === 0;
  var lang = isItalian ? 'it' : 'en';
  var t = STRINGS[lang];

  document.documentElement.lang = lang;
  document.title = t.title;

  var textNodes = document.querySelectorAll('[data-i18n]');
  for (var i = 0; i < textNodes.length; i++) {
    var key = textNodes[i].getAttribute('data-i18n');
    if (t[key]) { textNodes[i].textContent = t[key]; }
  }

  var placeholders = document.querySelectorAll('[data-i18n-placeholder]');
  for (var j = 0; j < placeholders.length; j++) {
    var pkey = placeholders[j].getAttribute('data-i18n-placeholder');
    if (t[pkey]) { placeholders[j].setAttribute('placeholder', t[pkey]); }
  }

  var ariaNodes = document.querySelectorAll('[data-i18n-aria]');
  for (var k = 0; k < ariaNodes.length; k++) {
    var akey = ariaNodes[k].getAttribute('data-i18n-aria');
    if (t[akey]) { ariaNodes[k].setAttribute('aria-label', t[akey]); }
  }

  var input = document.getElementById('q');
  function isEditable(el) {
    if (!el) { return false; }
    var tag = el.tagName;
    return tag === 'INPUT' || tag === 'TEXTAREA' || el.isContentEditable;
  }

  document.addEventListener('keydown', function (event) {
    if (event.key === '/' && !isEditable(event.target)) {
      event.preventDefault();
      if (input) { input.focus(); input.select(); }
    } else if (event.key === 'Escape' && document.activeElement === input) {
      input.value = '';
    }
  });

  var clock = document.getElementById('clock');
  function updateClock() {
    if (!clock) { return; }
    try {
      var formatter = new Intl.DateTimeFormat(isItalian ? 'it-IT' : 'en-GB', {
        hour: '2-digit', minute: '2-digit'
      });
      clock.textContent = formatter.format(new Date());
    } catch (e) {
      clock.textContent = '';
    }
  }
  updateClock();
  setInterval(updateClock, 30000);
})();
