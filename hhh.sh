#!/bin/bash

# ==========================================================
#  RENCLOUDS v3.1 - Pterodactyl Admin Theme (ID 1 Only)
#  Hardened Installer | Command Palette | Live Clock
#  Safe Rollback | Reduced Motion | Tab-Aware Particles
# ==========================================================

set -euo pipefail

PANEL_DIR="/var/www/pterodactyl"
WRAPPER_FILE="$PANEL_DIR/resources/views/templates/wrapper.blade.php"
BACKUP_DIR="/var/backups/renclouds-pterodactyl"
BACKUP_FILE="$BACKUP_DIR/wrapper.blade.php.bak"
PUBLIC_CSS="$PANEL_DIR/public/renclouds-id1.css"
PUBLIC_JS="$PANEL_DIR/public/renclouds-id1.js"
VERSION="3.1.0"
MARKER_START="<!-- RENCLOUDS_ID1_START -->"
MARKER_END="<!-- RENCLOUDS_ID1_END -->"

CYAN='\033[0;36m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info()  { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok()    { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  log_error "Jalankan sebagai root: sudo bash $0"
  exit 1
fi

if [ ! -f "$WRAPPER_FILE" ]; then
  log_error "wrapper.blade.php tidak ditemukan di $PANEL_DIR"
  exit 1
fi

detect_web_user() {
  for u in www-data nginx apache; do
    if id "$u" >/dev/null 2>&1; then
      echo "$u"
      return 0
    fi
  done
  echo "root"
}

WEB_USER="$(detect_web_user)"

restore_wrapper_from_backup() {
  if [ ! -f "$BACKUP_FILE" ]; then
    log_warn "Backup tidak ditemukan di $BACKUP_FILE"
    return 1
  fi
  install -m 0644 "$BACKUP_FILE" "$WRAPPER_FILE"
  chown "$WEB_USER":"$WEB_USER" "$WRAPPER_FILE" 2>/dev/null || true
  return 0
}

clear_laravel_views() {
  if command -v php >/dev/null 2>&1 && [ -f "$PANEL_DIR/artisan" ]; then
    (cd "$PANEL_DIR" && php artisan view:clear >/dev/null 2>&1 && php artisan config:clear >/dev/null 2>&1) || true
  fi
}

ACTION="${1:-install}"

case "$ACTION" in
  uninstall)
    if restore_wrapper_from_backup; then
      rm -f "$PUBLIC_CSS" "$PUBLIC_JS"
      clear_laravel_views
      log_ok "Tema RenClouds ID 1 dihapus & wrapper dikembalikan dari backup aman."
    else
      exit 1
    fi
    exit 0
    ;;
  verify)
    echo -e "${CYAN}=== RenClouds Verify ===${NC}"
    [ -f "$BACKUP_FILE" ] && log_ok "Backup: $BACKUP_FILE" || log_warn "Backup hilang"
    [ -f "$PUBLIC_CSS" ] && log_ok "CSS: $PUBLIC_CSS" || log_warn "CSS hilang"
    [ -f "$PUBLIC_JS" ] && log_ok "JS: $PUBLIC_JS" || log_warn "JS hilang"
    grep -q "$MARKER_START" "$WRAPPER_FILE" && log_ok "Wrapper marker terpasang" || log_warn "Wrapper marker tidak ada"
    exit 0
    ;;
  install)
    ;;
  *)
    log_error "Argumen tidak dikenal: $ACTION (gunakan: install | verify | uninstall)"
    exit 1
    ;;
esac

mkdir -p "$BACKUP_DIR"
chmod 0700 "$BACKUP_DIR"

if [ ! -f "$BACKUP_FILE" ]; then
  install -m 0644 "$WRAPPER_FILE" "$BACKUP_FILE"
  log_ok "Backup awal dibuat di luar webroot: $BACKUP_FILE"
else
  log_info "Menggunakan backup yang sudah ada sebagai baseline."
fi

# Validasi source baseline tidak mengandung marker lama
if grep -q "$MARKER_START" "$BACKUP_FILE"; then
  log_error "Backup mengandung marker RenClouds; batalkan agar tidak double-inject."
  exit 1
fi

TMP_CSS="$(mktemp)"
TMP_JS="$(mktemp)"
trap 'rm -f "$TMP_CSS" "$TMP_JS"' EXIT

# ==========================================================
#  CSS
# ==========================================================
cat << 'EOF' > "$TMP_CSS"
:root {
  --rc-bg: #050913;
  --rc-bg-2: #0a1024;
  --rc-surface: rgba(13, 22, 42, 0.84);
  --rc-surface-2: rgba(20, 33, 61, 0.92);
  --rc-border: rgba(56, 189, 248, 0.25);
  --rc-cyan: #38bdf8;
  --rc-violet: #8b5cf6;
  --rc-pink: #ec4899;
  --rc-text: #e2e8f0;
  --rc-muted: #94a3b8;
  --rc-glow: rgba(56, 189, 248, 0.32);
}

body.rc-ultra {
  --rc-bg: #01030a;
  --rc-bg-2: #060a18;
  --rc-border: rgba(139, 92, 246, 0.38);
  --rc-cyan: #a78bfa;
  --rc-glow: rgba(139, 92, 246, 0.42);
}

body.hold-transition,
.wrapper,
.content-wrapper,
.main-sidebar,
.main-header,
.main-footer {
  background-color: var(--rc-bg) !important;
  color: var(--rc-text) !important;
}

.content-wrapper {
  background-image:
    radial-gradient(circle at 12% 10%, rgba(56, 189, 248, 0.14) 0%, transparent 42%),
    radial-gradient(circle at 88% 85%, rgba(139, 92, 246, 0.14) 0%, transparent 42%),
    radial-gradient(circle at 50% 50%, rgba(236, 72, 153, 0.05) 0%, transparent 60%) !important;
}

.main-header .navbar,
.main-sidebar {
  background: rgba(7, 12, 24, 0.92) !important;
  backdrop-filter: blur(16px);
  -webkit-backdrop-filter: blur(16px);
  border-color: var(--rc-border) !important;
}

.sidebar-menu > li > a {
  color: #cbd5e1 !important;
  transition: background 0.2s ease, color 0.2s ease;
}

.sidebar-menu > li > a:hover {
  color: #fff !important;
  background: rgba(56, 189, 248, 0.09) !important;
}

.sidebar-menu > li.active > a {
  border-left-color: var(--rc-cyan) !important;
  background: linear-gradient(90deg, rgba(56, 189, 248, 0.18), transparent) !important;
  color: #fff !important;
  box-shadow: inset 3px 0 0 var(--rc-cyan);
}

.box, .info-box, .callout, .small-box, .card {
  background: var(--rc-surface) !important;
  border: 1px solid var(--rc-border) !important;
  border-radius: 14px !important;
  box-shadow: 0 12px 30px rgba(0, 0, 0, 0.42) !important;
  color: var(--rc-text) !important;
}

.box-header {
  border-bottom: 1px solid rgba(148, 163, 184, 0.16) !important;
}

.table { color: var(--rc-text) !important; }
.table > thead > tr > th {
  border-bottom-color: var(--rc-border) !important;
  color: var(--rc-cyan) !important;
}
.table > tbody > tr > td {
  border-top-color: rgba(148, 163, 184, 0.12) !important;
}

.btn { border-radius: 10px !important; }
.btn-primary {
  background: linear-gradient(135deg, #0ea5e9, #8b5cf6) !important;
  border: none !important;
}

.form-control, .custom-select {
  background: rgba(7, 12, 24, 0.75) !important;
  border: 1px solid rgba(148, 163, 184, 0.24) !important;
  color: var(--rc-text) !important;
  border-radius: 10px !important;
}
.form-control:focus, .custom-select:focus {
  border-color: var(--rc-cyan) !important;
  box-shadow: 0 0 0 3px rgba(56, 189, 248, 0.18) !important;
}

/* Admin Bar */
.rc-id1-bar {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  align-items: center;
  justify-content: space-between;
  margin: 0 0 14px 0;
  padding: 12px 14px;
  border-radius: 14px;
  background: var(--rc-surface-2);
  border: 1px solid var(--rc-border);
  backdrop-filter: blur(16px);
}

.rc-id1-links { display: flex; flex-wrap: wrap; gap: 6px; }

.rc-id1-chip {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 7px 11px;
  border-radius: 10px;
  font-size: 12px;
  font-weight: 600;
  color: #f8fafc;
  background: rgba(15, 23, 42, 0.82);
  border: 1px solid rgba(148, 163, 184, 0.24);
  text-decoration: none !important;
  cursor: pointer;
}

.rc-id1-chip:hover {
  border-color: var(--rc-cyan);
  color: #fff !important;
}

.rc-id1-chip-primary {
  background: linear-gradient(135deg, rgba(14, 165, 233, 0.35), rgba(139, 92, 246, 0.35));
  border-color: rgba(56, 189, 248, 0.55);
}

.rc-id1-meta {
  display: inline-flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
  font-size: 12px;
  color: var(--rc-muted);
}

.rc-id1-badge {
  padding: 3px 8px;
  border-radius: 999px;
  font-size: 11px;
  font-weight: 700;
  color: #38bdf8;
  background: rgba(56, 189, 248, 0.14);
  border: 1px solid rgba(56, 189, 248, 0.35);
}

.rc-clock {
  font-variant-numeric: tabular-nums;
  padding: 4px 8px;
  border-radius: 8px;
  background: rgba(2, 6, 23, 0.65);
  border: 1px solid rgba(148, 163, 184, 0.2);
  color: #cbd5e1;
}

.rc-theme-toggle {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 6px 10px;
  border-radius: 10px;
  font-size: 11px;
  font-weight: 700;
  color: #e2e8f0;
  background: rgba(15, 23, 42, 0.82);
  border: 1px solid rgba(148, 163, 184, 0.24);
  cursor: pointer;
}

/* Particles */
#rc-particles {
  position: fixed;
  inset: 0;
  z-index: 0;
  pointer-events: none;
  opacity: 0.45;
}
.wrapper, .content-wrapper { position: relative; z-index: 1; }

/* Command Palette */
#rc-cmd-backdrop {
  position: fixed;
  inset: 0;
  z-index: 100000;
  display: none;
  align-items: flex-start;
  justify-content: center;
  padding-top: 10vh;
  background: rgba(2, 6, 23, 0.72);
  backdrop-filter: blur(6px);
}
#rc-cmd-backdrop.open { display: flex; }

.rc-cmd-box {
  width: min(540px, calc(100vw - 28px));
  border-radius: 16px;
  background: rgba(10, 17, 34, 0.98);
  border: 1px solid rgba(56, 189, 248, 0.45);
  box-shadow: 0 24px 60px rgba(0, 0, 0, 0.7);
  overflow: hidden;
}

.rc-cmd-input {
  width: 100%;
  padding: 14px 16px;
  border: none;
  border-bottom: 1px solid rgba(148, 163, 184, 0.2);
  background: transparent;
  color: #f8fafc;
  font-size: 14px;
  outline: none;
}

.rc-cmd-list {
  max-height: 300px;
  overflow-y: auto;
  padding: 6px;
}

.rc-cmd-item {
  width: 100%;
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px 12px;
  border: none;
  border-radius: 10px;
  background: transparent;
  color: #e2e8f0;
  font-size: 13px;
  text-align: left;
  cursor: pointer;
}
.rc-cmd-item:hover, .rc-cmd-item.active {
  background: rgba(56, 189, 248, 0.16);
  color: #fff;
}
.rc-cmd-hint { font-size: 11px; color: #94a3b8; }

/* Welcome Card */
#rc-id1-welcome {
  position: fixed;
  right: 18px;
  bottom: 18px;
  width: min(340px, calc(100vw - 36px));
  z-index: 99999;
  padding: 14px 16px;
  border-radius: 16px;
  background: linear-gradient(160deg, rgba(10, 17, 34, 0.97), rgba(18, 26, 52, 0.95));
  border: 1px solid rgba(56, 189, 248, 0.45);
  box-shadow: 0 18px 42px rgba(0, 0, 0, 0.62);
  color: #f8fafc;
  transition: opacity 0.4s ease, transform 0.4s ease;
}
#rc-id1-welcome.rc-hide {
  opacity: 0;
  transform: translateY(12px);
  pointer-events: none;
}
.rc-welcome-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 6px;
  font-size: 13px;
  font-weight: 700;
}
.rc-welcome-close {
  background: transparent;
  border: none;
  color: #94a3b8;
  cursor: pointer;
}
.rc-welcome-body {
  margin: 0;
  font-size: 12px;
  line-height: 1.5;
  color: #cbd5e1;
}

@media (prefers-reduced-motion: reduce) {
  #rc-particles, #rc-id1-welcome { display: none !important; }
  * { transition: none !important; animation: none !important; }
}
EOF

# ==========================================================
#  JS
# ==========================================================
cat << 'EOF' > "$TMP_JS"
(function () {
  'use strict';

  var ROUTES = [
    { label: 'Overview', href: '/admin', hint: 'Dashboard' },
    { label: 'Nodes', href: '/admin/nodes', hint: 'Infra' },
    { label: 'Servers', href: '/admin/servers', hint: 'Instances' },
    { label: 'Users', href: '/admin/users', hint: 'Accounts' },
    { label: 'Settings', href: '/admin/settings', hint: 'Panel' }
  ];

  function copyOrigin(btn) {
    var origin = window.location.origin;
    var labelEl = btn && btn.querySelector('span');
    function done(msg) {
      if (!labelEl) return;
      var prev = labelEl.textContent;
      labelEl.textContent = msg;
      setTimeout(function () { labelEl.textContent = prev; }, 1400);
    }
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(origin).then(function () { done('Copied!'); }).catch(function () { done('Failed'); });
    } else {
      done('HTTPS only');
    }
  }

  function applyThemeState(themeBtn) {
    var ultra = localStorage.getItem('rc-ultra') === '1';
    document.body.classList.toggle('rc-ultra', ultra);
    if (themeBtn) {
      themeBtn.textContent = ultra ? 'Mode: Ultra' : 'Mode: Dark';
    }
  }

  function mountParticles() {
    if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    if (document.getElementById('rc-particles')) return;

    var canvas = document.createElement('canvas');
    canvas.id = 'rc-particles';
    document.body.appendChild(canvas);
    var ctx = canvas.getContext('2d');
    if (!ctx) return;

    var w = 0, h = 0, rafId = 0, running = true;
    var dots = [];
    var colors = ['#38bdf8', '#8b5cf6', '#ec4899', '#a78bfa'];

    function resize() {
      w = canvas.width = window.innerWidth;
      h = canvas.height = window.innerHeight;
    }
    resize();
    window.addEventListener('resize', resize, { passive: true });

    for (var i = 0; i < 36; i++) {
      dots.push({
        x: Math.random() * w,
        y: Math.random() * h,
        vx: (Math.random() - 0.5) * 0.3,
        vy: (Math.random() - 0.5) * 0.3,
        r: Math.random() * 1.6 + 0.6,
        c: colors[i % colors.length]
      });
    }

    function draw() {
      if (!running) return;
      ctx.clearRect(0, 0, w, h);
      for (var i = 0; i < dots.length; i++) {
        var d = dots[i];
        d.x += d.vx; d.y += d.vy;
        if (d.x < 0 || d.x > w) d.vx *= -1;
        if (d.y < 0 || d.y > h) d.vy *= -1;
        ctx.beginPath();
        ctx.arc(d.x, d.y, d.r, 0, Math.PI * 2);
        ctx.fillStyle = d.c;
        ctx.globalAlpha = 0.65;
        ctx.fill();
      }
      ctx.globalAlpha = 1;
      rafId = requestAnimationFrame(draw);
    }

    document.addEventListener('visibilitychange', function () {
      running = !document.hidden;
      if (running) {
        cancelAnimationFrame(rafId);
        rafId = requestAnimationFrame(draw);
      }
    });

    rafId = requestAnimationFrame(draw);
  }

  function mountCommandPalette() {
    if (document.getElementById('rc-cmd-backdrop')) return;
    var backdrop = document.createElement('div');
    backdrop.id = 'rc-cmd-backdrop';

    var box = document.createElement('div');
    box.className = 'rc-cmd-box';

    var input = document.createElement('input');
    input.className = 'rc-cmd-input';
    input.type = 'text';
    input.placeholder = 'Cari halaman admin (nodes, servers, users, settings)...';

    var list = document.createElement('div');
    list.className = 'rc-cmd-list';

    function render(filter) {
      var q = (filter || '').toLowerCase().trim();
      list.textContent = '';
      ROUTES.filter(function (r) {
        return !q || r.label.toLowerCase().indexOf(q) !== -1 || r.hint.toLowerCase().indexOf(q) !== -1;
      }).forEach(function (r, idx) {
        var item = document.createElement('button');
        item.type = 'button';
        item.className = 'rc-cmd-item' + (idx === 0 ? ' active' : '');
        var left = document.createElement('span');
        left.textContent = r.label;
        var right = document.createElement('span');
        right.className = 'rc-cmd-hint';
        right.textContent = r.hint;
        item.appendChild(left);
        item.appendChild(right);
        item.addEventListener('click', function () {
          window.location.href = r.href;
        });
        list.appendChild(item);
      });
    }

    input.addEventListener('input', function () { render(input.value); });
    backdrop.addEventListener('click', function (e) {
      if (e.target === backdrop) backdrop.classList.remove('open');
    });

    document.addEventListener('keydown', function (e) {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        backdrop.classList.toggle('open');
        if (backdrop.classList.contains('open')) {
          render('');
          input.value = '';
          input.focus();
        }
      } else if (e.key === 'Escape') {
        backdrop.classList.remove('open');
      }
    });

    box.appendChild(input);
    box.appendChild(list);
    backdrop.appendChild(box);
    document.body.appendChild(backdrop);
  }

  function mountBar() {
    var path = window.location.pathname || '';
    if (path.indexOf('/admin') !== 0) return;
    if (document.getElementById('rc-id1-bar')) return;

    var target = document.querySelector('section.content');
    if (!target) return;

    var bar = document.createElement('section');
    bar.id = 'rc-id1-bar';
    bar.className = 'rc-id1-bar';

    var links = document.createElement('div');
    links.className = 'rc-id1-links';
    ROUTES.forEach(function (r, idx) {
      var a = document.createElement('a');
      a.href = r.href;
      a.className = 'rc-id1-chip' + (idx === 0 ? ' rc-id1-chip-primary' : '');
      a.textContent = r.label;
      links.appendChild(a);
    });

    var meta = document.createElement('div');
    meta.className = 'rc-id1-meta';

    var badge = document.createElement('span');
    badge.className = 'rc-id1-badge';
    badge.textContent = 'OWNER #1';

    var clock = document.createElement('span');
    clock.className = 'rc-clock';
    function tick() {
      var now = new Date();
      clock.textContent = now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' });
    }
    tick();
    setInterval(tick, 1000);

    var cmdBtn = document.createElement('button');
    cmdBtn.type = 'button';
    cmdBtn.className = 'rc-id1-chip';
    cmdBtn.textContent = '⌘K Jump';
    cmdBtn.addEventListener('click', function () {
      var bd = document.getElementById('rc-cmd-backdrop');
      if (bd) {
        bd.classList.add('open');
        var inp = bd.querySelector('input');
        if (inp) inp.focus();
      }
    });

    var themeBtn = document.createElement('button');
    themeBtn.type = 'button';
    themeBtn.className = 'rc-theme-toggle';
    applyThemeState(themeBtn);
    themeBtn.addEventListener('click', function () {
      var next = localStorage.getItem('rc-ultra') === '1' ? '0' : '1';
      localStorage.setItem('rc-ultra', next);
      applyThemeState(themeBtn);
    });

    var copyBtn = document.createElement('button');
    copyBtn.type = 'button';
    copyBtn.className = 'rc-id1-chip';
    var copySpan = document.createElement('span');
    copySpan.textContent = 'Copy Origin';
    copyBtn.appendChild(copySpan);
    copyBtn.addEventListener('click', function () { copyOrigin(copyBtn); });

    meta.appendChild(badge);
    meta.appendChild(clock);
    meta.appendChild(cmdBtn);
    meta.appendChild(themeBtn);
    meta.appendChild(copyBtn);

    bar.appendChild(links);
    bar.appendChild(meta);
    target.insertBefore(bar, target.firstChild);
  }

  function mountWelcomeCard() {
    if (sessionStorage.getItem('rc-welcome-seen') === '1') return;
    if (document.getElementById('rc-id1-welcome')) return;

    var card = document.createElement('aside');
    card.id = 'rc-id1-welcome';

    var head = document.createElement('div');
    head.className = 'rc-welcome-head';
    var title = document.createElement('span');
    title.textContent = 'RenClouds Owner #1';

    var closeBtn = document.createElement('button');
    closeBtn.type = 'button';
    closeBtn.className = 'rc-welcome-close';
    closeBtn.textContent = '✕';

    head.appendChild(title);
    head.appendChild(closeBtn);

    var body = document.createElement('p');
    body.className = 'rc-welcome-body';
    body.textContent = 'Theme v3.1 aktif untuk ID 1 di /admin*. Tekan Ctrl+K / Cmd+K untuk Command Palette.';

    card.appendChild(head);
    card.appendChild(body);
    document.body.appendChild(card);

    function dismiss() {
      sessionStorage.setItem('rc-welcome-seen', '1');
      card.classList.add('rc-hide');
      setTimeout(function () {
        if (card.parentNode) card.parentNode.removeChild(card);
      }, 420);
    }

    closeBtn.addEventListener('click', dismiss);
    setTimeout(dismiss, 4500);
  }

  function start() {
    mountParticles();
    mountCommandPalette();
    mountBar();
    mountWelcomeCard();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
EOF

install -m 0644 "$TMP_CSS" "$PUBLIC_CSS"
install -m 0644 "$TMP_JS" "$PUBLIC_JS"
chown "$WEB_USER":"$WEB_USER" "$PUBLIC_CSS" "$PUBLIC_JS" 2>/dev/null || true

# Inject ke wrapper.blade.php secara atomic + rollback jika gagal
TMP_WRAPPER="$(mktemp)"
python3 - "$BACKUP_FILE" "$TMP_WRAPPER" "$MARKER_START" "$MARKER_END" "$VERSION" << 'PYEOF'
import sys

src_path, dst_path, m_start, m_end, ver = sys.argv[1:6]
with open(src_path, "r", encoding="utf-8") as f:
    html = f.read()

if "</head>" not in html or "</body>" not in html:
    raise RuntimeError("Tag </head> atau </body> tidak ditemukan di wrapper.blade.php")

head_block = (
    f"{m_start}\n"
    "@if(auth()->check() && (int) auth()->user()->id === 1 && request()->is('admin*'))\n"
    f"<link rel=\"stylesheet\" href=\"/renclouds-id1.css?v={ver}\">\n"
    "@endif\n"
    f"{m_end}\n</head>"
)

body_block = (
    f"{m_start}\n"
    "@if(auth()->check() && (int) auth()->user()->id === 1 && request()->is('admin*'))\n"
    f"<script src=\"/renclouds-id1.js?v={ver}\" defer></script>\n"
    "@endif\n"
    f"{m_end}\n</body>"
)

html = html.replace("</head>", head_block, 1)
html = html.replace("</body>", body_block, 1)

with open(dst_path, "w", encoding="utf-8") as f:
    f.write(html)
PYEOF

if ! install -m 0644 "$TMP_WRAPPER" "$WRAPPER_FILE"; then
  rm -f "$TMP_WRAPPER"
  restore_wrapper_from_backup || true
  log_error "Gagal menulis wrapper.blade.php, rollback dijalankan."
  exit 1
fi
rm -f "$TMP_WRAPPER"
chown "$WEB_USER":"$WEB_USER" "$WRAPPER_FILE" 2>/dev/null || true

clear_laravel_views

echo -e "${GREEN}=========================================================${NC}"
echo -e "${GREEN}[OK] RenClouds Admin Theme v${VERSION} siap pakai!${NC}"
echo -e "${CYAN}  • Backup aman di luar webroot ($BACKUP_DIR)${NC}"
echo -e "${CYAN}  • Command Palette (Ctrl+K / Cmd+K) + Live Clock${NC}"
echo -e "${CYAN}  • Tab-aware particles + prefers-reduced-motion${NC}"
echo -e "${CYAN}  • Welcome card tampil sekali per sesi (sessionStorage)${NC}"
echo -e "${YELLOW}  Perintah: sudo bash $0 verify | sudo bash $0 uninstall${NC}"
echo -e "${GREEN}=========================================================${NC}"
