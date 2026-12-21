
cd /var/www/pterodactyl || exit 1

set -e

ROUTES="routes/admin.php"
NAV="resources/views/admin/partials/renclouds-nav.blade.php"
STAMP="$(date +%Y%m%d-%H%M%S)"

echo "========== BACKUP =========="
cp -a "$ROUTES" "${ROUTES}.backup-${STAMP}"
cp -a "$NAV" "${NAV}.backup-${STAMP}"

echo
echo "========== PATCH ROUTES =========="

python3 <<'PY'
from pathlib import Path

p = Path("routes/admin.php")
s = p.read_text()

old = """Route::group([
    'prefix' => 'renclouds/control-center',
    'as' => 'admin.renclouds.',
    'middleware' => ['auth', 'throttle:60,1', \\\\Pterodactyl\\\\Http\\\\Middleware\\\\EnsureRenCloudsAdmin::class],
], function () {
    Route::get('/dashboard', function () {
        return view('admin.renclouds.dashboard');
    })->name('dashboard');

    Route::get('/overview', [\\\\Pterodactyl\\\\Http\\\\Controllers\\\\Admin\\\\RenClouds\\\\ControlCenterController::class, 'overview'])->name('overview');
    Route::get('/users', [\\\\Pterodactyl\\\\Http\\\\Controllers\\\\Admin\\\\RenClouds\\\\ControlCenterController::class, 'users'])->name('users');
    Route::post('/servers/{server}/suspend', [\\\\Pterodactyl\\\\Http\\\\Controllers\\\\Admin\\\\RenClouds\\\\ControlCenterController::class, 'toggleSuspend'])->name('servers.suspend');
});"""

new = """Route::group([
    'prefix' => 'renclouds/control-center',
    'as' => 'admin.renclouds.',
    'middleware' => ['auth', 'throttle:60,1', \\\\Pterodactyl\\\\Http\\\\Middleware\\\\EnsureRenCloudsAdmin::class],
], function () {
    Route::get('/overview', [\\\\Pterodactyl\\\\Http\\\\Controllers\\\\Admin\\\\RenClouds\\\\ControlCenterController::class, 'overview'])->name('overview');
    Route::get('/users', [\\\\Pterodactyl\\\\Http\\\\Controllers\\\\Admin\\\\RenClouds\\\\ControlCenterController::class, 'users'])->name('users');
});"""

count = s.count(old)

if count != 1:
    raise SystemExit(
        f"ABORT: blok route lama ditemukan {count} kali, bukan 1. Tidak ada perubahan."
    )

p.write_text(s.replace(old, new, 1))
print("OK: route dashboard closure dan suspend duplikat dihapus.")
print("OK: overview dan users tetap dipertahankan.")
PY

echo
echo "========== PATCH SIDEBAR =========="

python3 <<'PY'
from pathlib import Path

p = Path("resources/views/admin/partials/renclouds-nav.blade.php")
s = p.read_text()

old = "route('admin.renclouds.overview')"
new = "route('admin.renclouds.dashboard')"

if s.count(old) != 1:
    raise SystemExit("ABORT: target link sidebar tidak ditemukan tepat satu kali.")

p.write_text(s.replace(old, new, 1))
print("OK: sidebar sekarang menuju dashboard.")
PY

echo
echo "========== VALIDASI =========="

php -l routes/admin.php

echo
echo "========== CLEAR CACHE =========="
php artisan route:clear
php artisan view:clear

echo
echo "========== ROUTE CONTROL CENTER =========="
php artisan route:list --path=admin/renclouds -v

echo
echo "========== SELESAI =========="
echo "Backup:"
echo "${ROUTES}.backup-${STAMP}"
echo "${NAV}.backup-${STAMP}"
