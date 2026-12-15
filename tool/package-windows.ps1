param([string]$Bundle = 'build/windows/x64/runner/Release')
$ErrorActionPreference = 'Stop'
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'No Visual C++ installation found' }
$runtime = Get-ChildItem "$vs/VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT" -Directory |
    Sort-Object FullName -Descending | Select-Object -First 1
if (!$runtime) { throw 'MSVC x64 runtime not found' }
Copy-Item -Path "$($runtime.FullName)/*.dll" -Destination $Bundle
foreach ($file in 'sudoaptku.exe','flutter_windows.dll','msvcp140.dll','vcruntime140.dll','data/icudtl.dat','data/app.so','data/flutter_assets/assets/puzzles.json') {
    if (!(Test-Path -LiteralPath (Join-Path $Bundle $file))) { throw "Missing $file" }
}
Compress-Archive -Path "$Bundle/*" -DestinationPath Sudoaptku-v0.2.1-windows-x64.zip -Force
