# Análise e comparação USB determinísticas, validadas contra os JSON Schemas dos anexos.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/Domain/Validation.ps1')
  . (Join-Path $script:root 'src/windows/Services/UsbAnalysisService.ps1')
  $script:tmp = Join-Path ([IO.Path]::GetTempPath()) ('ons-usb-analysis-' + [guid]::NewGuid().ToString('N'))
  $null = New-Item -ItemType Directory -Path $script:tmp -Force
  $events = Join-Path $script:tmp 'usb-eventos.jsonl'
  @(
    @{time='2026-01-01T00:00:00Z'; event='INICIO'; device='Dispositivos iniciais: 1'},
    @{time='2026-01-01T00:00:01Z'; event='DESCONECTADO'; device='USB\VID_ABCD&PID_1234\SERIAL1 | Impressora USB'},
    @{time='2026-01-01T00:00:02Z'; event='CONECTADO'; device='USB\VID_ABCD&PID_1234\SERIAL1 | Impressora USB'},
    @{time='2026-01-01T00:00:03Z'; event='CONECTADO'; device='USB\VID_ABCD&PID_9999\SERIAL2 | Outra impressora'},
    @{time='2026-01-01T00:00:04Z'; event='FIM'; device='Fim'}
  ) | ForEach-Object { $_ | ConvertTo-Json -Compress } | Set-Content -LiteralPath $events -Encoding UTF8
  $initial = @{'USB\VID_ABCD&PID_1234\SERIAL1'='Impressora USB'}
  $final = @{'USB\VID_ABCD&PID_1234\SERIAL1'='Impressora USB'; 'USB\VID_ABCD&PID_9999\SERIAL2'='Outra impressora'}
  $script:summary = Join-Path $script:tmp 'usb-resumo.json'
  Write-OnsWindowsUsbAnalysis -EventsPath $events -Initial $initial -Final $final -Interval 0.5 -Samples 4 -Version '2.2.0' -Destination $script:summary
  $script:compare = Join-Path $script:tmp 'usb-comparacao.json'
  Write-OnsWindowsUsbComparison -Current $script:summary -Baseline $script:summary -Destination $script:compare
}
AfterAll { Remove-Item -LiteralPath $script:tmp -Force -Recurse -ErrorAction SilentlyContinue }

Describe 'Write-OnsWindowsUsbAnalysis' {
  It 'conta conexões, desconexões e reconexões' {
    $data = Get-Content -LiteralPath $script:summary -Raw | ConvertFrom-Json
    $data.metrics.connections | Should -Be 2
    $data.metrics.disconnections | Should -Be 1
    $data.metrics.reconnections | Should -Be 1
    $data.metrics.affectedDevices | Should -Be 2
    $data.devices.Count | Should -Be 2
  }
  It 'extrai VID:PID do PnP ID e não infere a porta' {
    $device = (Get-Content -LiteralPath $script:summary -Raw | ConvertFrom-Json).devices | Where-Object key -like '*PID_1234*'
    $device.vidPid | Should -Be 'abcd:1234'
    $device.port | Should -BeNullOrEmpty
  }
  It 'segue config/usb-summary.schema.json' {
    Test-Json -LiteralPath $script:summary -SchemaFile (Join-Path $script:root 'config/usb-summary.schema.json') | Should -BeTrue
  }
}

Describe 'Write-OnsWindowsUsbComparison' {
  It 'sessão idêntica dá delta zero' {
    $delta = (Get-Content -LiteralPath $script:compare -Raw | ConvertFrom-Json).delta
    $delta.connections | Should -Be 0; $delta.disconnections | Should -Be 0; $delta.reconnections | Should -Be 0
  }
  It 'segue config/usb-comparison.schema.json' {
    Test-Json -LiteralPath $script:compare -SchemaFile (Join-Path $script:root 'config/usb-comparison.schema.json') | Should -BeTrue
  }
  It 'recusa baseline de outro formato' {
    $bad = Join-Path $script:tmp 'baseline-invalido.json'
    '{"product":"Outro"}' | Set-Content -LiteralPath $bad -Encoding UTF8
    { Read-OnsUsbBaseline -Path $bad } | Should -Throw '*Baseline USB inválido*'
  }
}
