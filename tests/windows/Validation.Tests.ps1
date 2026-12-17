# Regras de validação Windows (src/windows/Domain/Validation.ps1): puras, sem I/O.
BeforeAll {
  Set-StrictMode -Version Latest
  . (Join-Path $PSScriptRoot '../../src/windows/Domain/Validation.ps1')
}

Describe 'Test-OnsPrintQueueName' {
  It 'aceita <Name>' -ForEach @(@{Name='FILA_TESTE'}, @{Name='Minha Impressora'}, @{Name='epson.tm-t20'}) {
    Test-OnsPrintQueueName $Name | Should -BeTrue
  }
  It 'recusa <Description>' -ForEach @(
    @{Description='vazio'; Name=''}, @{Description='só espaços'; Name='   '},
    @{Description='ponto-vírgula'; Name='fila;rm'}, @{Description='barra'; Name='..\fila'}) {
    Test-OnsPrintQueueName $Name | Should -BeFalse
  }
}

Describe 'limites numéricos' {
  It 'quantidade <Count> é <Expected>' -ForEach @(
    @{Count=1; Expected=$true}, @{Count=100; Expected=$true}, @{Count=0; Expected=$false}, @{Count=101; Expected=$false}) {
    Test-OnsPrintCount $Count | Should -Be $Expected
  }
  It 'amostras <Samples> é <Expected>' -ForEach @(
    @{Samples=0; Expected=$true}, @{Samples=100000; Expected=$true}, @{Samples=-1; Expected=$false}, @{Samples=100001; Expected=$false}) {
    Test-OnsUsbSamples $Samples | Should -Be $Expected
  }
  It 'intervalo <Seconds> é <Expected>' -ForEach @(
    @{Seconds=0.2; Expected=$true}, @{Seconds=60; Expected=$true}, @{Seconds=0.19; Expected=$false}, @{Seconds=60.01; Expected=$false}) {
    Test-OnsUsbInterval $Seconds | Should -Be $Expected
  }
}

Describe 'Test-OnsCutMode' {
  It 'aceita full e partial' { Test-OnsCutMode 'full' | Should -BeTrue; Test-OnsCutMode 'partial' | Should -BeTrue }
  It 'recusa outros valores' { Test-OnsCutMode 'half' | Should -BeFalse; Test-OnsCutMode 'FULL' | Should -BeFalse }
}

Describe 'Test-OnsTestList' {
  It 'aceita <Tests>' -ForEach @(@{Tests='system'}, @{Tests='system,cpu,usb_monitor'}, @{Tests='system, cpu'}) {
    Test-OnsTestList $Tests | Should -BeTrue
  }
  It 'recusa <Tests>' -ForEach @(@{Tests=''}, @{Tests='system,'}, @{Tests='system,,cpu'}, @{Tests='System'}) {
    Test-OnsTestList $Tests | Should -BeFalse
  }
}

Describe 'ConvertTo-OnsSymptomKey' {
  It '"<Text>" vira <Expected>' -ForEach @(
    @{Text='sem_internet'; Expected='sem_internet'}, @{Text='  Notebook   Lento '; Expected='notebook_lento'},
    @{Text='Sem-Internet'; Expected='sem_internet'}, @{Text='Lentidão'; Expected='notebook_lento'},
    @{Text='WiFi'; Expected='sem_internet'}, @{Text='Bateria'; Expected='bateria'}, @{Text='x$;y'; Expected='x_y'},
    @{Text='Impressora'; Expected='sem_impressao'}, @{Text='Não imprime'; Expected='sem_impressao'},
    @{Text='Sem som'; Expected='sem_audio'}, @{Text='Áudio'; Expected='sem_audio'},
    @{Text='Tela'; Expected='tela_com_problema'}, @{Text='Vídeo'; Expected='tela_com_problema'},
    @{Text='Sem espaço'; Expected='disco_cheio'}, @{Text='Disco Cheio'; Expected='disco_cheio'}) {
    ConvertTo-OnsSymptomKey $Text | Should -BeExactly $Expected
  }
}

Describe 'Test-OnsProfileId' {
  It 'aceita <Id>' -ForEach @(@{Id='rapido'}, @{Id='pdv_termica'}, @{Id=('a' * 32)}) {
    Test-OnsProfileId $Id | Should -BeTrue
  }
  It 'recusa "<Id>"' -ForEach @(@{Id=''}, @{Id='Notebook'}, @{Id='meu perfil'}, @{Id='1rapido'}, @{Id=('a' * 33)}) {
    Test-OnsProfileId $Id | Should -BeFalse
  }
}

Describe 'Test-OnsSessionText' {
  It 'aceita texto vazio, acentuado e com 200 caracteres' {
    Test-OnsSessionText '' | Should -BeTrue
    Test-OnsSessionText 'Padaria São João & Cia' | Should -BeTrue
    Test-OnsSessionText ('x' * 200) | Should -BeTrue
  }
  It 'recusa texto longo ou com caracteres de controle' {
    Test-OnsSessionText ('x' * 201) | Should -BeFalse
    Test-OnsSessionText "linha`noutra" | Should -BeFalse
    Test-OnsSessionText "$([char]27)[31mvermelho" | Should -BeFalse
  }
}
