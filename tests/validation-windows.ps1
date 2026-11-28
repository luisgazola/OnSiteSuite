# Testes unitários das regras de validação Windows (Domain/Validation.ps1), puras e sem I/O.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
. (Join-Path $root 'src/windows/Domain/Validation.ps1')
$failures = New-Object 'System.Collections.Generic.List[string]'
$total = 0
function Assert-That([string]$Description, [bool]$Condition) {
  $script:total++
  if (-not $Condition) { $script:failures.Add($Description) }
}

# Fila: Windows aceita espaços (ex.: 'Minha Impressora'), mas não metacaracteres.
Assert-That 'fila simples'          (Test-OnsPrintQueueName 'FILA_TESTE')
Assert-That 'fila com espaço'       (Test-OnsPrintQueueName 'Minha Impressora')
Assert-That 'fila vazia'            (-not (Test-OnsPrintQueueName ''))
Assert-That 'fila com ponto-vírgula' (-not (Test-OnsPrintQueueName 'fila;rm'))
Assert-That 'fila com barra'        (-not (Test-OnsPrintQueueName '..\fila'))
Assert-That 'fila só espaços'       (-not (Test-OnsPrintQueueName '   '))

Assert-That 'quantidade 1'          (Test-OnsPrintCount 1)
Assert-That 'quantidade 100'        (Test-OnsPrintCount 100)
Assert-That 'quantidade 0'          (-not (Test-OnsPrintCount 0))
Assert-That 'quantidade 101'        (-not (Test-OnsPrintCount 101))

Assert-That 'amostras 0'            (Test-OnsUsbSamples 0)
Assert-That 'amostras 100000'       (Test-OnsUsbSamples 100000)
Assert-That 'amostras -1'           (-not (Test-OnsUsbSamples -1))
Assert-That 'amostras 100001'       (-not (Test-OnsUsbSamples 100001))

Assert-That 'intervalo 0.2'         (Test-OnsUsbInterval 0.2)
Assert-That 'intervalo 60'          (Test-OnsUsbInterval 60)
Assert-That 'intervalo 0.19'        (-not (Test-OnsUsbInterval 0.19))
Assert-That 'intervalo 60.01'       (-not (Test-OnsUsbInterval 60.01))

Assert-That 'corte full'            (Test-OnsCutMode 'full')
Assert-That 'corte partial'         (Test-OnsCutMode 'partial')
Assert-That 'corte inválido'        (-not (Test-OnsCutMode 'half'))

Assert-That 'lista simples'         (Test-OnsTestList 'system')
Assert-That 'lista composta'        (Test-OnsTestList 'system,cpu,usb_monitor')
Assert-That 'lista com espaços'     (Test-OnsTestList 'system, cpu')
Assert-That 'lista vazia'           (-not (Test-OnsTestList ''))
Assert-That 'vírgula final'         (-not (Test-OnsTestList 'system,'))
Assert-That 'vírgula dupla'         (-not (Test-OnsTestList 'system,,cpu'))
Assert-That 'id maiúsculo'          (-not (Test-OnsTestList 'System'))

# Mesma normalização de sintoma do Linux (Domain/Validation.sh).
Assert-That 'sintoma canônico'      ((ConvertTo-OnsSymptomKey 'sem_internet') -ceq 'sem_internet')
Assert-That 'sintoma natural'       ((ConvertTo-OnsSymptomKey '  Notebook   Lento ') -ceq 'notebook_lento')
Assert-That 'sintoma com hífen'     ((ConvertTo-OnsSymptomKey 'Sem-Internet') -ceq 'sem_internet')
Assert-That 'alias lentidão'        ((ConvertTo-OnsSymptomKey 'Lentidão') -ceq 'notebook_lento')
Assert-That 'alias wifi'            ((ConvertTo-OnsSymptomKey 'WiFi') -ceq 'sem_internet')
Assert-That 'bateria'               ((ConvertTo-OnsSymptomKey 'Bateria') -ceq 'bateria')
Assert-That 'metacaracteres'        ((ConvertTo-OnsSymptomKey 'x$;y') -ceq 'x_y')

if ($failures.Count -gt 0) {
  $failures | ForEach-Object { Write-Host "FALHOU: $_" -ForegroundColor Red }
  throw "validações Windows: $($failures.Count) de $total asserções falharam."
}
Write-Host "OK: validações de domínio Windows ($total asserções)." -ForegroundColor Green
