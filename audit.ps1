# ==============================================================================
# SCRIPT DE AUDITORIA DE AMBIENTE - VERSÃO FINAL (SINTAXE CORRIGIDA)
# ==============================================================================

# Configuração de Codificação
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

try {
    Write-Host "--- Iniciando Auditoria ---" -ForegroundColor Cyan
    
    $userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko)"
    $softwaresParaBuscar = @("Visual Studio", "Git", "Node.js", "Python", "Anaconda", "Docker", "Java")

    Write-Host "`n1. VERIFICANDO REGISTROS DE INSTALAÇÃO..." -ForegroundColor Cyan
    $installed = @()
    $regPaths = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($path in $regPaths) {
        $installed += Get-ItemProperty $path -ErrorAction SilentlyContinue | Select-Object DisplayName, DisplayVersion
    }

    foreach ($sw in $softwaresParaBuscar) {
        $found = $installed | Where-Object { $_.DisplayName -like "*$sw*" } | Select-Object -First 1
        if ($found) {
            Write-Host "[OK] ${sw} encontrado: $($found.DisplayVersion)" -ForegroundColor Green
        } else {
            Write-Host "[!] ${sw} não listado no registro." -ForegroundColor Yellow
        }
    }

    Write-Host "`n2. VERIFICANDO COMANDOS NO PATH (CLI)..." -ForegroundColor Cyan
    $cliTools = @("git", "node", "python")

    foreach ($tool in $cliTools) {
        $cmd = $null
        if ($tool -eq "python") {
            $cmd = Get-Command "python", "py" -ErrorAction SilentlyContinue | Select-Object -First 1
        } else {
            $cmd = Get-Command $tool -ErrorAction SilentlyContinue
        }

        if ($cmd) {
            try {
                $v = & $cmd.Name -V 2>$null | Out-String
                if ([string]::IsNullOrWhiteSpace($v)) { 
                    $v = & $cmd.Name --version 2>&1 | Out-String 
                }
                $cleanV = $v.Trim().Split("`n")[0]
                # Uso de ${} para evitar o erro de "Referência de variável inválida"
                Write-Host "[CLI] ${tool}: ${cleanV}" -ForegroundColor Gray
            } catch {
                Write-Host "[CLI] ${tool}: Erro ao ler versão." -ForegroundColor DarkGray
            }
        } else {
            # Corrigido: ${label} para o PowerShell não confundir o ':' com unidade de disco
            $label = if ($tool -eq "python") { "python/py" } else { $tool }
            Write-Host "[CLI] ${label}: Não encontrado no PATH." -ForegroundColor Red
        }
    }

} catch {
    Write-Host "`n[ERRO]: $($_.Exception.Message)" -ForegroundColor White -BackgroundColor Red
}

Write-Host "`n--- Auditoria Finalizada ---"
Write-Host "Pressione qualquer tecla para sair..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
