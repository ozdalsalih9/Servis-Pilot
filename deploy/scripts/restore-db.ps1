param(
    [Parameter(Mandatory = $true)]
    [string]$BackupFile,
    [string]$ContainerName = "servispilot-postgres",
    [string]$Database = "servispilot",
    [string]$Username = "servispilot"
)

$ErrorActionPreference = "Stop"

if (!(Test-Path $BackupFile))
{
    throw "Backup file not found: $BackupFile"
}

Get-Content -Raw $BackupFile | docker exec -i $ContainerName psql -U $Username -d $Database

Write-Host "Restore completed from: $BackupFile"
