# Montagem dos comandos de PowerShell 7 e CMD para o monitor USB, sem abrir janela.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/Adapters/WindowsTerminalAdapter.ps1')
  # Fora do Windows não existe pwsh.exe: o dublê permite verificar só a montagem dos argumentos.
  if (-not $IsWindows) { function pwsh.exe { throw 'dublê: não deve ser executado' } }
  $script:specialOutput = "C:\Temp\Teste com espaços & 'aspas'"
}

Describe 'New-OnsWindowsUsbLaunch' {
  It 'codifica o worker para <Terminal>' -ForEach @(@{Terminal='PowerShell'}, @{Terminal='CMD'}) {
    $launch = New-OnsWindowsUsbLaunch -RootPath $script:root -Output $script:specialOutput -Interval 0.5 -Samples 3 -Terminal $Terminal
    $launch.Terminal | Should -Be $Terminal
    $decoded = [Text.Encoding]::Unicode.GetString([Convert]::FromBase64String($launch.EncodedCommand))
    $decoded | Should -BeLike '*OnSiteSuite.ps1*-UsbMonitorWorker*'
    $decoded | Should -BeLike '*-UsbInterval 0.5 -UsbSamples 3*'
    $decoded | Should -BeLike "*''aspas''*"
    $launch.ArgumentList | Should -Match ([regex]::Escape($launch.EncodedCommand))
  }
  It 'usa cmd.exe com /d /c no modo CMD' {
    $launch = New-OnsWindowsUsbLaunch -RootPath $script:root -Output '' -Interval 1 -Samples 0 -Terminal 'CMD'
    $launch.FilePath | Should -Match 'cmd.exe$'
    $launch.ArgumentList | Should -Match '^/d /c pwsh.exe'
  }
  It 'Auto segue ONS_USB_TERMINAL e o explícito prevalece' {
    $previous = $env:ONS_USB_TERMINAL
    try {
      $env:ONS_USB_TERMINAL = 'CMD'
      (New-OnsWindowsUsbLaunch -RootPath $script:root -Output '' -Interval 1 -Samples 0 -Terminal 'Auto').Terminal | Should -Be 'CMD'
      (New-OnsWindowsUsbLaunch -RootPath $script:root -Output '' -Interval 1 -Samples 0 -Terminal 'PowerShell').Terminal | Should -Be 'PowerShell'
    } finally { $env:ONS_USB_TERMINAL = $previous }
  }
}
