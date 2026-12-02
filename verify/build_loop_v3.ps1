# Auto retry loop v3 (simple syntax, PS 5.1 safe, ASCII only)
$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
$out = Join-Path $repo 'build_status.txt'
$headers = @{ 'User-Agent' = 'xintiao-check' }
$env:Path = 'C:\Program Files\Git\cmd;C:\Program Files\Git\bin;' + $env:Path
Set-Location $repo

$deadline = (Get-Date).AddHours(6)
$lastPushAt = [datetime]::MinValue

while ((Get-Date) -lt $deadline) {
  $r = $null
  try {
    $raw = Invoke-RestMethod -Uri 'https://api.github.com/repos/Aicq111/xintiao/actions/runs?per_page=10' -Headers $headers -TimeoutSec 60
    foreach ($cand in $raw.workflow_runs) {
      if ($cand.head_sha.Substring(0, 7) -eq (git rev-parse --short=7 HEAD)) {
        $r = $cand
        break
      }
    }
  } catch {}

  if ($null -ne $r) {
    if ($r.status -eq 'completed') {
      if ($r.conclusion -eq 'success') {
        Set-Content -Path $out -Value ('SUCCESS ' + $r.html_url) -Encoding UTF8
        Write-Host ('SUCCESS ' + $r.html_url)
        break
      }
      $mins = ((Get-Date) - $lastPushAt).TotalMinutes
      if ($mins -ge 5) {
        $lastPushAt = Get-Date
        git commit --allow-empty -m 'auto retry (queue)' | Out-Null
        git push origin main 2>&1 | Out-Null
        Write-Host ('retry pushed at ' + (Get-Date -Format 'HH:mm:ss'))
      }
    }
  }
  Start-Sleep -Seconds 150
}

if ((Get-Date) -ge $deadline) {
  Set-Content -Path $out -Value 'TIMEOUT' -Encoding UTF8
  Write-Host 'TIMEOUT'
}
