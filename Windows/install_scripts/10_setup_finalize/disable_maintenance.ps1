# Windows 10 runs maintenance work when the guest is idle for a few minutes and
# at certain times after the boot. If a snapshot contains such unfinished work,
# S2E repeats it in every path. This script finishes the work that is useful and
# disables the scheduled tasks. win10_maintenance.reg disables the services.

Write-Output "Cleaning up the component store"
dism.exe /Online /Cleanup-Image /StartComponentCleanup

# Tasks that are not part of the automatic maintenance but that start by
# themselves after the boot, after a logon, or when the guest is idle.
$folders = @(
    "Application Experience"
    "Customer Experience Improvement Program"
    "Data Integrity Scan"
    "Device Information"
    "DeviceDirectoryClient"
    "DirectX"
    "Feedback"
    "Flighting"
    "InstallService"
    "LanguageComponentsInstaller"
    "Management"
    "PushToInstall"
    "SettingSync"
    "Speech"
    "UpdateOrchestrator"
    "WaaSMedic"
    "Windows Error Reporting"
    "WindowsUpdate"
    "WOF"
    "Work Folders"
)

# ngen.exe needs the .NET Framework tasks to queue work, e.g., when Office is
# installed. ngen.bat does this work during the image build.
$tasks = Get-ScheduledTask -TaskPath "\Microsoft\*" | Where-Object {
    $folder = $_.TaskPath.Replace("\Microsoft\Windows\", "").Split("\")[0]
    ($folder -notin @("Windows Defender", ".NET Framework")) -and
        (($null -ne $_.Settings.MaintenanceSettings) -or ($folders -contains $folder) -or
         ($_.TaskPath -like "\Microsoft\XblGameSave\*"))
}

# Some tasks are protected and cannot be disabled here, mainly those of Windows
# Update. They do nothing when the update services are disabled.
foreach ($task in $tasks) {
    $name = $task.TaskPath + $task.TaskName
    try {
        $task | Disable-ScheduledTask -ErrorAction Stop | Out-Null
        Write-Output "Disabled $name"
    } catch {
        Write-Output "Could not disable ${name}: $_"
    }
}
