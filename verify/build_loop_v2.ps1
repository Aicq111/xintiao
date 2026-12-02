# Auto retry build loop v2: watch the LATEST pushed sha only (ASCII only)
$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
$out = Join-Path $repo 'build_status.txt'
$headers = @{ 'User-Agent' = 'xintiao-check' }
$env:Path = 'C:\Program Files\Git\cmd;C:\Program Files\Git\bin;' + $env:Path
Set-Location $repo

# 当前 HEAD 的 sha
$targetSha = (git rev-parse HEAD).Substring(0, 7)

function Get-TargetRun {
  try {
    $runs = (Invoke-RestMethod -Uri 'https://api.github.com/repos/Aicq111/xintiao/actions/runs?per_page=10' -Headers $headers -TimeoutSec 60).workflow_runs
    return ($runs | Where-Object { $_.head_sha -like ($targetSha + '*') } | Select-Object -First 1)
  } catch { return $null }
}

$deadline = (Get-Date).AddHours(6)
$lastPushAt = [datetime]::MinValue
while ((Get-Date) -lt $deadline) {
  $r = Get-TargetRun
  if ($r) {
    if ($r.status -eq 'completed') {
      if ($r.conclusion -eq 'success') {
        Set-Content -Path $out -Value ("SUCCESS " + $r.html_url) -Encoding UTF8
        Write-Host ("SUCCESS " + $r.html_url)
        break
      }
      # 失败/取消：节流重投（至少间隔 5 分钟）
      if (((Get-Date) - $lastPushAt).TotalMinutes -ge 5) {
        $lastPushAt = Get-Date
        git commit --allow-empty -m 'auto retry (queue)' | Out-Null
        git push origin main 2>&1 | Out-Null
        $targetSha = (git rev-parse HEAD).Substring(0, 7)
        Write-Host ("retry pushed at " + (Get-Date -Format 'HH:mm:ss') + " for run #" + $r.run_number)
      }
    }
  }
  Start-Sleep -Seconds 150
}
if ((Get-Date) -ge $deadline) {
  Set-Content -Path $out -Value 'TIMEOUT' -Encoding UTF8
  Write-Host 'TIMEOUT'
}
