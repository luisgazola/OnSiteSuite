# Adaptadores Windows com CIM simulado. Dublês como funções (não Mock do Pester), porque
# Get-CimInstance e Get-PhysicalDisk só existem no Windows e o Mock exige o comando original.
BeforeAll {
  Set-StrictMode -Version Latest
  $script:root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
  . (Join-Path $script:root 'src/windows/App/Bootstrap.ps1')
  function Get-CimInstance {
    param([string]$ClassName, [string]$Filter, [string]$ErrorAction)
    switch ($ClassName) {
      'Win32_ComputerSystem' { return [pscustomobject]@{Manufacturer='MockCorp'; Model='Model 1'; TotalPhysicalMemory=17179869184} }
      'Win32_BIOS' { return [pscustomobject]@{SerialNumber='ABC123'; SMBIOSBIOSVersion='1.0'} }
      'Win32_OperatingSystem' { return [pscustomobject]@{Caption='Windows Test'; Version='10.0'; TotalVisibleMemorySize=16000; FreePhysicalMemory=8000} }
      'Win32_Processor' { return [pscustomobject]@{Name='Mock CPU'; NumberOfCores=4; LoadPercentage=25} }
      'Win32_LogicalDisk' { return [pscustomobject]@{DeviceID='C:'; Size=107374182400; FreeSpace=53687091200} }
      'Win32_Battery' { return [pscustomobject]@{EstimatedChargeRemaining=80; EstimatedRunTime=90; BatteryStatus=2} }
      'Win32_PnPEntity' { return @([pscustomobject]@{Name='OK'; DeviceID='A'; ConfigManagerErrorCode=0}, [pscustomobject]@{Name='Falha'; DeviceID='B'; ConfigManagerErrorCode=10}) }
      default { throw "Consulta inesperada: $ClassName" }
    }
  }
  function Get-PhysicalDisk { [pscustomobject]@{FriendlyName='Mock Disk'; MediaType='SSD'; Size=107374182400; HealthStatus='Healthy'; OperationalStatus='OK'} }
  function Get-Process { @() }
}

Describe 'coletores sobre CIM' {
  It 'Get-OnsHardwareSnapshot' {
    $h = Get-OnsHardwareSnapshot
    $h.CPU | Should -Be 'Mock CPU'; $h.Serial | Should -Be 'ABC123'; $h.RAM_GB | Should -Be 16
  }
  It 'Get-OnsPerformanceSnapshot' {
    $p = Get-OnsPerformanceSnapshot
    $p.CpuUsoPercent | Should -Be 25; $p.RamUsoPercent | Should -Be 50
  }
  It 'Get-OnsStorageSnapshot' {
    $s = Get-OnsStorageSnapshot
    @($s.Volumes).Count | Should -Be 1; $s.Volumes[0].LivrePercent | Should -Be 50
  }
  It 'Get-OnsBatterySnapshot' {
    $b = Get-OnsBatterySnapshot
    $b.Presente | Should -BeTrue; $b.CargaPercent | Should -Be 80
  }
  It 'Get-OnsDriverIssues lista só dispositivos com erro' {
    $issues = @(Get-OnsDriverIssues)
    $issues.Count | Should -Be 1; $issues[0].ConfigManagerErrorCode | Should -Be 10
  }
}

Describe 'Invoke-OnsWindowsProbe' {
  It 'respeita o contrato para <Id>' -ForEach @(@{Id='system'}, @{Id='cpu'}, @{Id='memory'}, @{Id='storage'}, @{Id='battery'}, @{Id='drivers'}) {
    $result = Invoke-OnsWindowsProbe -Id $Id -Title $Id -Online:$false -NonInteractive:$true -Symptom '' -RootPath $script:root -ChecklistPrompt { param($items) }
    $result.id | Should -Be $Id
    $result.status | Should -BeIn @('OK', 'ATENCAO', 'INCONCLUSIVO', 'NAO_SUPORTADO', 'FALHA')
  }
  It 'gera o fluxo de troubleshooting a partir de texto natural' {
    $flow = Invoke-OnsWindowsProbe -Id 'troubleshooting' -Title 'Troubleshooting' -Online:$false -NonInteractive:$true -Symptom 'Sem Internet' -RootPath $script:root -ChecklistPrompt { param($items) }
    $flow.status | Should -Be 'INCONCLUSIVO'
    $flow.summary | Should -BeLike '*sem_internet*'
    $flow.evidence.details.Length | Should -BeGreaterThan 15
  }
}
