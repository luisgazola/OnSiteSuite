# ReportService Windows: templates compartilhados (src/templates/report) e laudo completo.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/App/Bootstrap.ps1')
  $script:tmp = Join-Path ([IO.Path]::GetTempPath()) ('ons-report-' + [guid]::NewGuid().ToString('N'))
  $null = New-Item -ItemType Directory -Path $script:tmp -Force
}
AfterAll { Remove-Item -LiteralPath $script:tmp -Recurse -Force -ErrorAction SilentlyContinue }

Describe 'ConvertTo-OnsTemplateText' {
  BeforeAll { $script:template = 'A={{a}} B={{b}} R={{{raw}}} X={{faltando}}' }
  It 'escapa no HTML' {
    ConvertTo-OnsTemplateText -Template $script:template -Fields @{a='<b>'; b='x & y'} -Mode html -Raw @{raw='<i>ok</i>'} |
      Should -BeExactly 'A=&lt;b&gt; B=x &amp; y R=<i>ok</i> X='
  }
  It 'mantém texto puro sem escape' {
    ConvertTo-OnsTemplateText -Template $script:template -Fields @{a='<b>'; b='x & y'} -Mode text | Should -BeExactly 'A=<b> B=x & y R= X='
  }
  It 'substitui numa única passada' {
    ConvertTo-OnsTemplateText -Template $script:template -Fields @{a='{{b}}'; b='segredo'} -Mode text | Should -BeExactly 'A={{b}} B=segredo R= X='
  }
  It 'converte números em texto' {
    ConvertTo-OnsTemplateText -Template $script:template -Fields @{a=3; b=$true} -Mode text | Should -BeExactly 'A=3 B=true R= X='
  }
}

Describe 'Write-OnsWindowsReport' {
  BeforeAll {
    $results = @(
      (New-OnsWindowsResult -Id 'system' -Title 'Sistema <x>' -Status 'FALHA' -Summary 'resumo & falha' -Evidence "linha 1`n<script>alert(1)</script>" -Recommendations @('trocar <peça>')),
      (New-OnsWindowsResult -Id 'memory' -Title 'Memória' -Status 'OK' -Summary 'ok')
    )
    $equipment = [pscustomobject]@{sistemaOperacional='T'; numeroSerie='N1'; serviceTag='ST'; marca='Marca & Cia'; modelo='M'; tipo='Desktop'; processador='P'; memoria='8 GiB'; armazenamento='SSD'}
    $session = [pscustomobject]@{RootPath=$script:root; Output=$script:tmp; Client='{{host}}'; Ticket='CH-1'; Technician='Técnico'; Serial='SER9'; Online=$false; Version='2.2.0'; Equipment=$equipment}
    $script:report = Write-OnsWindowsReport -Session $session -Results $results
    $script:html = Get-Content -Raw -Encoding UTF8 (Join-Path $script:report.Folder 'relatorio.html')
    $script:txt = Get-Content -Raw -Encoding UTF8 (Join-Path $script:report.Folder 'relatorio.txt')
    $script:json = Join-Path $script:report.Folder 'relatorio.json'
  }
  It 'não deixa marcações (só o nome literal do cliente)' {
    ([regex]::Matches($script:html, '\{\{')).Count | Should -Be 1
    ([regex]::Matches($script:txt, '\{\{')).Count | Should -Be 1
    $script:html | Should -BeLike '*Cliente: {{host}}<br>*'
  }
  It 'escapa HTML de títulos e evidências' {
    $script:html | Should -BeLike '*<h2>Sistema &lt;x&gt;</h2>*'
    $script:html | Should -BeLike '*&lt;script&gt;alert(1)&lt;/script&gt;*'
    $script:html | Should -Not -BeLike '*<script>alert(1)</script>*'
  }
  It 'gera o mesmo cabeçalho do Linux' {
    $script:html | Should -BeLike '*<span class="tag FALHA">FALHA</span>*'
    $script:html | Should -BeLike '*Falhas: 1*'
    $script:html | Should -BeLike '*Serial informado: SER9*'
    $script:html | Should -BeLike '*Excelsior Soluções em Tecnologia*'
    ([regex]::Matches($script:html, '<section>')).Count | Should -Be 2
  }
  It 'gera o TXT na mesma estrutura do Linux' {
    $script:txt | Should -BeLike '*Serial: N1 | Service Tag: ST*'
    $script:txt | Should -BeLike '*`[FALHA`] Sistema <x>*'
    $script:txt | Should -BeLike '*<script>alert(1)</script>*'
    $script:txt | Should -BeLike '*Resumo: 2 testes · OK 1 · Atenção 0 · Falhas 1*'
  }
  It 'mantém o contrato JSON 2.0' {
    $data = Get-Content -Raw -Encoding UTF8 $script:json | ConvertFrom-Json
    $data.summary.total | Should -Be 2
    $data.summary.falha | Should -Be 1
    $data.atendimento.cliente | Should -BeExactly '{{host}}'
    Test-Json -LiteralPath $script:json -SchemaFile (Join-Path $script:root 'config/report.schema.json') | Should -BeTrue
  }
}
