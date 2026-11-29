# Pemilik: Mahdi | Modul 1 | Helper menjalankan aplikasi lokal di Windows (PowerShell).
# Tidak menyimpan password atau kredensial apa pun di repositori.
#
# Contoh pemakaian:
#   .\scripts\jalankan-lokal.ps1 -Demo
#   .\scripts\jalankan-lokal.ps1 -ResetDemo
#   .\scripts\jalankan-lokal.ps1 -MySQLPassword "password_root" -Demo

param(
    [switch]$Demo,
    [switch]$ResetDemo,
    [string]$MySQLUser = "root",
    [string]$MySQLPassword = "",
    [int]$MySQLPort = 3306,
    [int]$Port = 8080,
    [string]$MySQLBin = "",
    [string]$MySQLDataDir = "",
    [string]$AdminPass = "",
    [string]$PemilikPass = ""
)

$ErrorActionPreference = 'Continue'
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

function Cari-MySQLBin {
    param([string]$Hint)
    if ($Hint -and (Test-Path (Join-Path $Hint 'mysql.exe'))) { return $Hint }
    $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
    if ($cmd) { return Split-Path -Parent $cmd.Source }

    $kandidat = @(
        'D:\HBB\MYSQL\bin',
        'C:\xampp\mysql\bin',
        'C:\Program Files\MySQL\MySQL Server 8.4\bin',
        'C:\Program Files\MySQL\MySQL Server 8.0\bin'
    )
    $laragon = Get-ChildItem 'C:\laragon\bin\mysql\*\bin' -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($laragon) { $kandidat += $laragon.FullName }

    foreach ($dir in $kandidat) {
        if (Test-Path (Join-Path $dir 'mysql.exe')) { return $dir }
    }
    return ""
}

$binDir = Cari-MySQLBin -Hint $MySQLBin
if (-not $binDir) {
    Write-Host "[GAGAL] mysql.exe tidak ditemukan. Install MySQL/XAMPP/Laragon atau jalankan dengan -MySQLBin 'C:\path\ke\bin'." -ForegroundColor Red
    exit 1
}

$mysql = Join-Path $binDir 'mysql.exe'
$mysqld = Join-Path $binDir 'mysqld.exe'
$mysqladmin = Join-Path $binDir 'mysqladmin.exe'
if (-not $MySQLDataDir) {
    $autoData = Join-Path (Split-Path -Parent $binDir) 'data'
    if (Test-Path $autoData) { $MySQLDataDir = $autoData }
}

$mysqlAuth = @('--protocol=TCP', '-h', '127.0.0.1', '-P', "$MySQLPort", '-u', $MySQLUser)
if ($MySQLPassword -ne "") {
    $mysqlAuth += "-p$MySQLPassword"
}

$startedMysqld = $false
$mysqldProc = $null

try {
    # 1. Buat .env bila belum ada (.env diabaikan oleh .gitignore)
    if (-not (Test-Path '.env')) {
        $dsn = "${MySQLUser}:${MySQLPassword}@tcp(127.0.0.1:${MySQLPort})/penggajian_konveksi?parseTime=true&loc=Local"
        $envText = @"
PORT=$Port
DB_DSN=$dsn
SESSION_SECRET=lokal-session-secret
TEMPLATE_DIR=web/templates
STATIC_DIR=web/static
SECURE_COOKIE=false
"@
        [IO.File]::WriteAllText((Join-Path $repoRoot '.env'), $envText, [Text.UTF8Encoding]::new($false))
        Write-Host "[OK] File .env dibuat."
    }

    # 2. Pastikan MySQL menyala
    $aktif = netstat -ano | Select-String ":${MySQLPort}\s+.*LISTENING"
    if (-not $aktif) {
        if (-not (Test-Path $mysqld) -or -not $MySQLDataDir) {
            throw "MySQL belum berjalan di port $MySQLPort dan folder data tidak ditemukan. Nyalakan MySQL dulu (misal dari XAMPP/Laragon)."
        }
        Write-Host "[..] Menyalakan MySQL dari $MySQLDataDir ..."
        $mysqldProc = Start-Process -FilePath $mysqld -ArgumentList "--datadir=$MySQLDataDir", "--port=$MySQLPort", "--bind-address=127.0.0.1" -PassThru -WindowStyle Hidden
        $startedMysqld = $true
        $siap = $false
        for ($i = 0; $i -lt 40; $i++) {
            Start-Sleep -Milliseconds 500
            & $mysql @mysqlAuth -e "SELECT 1" 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $siap = $true; break }
        }
        if (-not $siap) {
            throw "Gagal terhubung ke MySQL di port $MySQLPort. Jika akun $MySQLUser memakai password, tambahkan -MySQLPassword `"password`"."
        }
        Write-Host "[OK] MySQL aktif di port $MySQLPort."
    } else {
        & $mysql @mysqlAuth -e "SELECT 1" 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Port $MySQLPort aktif, tapi login MySQL gagal. Cek -MySQLUser / -MySQLPassword."
        }
        Write-Host "[OK] MySQL sudah aktif di port $MySQLPort."
    }

    # 3. Siapkan database (schema + seed shift + opsional seed_demo)
    if ($ResetDemo) {
        $Demo = $true
        Write-Host "[..] Mereset database penggajian_konveksi untuk data demo bersih..."
        & $mysql @mysqlAuth -e "DROP DATABASE IF EXISTS penggajian_konveksi;"
        if ($LASTEXITCODE -ne 0) { throw "Gagal menghapus database lama." }
    }

    $dbAda = (& $mysql @mysqlAuth --batch --skip-column-names -e "SHOW DATABASES LIKE 'penggajian_konveksi';" 2>$null)
    if (-not $dbAda) {
        Write-Host "[..] Mengimpor database/schema.sql dan database/seed.sql ..."
        Get-Content -Raw 'database\schema.sql' | & $mysql @mysqlAuth
        if ($LASTEXITCODE -ne 0) { throw "Gagal impor database/schema.sql" }
        Get-Content -Raw 'database\seed.sql' | & $mysql @mysqlAuth
        if ($LASTEXITCODE -ne 0) { throw "Gagal impor database/seed.sql" }
        Write-Host "[OK] Skema 12 tabel + 2 shift berhasil dibuat."
    }

    if ($Demo) {
        $jmlPekerja = (& $mysql @mysqlAuth --batch --skip-column-names penggajian_konveksi -e "SELECT COUNT(*) FROM pekerja;" 2>$null)
        if ("$jmlPekerja".Trim() -eq "0") {
            Write-Host "[..] Mengimpor database/seed_demo.sql (isi semua menu untuk demo)..."
            Get-Content -Raw 'database\seed_demo.sql' | & $mysql @mysqlAuth
            if ($LASTEXITCODE -ne 0) { throw "Gagal impor database/seed_demo.sql" }
            Write-Host "[OK] Data demo lengkap dimuat (pekerja, jadwal, kasbon, absensi, periode, slip, rekap, koreksi)."
        } else {
            Write-Host "[OK] Data operasional sudah ada ($jmlPekerja pekerja). Pakai -ResetDemo jika ingin reset ke kondisi demo awal."
        }
    }

    # 4. Pastikan akun admin & pemilik ada (tanpa menyimpan password default di repo)
    $jmlPengguna = (& $mysql @mysqlAuth --batch --skip-column-names penggajian_konveksi -e "SELECT COUNT(*) FROM pengguna;" 2>$null)
    if ("$jmlPengguna".Trim() -eq "0") {
        if (-not $AdminPass) {
            $AdminPass = Read-Host "Masukkan password lokal untuk akun 'admin'"
        }
        if (-not $PemilikPass) {
            $PemilikPass = Read-Host "Masukkan password lokal untuk akun 'pemilik'"
        }
        if (-not $AdminPass -or -not $PemilikPass) {
            throw "Password admin dan pemilik tidak boleh kosong."
        }
        Write-Host "[..] Menghasilkan hash bcrypt (cost 12) dan menyimpan akun lokal..."
        $hashAdmin = (go run internal/auth/genhash/main.go $AdminPass | Select-Object -Last 1).Trim()
        $hashPemilik = (go run internal/auth/genhash/main.go $PemilikPass | Select-Object -Last 1).Trim()
        "INSERT INTO pengguna (username, password_hash, role) VALUES ('admin', '$hashAdmin', 'ADMIN'), ('pemilik', '$hashPemilik', 'PEMILIK');" | & $mysql @mysqlAuth penggajian_konveksi
        if ($LASTEXITCODE -ne 0) { throw "Gagal menyimpan akun pengguna." }
        Write-Host "[OK] Akun lokal siap: 'admin' (ADMIN) dan 'pemilik' (PEMILIK)."
    } else {
        Write-Host "[OK] Akun pengguna sudah ada ($jmlPengguna akun)."
    }

    # 5. Jalankan server Go
    Write-Host "[..] Mengompilasi & menjalankan server Go (tunggu sampai muncul 'Sistem Penggajian berjalan')..."
    Write-Host "     Tekan Ctrl + C untuk berhenti."
    Write-Host ""
    go run ./cmd/server
} finally {
    if ($startedMysqld) {
        Write-Host "`n[..] Menghentikan MySQL lokal..."
        & $mysqladmin @mysqlAuth shutdown 2>$null | Out-Null
        if ($null -ne $mysqldProc -and -not $mysqldProc.HasExited) {
            Start-Sleep -Milliseconds 500
            Stop-Process -Id $mysqldProc.Id -Force -ErrorAction SilentlyContinue
        }
        Write-Host "[OK] Berhenti dengan rapi."
    }
}
