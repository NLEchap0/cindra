param([string]$Version = '1')

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$optDir = Join-Path $root 'docs\ui-exploration\options'
$contentDir = Join-Path $root '.superpowers\brainstorm\1876-1797488286\content'
$out = Join-Path $contentDir "torneo-20-v$Version.html"

$names = [ordered]@{
  '01-aurora'     = 'Aurora'
  '02-notte'      = 'Notte'
  '03-carta'      = 'Carta'
  '04-terminale'  = 'Terminale'
  '05-vetro'      = 'Vetro'
  '06-bauhaus'    = 'Bauhaus'
  '07-svizzera'   = 'Svizzera'
  '08-zen'        = 'Zen'
  '09-neon-tokyo' = 'Neon Tokyo'
  '10-erbario'    = 'Erbario'
  '11-industriale'= 'Industriale'
  '12-riva'       = 'Riva'
  '13-cobalto'    = 'Cobalto'
  '14-sabbia'     = 'Sabbia'
  '15-olografico' = 'Olografico'
  '16-quotidiano' = 'Quotidiano'
  '17-kiwi'       = 'Kiwi'
  '18-lava'       = 'Lava'
  '19-azzurro'    = 'Azzurro'
  '20-mono'       = 'Mono'
}

$top = @'
<style>
.tn { font-family: 'Segoe UI', system-ui, -apple-system, sans-serif; color: #1d1d1f; }
.tn * { box-sizing: border-box; }
.tn-top { position: sticky; top: 0; z-index: 50; background: rgba(255,255,255,.94); -webkit-backdrop-filter: blur(10px); backdrop-filter: blur(10px); border-bottom: 1px solid #e5e5e7; padding: 14px 20px 12px; }
.tn-h1 { font-size: 22px; font-weight: 700; letter-spacing: -0.02em; margin: 0; }
.tn-sub { color: #6e6e73; font-size: 13.5px; margin-top: 3px; }
.tn-progress { margin-top: 10px; font-family: ui-monospace, Consolas, monospace; font-size: 12px; color: #0071e3; }
.tn-chips { display: flex; flex-wrap: wrap; gap: 5px; margin-top: 8px; }
.tn-chip { font-size: 11px; padding: 2px 8px; border: 1px solid #d1d1d6; border-radius: 999px; color: #1d1d1f; background: #fff; }
.tn-chip.tn-out { color: #b0b0b5; text-decoration: line-through; border-color: #ececee; background: #fafafa; }
.tn-stage { padding: 22px 20px 10px; max-width: 920px; margin: 0 auto; }
.tn-match { display: flex; flex-direction: column; gap: 14px; }
.tn-contender { border: 2px solid #e5e5e7; border-radius: 14px; overflow: hidden; cursor: pointer; background: #fff; transition: border-color .15s ease, box-shadow .15s ease; }
.tn-contender:hover { border-color: #0071e3; box-shadow: 0 0 0 4px rgba(0,113,227,.10); }
.tn-contender.tn-chosen { border-color: #34c759; box-shadow: 0 0 0 4px rgba(52,199,89,.16); }
.tn-bar { display: flex; align-items: center; padding: 9px 16px; background: #fafafa; border-bottom: 1px solid #e5e5e7; font-size: 13.5px; }
.tn-name { font-weight: 600; }
.tn-choose { margin-left: auto; color: #0071e3; font-size: 12.5px; }
.tn-body { padding: 0; }
.tn-vs { align-self: center; font-size: 11px; letter-spacing: .14em; text-transform: uppercase; color: #86868b; }
.tn-controls { max-width: 920px; margin: 8px auto 30px; padding: 0 20px; display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.tn-controls button { font-size: 13px; padding: 8px 14px; border-radius: 8px; border: 1px solid #d1d1d6; background: #fff; cursor: pointer; color: #1d1d1f; }
.tn-controls button:hover { border-color: #0071e3; color: #0071e3; }
.tn-note { color: #86868b; font-size: 12px; }
.tn-winner { padding: 20px; max-width: 920px; margin: 0 auto; }
.tn-winner h2 { font-size: 26px; margin: 6px 0 4px; letter-spacing: -0.02em; }
.tn-winner h2 span { color: #0071e3; }
.tn-winner p { color: #6e6e73; margin: 0 0 16px; }
</style>

<div class="tn">
  <div class="tn-top">
    <h1 class="tn-h1">Cindra &middot; torneo degli stili</h1>
    <div class="tn-sub">Due direzioni alla volta: clicca quella che preferisci e l'altra esce. Da 20 a 1. Le scelte restano salvate in questo browser.</div>
    <div class="tn-progress" id="tnProgress"></div>
    <div class="tn-chips" id="tnChips"></div>
  </div>

  <div class="tn-stage" id="tnStage">
    <div class="tn-match" id="tnMatch"></div>
  </div>

  <div class="tn-winner" id="tnWinner" hidden>
    <h2>Il tuo stile: <span id="tnWinnerName"></span></h2>
    <p>Questo &egrave; il vincitore del torneo. Se vuoi, ricomincia o annulla l'ultima scelta.</p>
    <div id="tnWinnerBody"></div>
  </div>

  <div class="tn-controls">
    <button id="tnUndo" type="button">&larr; Annulla ultima scelta</button>
    <button id="tnReset" type="button">Ricomincia da capo</button>
    <span class="tn-note">puoi cliccare ovunque sul mockup per sceglierlo</span>
  </div>
</div>

'@

$tpl = ''
foreach ($k in $names.Keys) {
  $f = Join-Path $optDir ($k + '.html')
  $frag = [System.IO.File]::ReadAllText($f)
  $tpl += "<template data-slug=""$k"">`n$frag`n</template>`n"
}

$slugsJs = ($names.Keys | ForEach-Object { "'" + $_ + "'" }) -join ', '
$namesJs = ($names.Keys | ForEach-Object { "'" + $_ + "': '" + $names[$_] + "'" }) -join ', '

$js = @'
<script>
(function () {
  var KEY = 'cindra-tournament-v1';
  var SLUGS = __SLUGS__;
  var NAMES = __NAMES__;

  var tpls = {};
  Array.prototype.forEach.call(document.querySelectorAll('template[data-slug]'), function (t) {
    tpls[t.getAttribute('data-slug')] = t;
  });

  function clone(slug) {
    var t = tpls[slug];
    if (!t) { var d = document.createElement('div'); d.textContent = slug; return d; }
    return t.content.cloneNode(true);
  }

  function makeRound(list) {
    var matches = [];
    for (var i = 0; i < list.length; i += 2) {
      matches.push({ a: list[i], b: list[i + 1] || null, winner: null });
    }
    return matches;
  }

  function fresh() {
    return { rounds: [{ matches: makeRound(SLUGS) }], r: 0, m: 0, done: false, champion: null, history: [] };
  }

  var S = null;
  try { S = JSON.parse(localStorage.getItem(KEY)); } catch (e) { S = null; }
  if (!S || !S.rounds || !S.rounds.length || S.rounds[0].matches.length !== Math.ceil(SLUGS.length / 2)) { S = fresh(); }

  var elProgress = document.getElementById('tnProgress');
  var elChips = document.getElementById('tnChips');
  var elStage = document.getElementById('tnStage');
  var elMatch = document.getElementById('tnMatch');
  var elWinner = document.getElementById('tnWinner');
  var elWinnerBody = document.getElementById('tnWinnerBody');
  var elWinnerName = document.getElementById('tnWinnerName');

  function save() { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (e) {} }

  function aliveCount() {
    var round = S.rounds[S.r];
    if (!round) return 0;
    var n = 0;
    round.matches.forEach(function (mt) {
      if (mt.winner) n += 1; else n += (mt.b ? 2 : 1);
    });
    return n;
  }

  function current() {
    var round = S.rounds[S.r];
    if (!round) return null;
    return round.matches[S.m] || null;
  }

  function renderChips() {
    var eliminated = {};
    S.rounds.forEach(function (rd) {
      rd.matches.forEach(function (mt) {
        if (mt.winner && mt.b) {
          var loser = mt.winner === mt.a ? mt.b : mt.a;
          eliminated[loser] = true;
        }
      });
    });
    elChips.innerHTML = '';
    SLUGS.forEach(function (slug) {
      var chip = document.createElement('span');
      chip.className = 'tn-chip' + (eliminated[slug] ? ' tn-out' : '');
      chip.textContent = NAMES[slug] || slug;
      elChips.appendChild(chip);
    });
  }

  function render() {
    renderChips();
    if (S.done) {
      elStage.hidden = true;
      elWinner.hidden = false;
      elWinnerName.textContent = NAMES[S.champion] || S.champion;
      elWinnerBody.innerHTML = '';
      elWinnerBody.appendChild(clone(S.champion));
      elProgress.textContent = 'Vincitore: ' + (NAMES[S.champion] || S.champion);
      return;
    }
    elWinner.hidden = true;
    elStage.hidden = false;
    var match = current();
    if (!match) { step(); return; }
    if (match.b === null) { match.winner = match.a; step(); return; }

    var round = S.rounds[S.r];
    var real = round.matches.filter(function (x) { return x.b; });
    var idx = real.indexOf(match) + 1;
    elProgress.textContent = 'Round ' + (S.r + 1) + ' \u00b7 sfida ' + idx + ' di ' + real.length + ' \u00b7 ' + aliveCount() + ' stili in gara';

    elMatch.innerHTML = '';
    [match.a, match.b].forEach(function (slug) {
      var box = document.createElement('div');
      box.className = 'tn-contender';
      box.setAttribute('data-choice', slug);
      var bar = document.createElement('div');
      bar.className = 'tn-bar';
      var nm = document.createElement('span');
      nm.className = 'tn-name';
      nm.textContent = NAMES[slug] || slug;
      var ch = document.createElement('span');
      ch.className = 'tn-choose';
      ch.textContent = 'Scegli questa \u2192';
      bar.appendChild(nm);
      bar.appendChild(ch);
      var body = document.createElement('div');
      body.className = 'tn-body';
      body.appendChild(clone(slug));
      box.appendChild(bar);
      box.appendChild(body);
      box.addEventListener('click', function (e) { e.preventDefault(); pick(slug, box); });
      elMatch.appendChild(box);
    });
    var vs = document.createElement('div');
    vs.className = 'tn-vs';
    vs.textContent = 'oppure';
    elMatch.insertBefore(vs, elMatch.children[1]);
  }

  function step() {
    var round = S.rounds[S.r];
    while (round && S.m < round.matches.length && round.matches[S.m].winner) { S.m++; }
    if (round && S.m >= round.matches.length) {
      var winners = round.matches.map(function (x) { return x.winner || x.a; });
      if (winners.length <= 1) { S.done = true; S.champion = winners[0]; }
      else { S.rounds.push({ matches: makeRound(winners) }); S.r++; S.m = 0; }
    }
    save();
    render();
  }

  function pick(slug, box) {
    var match = current();
    if (!match || match.winner) return;
    match.winner = slug;
    S.history.push({ r: S.r, m: S.m });
    box.classList.add('tn-chosen');
    setTimeout(step, 260);
  }

  function undo() {
    if (!S.history.length) return;
    var last = S.history.pop();
    S.rounds = S.rounds.slice(0, last.r + 1);
    var round = S.rounds[last.r];
    if (round && round.matches[last.m]) round.matches[last.m].winner = null;
    S.r = last.r; S.m = last.m; S.done = false; S.champion = null;
    save(); render();
  }

  function reset() {
    S = fresh();
    save(); render();
  }

  document.getElementById('tnUndo').addEventListener('click', undo);
  document.getElementById('tnReset').addEventListener('click', reset);

  render();
})();
</script>
'@

$html = $top + $tpl + $js
$html = $html.Replace('__SLUGS__', '[' + $slugsJs + ']').Replace('__NAMES__', '{' + $namesJs + '}')
[System.IO.File]::WriteAllText($out, $html, [System.Text.UTF8Encoding]::new($false))
Write-Output "Torneo scritto in: $out"
Write-Output ("Stili inclusi: " + $names.Count)
