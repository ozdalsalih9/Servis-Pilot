param(
    [string]$OutputDir = ".\backups",
    [string]$ContainerName = "servispilot-postgres",
    [string]$Database = "servispilot",
    [string]$Username = "servispilot"
)

$ErrorActionPreference = "Stop"

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$outputFile = Join-Path $OutputDir "servispilot-$timestamp.sql"

docker exec $ContainerName pg_dump -U $Username -d $Database --clean --if-exists | Out-File -FilePath $outputFile -Encoding utf8

Write-Host "Backup created: $outputFile"
