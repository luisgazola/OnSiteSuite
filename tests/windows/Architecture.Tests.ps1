# Service Layer Windows com dublês: catálogo, diagnóstico, contrato do laudo e escape de HTML.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/App/Bootstrap.ps1')
  $script:catalog = @(Get-OnsCatalog -RootPath $script:root)
}

Describe 'Resolve-OnsTests' {
  It 'resolve uma lista explícita' {
    @(Resolve-OnsTests -Catalog $script:catalog -Tests 'system,memory' -All $false) | Should -Be @('system', 'memory')
  }
  It 'recusa ID desconhecido' {
    { Resolve-OnsTests -Catalog $script:catalog -Tests 'system,inexistente' -All $false } | Should -Throw '*desconhecido*'
  }
  It 'recusa lista malformada' {
    { Resolve-OnsTests -Catalog $script:catalog -Tests 'system,' -All $false } | Should -Throw '*inválida*'
  }
}

Describe 'Invoke-OnsDiagnostics e Write-OnsWindowsReport' {
  BeforeAll {
    $probe = {
      param($id, $title, $opt)
      if ($id -eq 'memory') { throw 'Erro simulado' }
      New-OnsWindowsResult -Id $id -Title $title -Status 'OK' -Summary 'Mock' -Evidence '<script>alert(1)</script>'
    }
    $options = [pscustomobject]@{Online=$false; NonInteractive=$true; Symptom=''; RootPath=$script:root}
    $script:results = @(Invoke-OnsDiagnostics -Ids @('system', 'memory') -Catalog $script:catalog -Probe $probe -Progress { param($id, $title) } -Options $options)
    $script:temporary = Join-Path ([IO.Path]::GetTempPath()) ('ons-test-' + [guid]::NewGuid().ToString('N'))
    $equipment = [pscustomobject]@{
      sistemaOperacional='Windows Teste'; numeroSerie='S123'; serviceTag='Não identificado'; marca='Excelsior'
      modelo='Virtual'; tipo='Desktop'; processador='Mock'; memoria='16 GiB'; armazenamento='NVMe virtual'
    }
    $session = [pscustomobject]@{
      RootPath=$script:root; Output=$script:temporary; Client='<script>alert(1)</script>'; Ticket='CH123'
      Technician='Teste'; Serial=''; Online=$false; Version='2.2.0'; Equipment=$equipment
    }
    $script:report = Write-OnsWindowsReport -Session $session -Results $script:results
  }
  AfterAll { Remove-Item -LiteralPath $script:temporary -Recurse -Force -ErrorAction SilentlyContinue }

  It 'converte exceção do coletor em INCONCLUSIVO' {
    $script:results.status | Should -Be @('OK', 'INCONCLUSIVO')
  }
  It 'grava o contrato JSON 2.0' {
    $data = Get-Content -Raw -Encoding UTF8 (Join-Path $script:report.Folder 'relatorio.json') | ConvertFrom-Json
    $data.schemaVersion | Should -Be '2.0'
    $data.version | Should -Be '2.2.0'
    $data.summary.total | Should -Be 2
  }
  It 'segue config/report.schema.json' {
    Test-Json -LiteralPath (Join-Path $script:report.Folder 'relatorio.json') -SchemaFile (Join-Path $script:root 'config/report.schema.json') | Should -BeTrue
  }
  It 'escapa HTML vindo de campos livres e evidências' {
    $html = Get-Content -Raw -Encoding UTF8 (Join-Path $script:report.Folder 'relatorio.html')
    $html | Should -Not -BeLike '*<script>alert(1)</script>*'
    $html | Should -BeLike '*&lt;script&gt;*'
  }
}
