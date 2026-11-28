# Impressão RAW com guilhotina e monitor USB com dublês: nada é impresso nem cortado.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  foreach ($file in 'Domain/Constants.ps1', 'Domain/Validation.ps1', 'Domain/DiagnosticResult.ps1', 'Services/PrintService.ps1', 'Services/UsbAnalysisService.ps1', 'Services/UsbMonitorService.ps1') {
    . (Join-Path $script:root "src/windows/$file")
  }
}

Describe 'Invoke-OnsWindowsPrintBatch em RAW ESC/POS' {
  BeforeAll {
    $script:submitCalls = 0
    $script:lastBytes = @()
    $script:submit = {
      param($q, $text, $bytes, $raw, $path)
      $script:submitCalls++
      $script:lastBytes = $bytes
      if (-not $raw) { throw 'Esperava RAW nos testes de corte.' }
      'FAKE-JOB'
    }
    $script:batch = Invoke-OnsWindowsPrintBatch -Queue 'FAKE' -Count 5 -Brand 'Epson' -Model 'TM-T20' -Raw $true -Cut $true -YesCut $true -YesPrint $true -CutMode 'full' -RootPath $script:root -Submit $script:submit
  }
  It 'devolve o resultado print_batch sem alegar impressão física' {
    $script:batch.Result.id | Should -Be 'print_batch'
    $script:batch.Result.status | Should -Be 'INCONCLUSIVO'
  }
  It 'envia um único job RAW' { $script:submitCalls | Should -Be 1 }
  It 'numera até o último comprovante' { $script:batch.Receipts | Should -Match 'Impressão Número: 5' }
  It 'insere GS V 0 após cada um dos 5 comprovantes' {
    $cuts = 0
    for ($i = 0; $i -lt $script:lastBytes.Count - 2; $i++) {
      if ($script:lastBytes[$i] -eq 0x1d -and $script:lastBytes[$i + 1] -eq 0x56 -and $script:lastBytes[$i + 2] -eq 0x00) { $cuts++ }
    }
    $cuts | Should -Be 5
  }
  It 'recusa corte sem -YesCut' {
    { Invoke-OnsWindowsPrintBatch -Queue 'FAKE' -Count 2 -Brand '' -Model '' -Raw $true -Cut $true -YesCut $false -YesPrint $true -CutMode full -RootPath $script:root -Submit $script:submit } | Should -Throw
  }
  It 'recusa impressão sem -YesPrint' {
    { Invoke-OnsWindowsPrintBatch -Queue 'FAKE' -Count 1 -Brand '' -Model '' -Raw $false -Cut $false -YesCut $false -YesPrint $false -CutMode full -RootPath $script:root -Submit $script:submit } | Should -Throw
  }
}

Describe 'Invoke-OnsWindowsUsbMonitor' {
  It 'grava usb-eventos.jsonl junto do laudo' {
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('ons-test-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $temp -Force
    try {
      $report = { param($session, $items)
        $dir = Join-Path $temp 'laudo'
        $null = New-Item -ItemType Directory -Path $dir -Force
        ($items | ConvertTo-Json -Depth 8) | Set-Content -LiteralPath (Join-Path $dir 'result.json') -Encoding UTF8
        [pscustomobject]@{Folder=$dir; Summary=@{total=1}}
      }
      Invoke-OnsWindowsUsbMonitor -RootPath $script:root -Output $temp -Interval 0.2 -Samples 1 -Snapshot { @{} } -Report $report -Equipment { [pscustomobject]@{marca='Teste'} } 6>$null
      @(Get-ChildItem -LiteralPath (Join-Path $temp 'laudo') -Filter 'usb-eventos.jsonl').Count | Should -Be 1
      @(Get-ChildItem -LiteralPath (Join-Path $temp 'laudo') -Filter 'usb-resumo.json').Count | Should -Be 1
    } finally {
      Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
  }
}
