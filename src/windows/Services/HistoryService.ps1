# Histórico local de laudos: lê os relatorio.json já gravados na pasta de saída.
function Get-OnsReportHistory([string]$Output, [int]$Limit = 10) {
  if (-not (Test-Path -LiteralPath $Output -PathType Container)) { return @() }
  $files = @(Get-ChildItem -LiteralPath $Output -Filter 'relatorio.json' -File -Recurse -Depth 4 -ErrorAction SilentlyContinue |
    Sort-Object -Property @{Expression = 'LastWriteTimeUtc'; Descending = $true}, @{Expression = 'FullName'; Descending = $true} |
    Select-Object -First $Limit)
  $entries = foreach ($file in $files) {
    try { $report = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { continue }
    if ((Get-OnsMember $report 'product') -ne 'OnSiteSuite' -or $null -eq (Get-OnsMember $report 'summary')) { continue }
    $service = Get-OnsMember $report 'atendimento'
    [pscustomobject]@{
      CreatedAt = ConvertTo-OnsIsoText (Get-OnsMember $report 'createdAt')
      Ticket = [string](Get-OnsMember $service 'chamado'); Client = [string](Get-OnsMember $service 'cliente')
      Ok = $report.summary.ok; Attention = $report.summary.atencao; Failures = $report.summary.falha
      Folder = $file.DirectoryName
    }
  }
  return @($entries)
}
