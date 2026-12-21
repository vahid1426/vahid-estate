# نصب خودکار بات VahidTradeBot در متاتریدر ۵
# این اسکریپت فایل VahidTradeBot.ex5 را در پوشهٔ MQL5\Experts همهٔ متاتریدرهای ۵ روی این کامپیوتر کپی می‌کند.
$ErrorActionPreference = 'Continue'
$exeName = 'VahidTradeBot.ex5'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$src = Join-Path $here $exeName

Write-Host ''
Write-Host '=================================================='
Write-Host '  نصب بات VahidTradeBot در متاتریدر ۵'
Write-Host '=================================================='
Write-Host ''

if(!(Test-Path $src)){
  Write-Host "فایل $exeName کنار این اسکریپت نیست؛ از GitHub دانلود می‌شود…"
  $url = 'https://github.com/vahid1426/vahid-estate/releases/download/mt5-bot/VahidTradeBot.ex5'
  try{
    Invoke-WebRequest -Uri $url -OutFile $src -UseBasicParsing
  }catch{
    Write-Host 'دانلود نشد (اینترنت را بررسی کنید) یا فایل ex5 را کنار اسکریپت بگذارید.'
    Read-Host 'Enter را بزنید'
    exit 1
  }
}

$targets = New-Object System.Collections.Generic.List[string]

# ۱) پوشهٔ دادهٔ ترمینال‌ها: %APPDATA%\MetaQuotes\Terminal\<شناسه>\MQL5\Experts
$base = Join-Path $env:APPDATA 'MetaQuotes\Terminal'
if(Test-Path $base){
  Get-ChildItem -Path $base -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    $mql5 = Join-Path $_.FullName 'MQL5'
    if(Test-Path $mql5){
      $exp = Join-Path $mql5 'Experts'
      if(!$targets.Contains($exp)){ $targets.Add($exp) }
    }
  }
}

# ۲) محل‌های نصب رایج متاتریدر ۵ (شامل حالت پرتابل کنار terminal64.exe)
$pf = $env:ProgramFiles
$pf86 = ''
if(Test-Path 'Env:ProgramFiles(x86)'){ $pf86 = $env:ProgramFiles(x86) }
$cands = New-Object System.Collections.Generic.List[string]
if($pf){ $cands.Add((Join-Path $pf 'MetaTrader 5')) }
if($pf86){ $cands.Add((Join-Path $pf86 'MetaTrader 5')) }
foreach($c in @('C:\Program Files\MetaTrader 5','C:\Program Files (x86)\MetaTrader 5','C:\MT5','C:\MetaTrader 5','D:\MT5','D:\MetaTrader 5')){
  if(!$cands.Contains($c)){ $cands.Add($c) }
}
foreach($c in $cands){
  if(Test-Path $c){
    $mql5 = Join-Path $c 'MQL5'
    if(Test-Path $mql5){
      $exp = Join-Path $mql5 'Experts'
      if(!$targets.Contains($exp)){ $targets.Add($exp) }
    }
  }
}

if($targets.Count -eq 0){
  Write-Host 'هیچ پوشهٔ متاتریدر ۵ پیدا نشد.'
  Write-Host 'راه دستی: در متاتریدر File → Open Data Folder → MQL5\Experts و فایل VahidTradeBot.ex5 را همان‌جا کپی کنید.'
  Read-Host 'Enter را بزنید'
  exit 1
}

$ok = 0
foreach($t in $targets){
  try{
    if(!(Test-Path $t)){ New-Item -ItemType Directory -Force -Path $t | Out-Null }
    $dest = Join-Path $t $exeName
    Copy-Item -Path $src -Destination $dest -Force -ErrorAction Stop
    Write-Host "✓ کپی شد: $dest"
    $ok++
  }catch{
    Write-Host "✗ کپی نشد در $t — اگر متاتریدر باز است ببندید و دوباره اجرا کنید"
  }
}

Write-Host ''
Write-Host "$ok جای نصب شد."
Write-Host ''
Write-Host 'مرحله‌های بعد در متاتریدر ۵:'
Write-Host ' ۱) متاتریدر را ببندید و دوباره باز کنید (اگر باز بود)'
Write-Host ' ۲) View → Navigator (Ctrl+N) → روی Expert Advisors راست‌کلیک → Refresh (F5)'
Write-Host ' ۳) VahidTradeBot را زیر Expert Advisors روی چارت بکشید'
Write-Host ' ۴) دکمهٔ Algo Trading را در نوار ابزار روشن کنید'
Write-Host ' ۵) در تنظیمات، فهرست نمادها را با نام دقیق بروکر خودتان (همان‌طور که در Market Watch است، با پسوند) عوض کنید'
Write-Host ''
Write-Host 'بات به همان حسابی که در متاتریدر وارد شده وصل است و کلید API لازم ندارد.'
Write-Host 'اول با آزمون خشک (پیش‌فرض) امتحان کنید و گزارش‌ها را در File → Open Data Folder → MQL5\Files\VahidBot ببینید.'
Write-Host ''
Read-Host 'Enter را بزنید تا بسته شود'
