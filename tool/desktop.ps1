param([switch]$Build)
$ErrorActionPreference = 'Stop'
# Windows directory junctions also work on machines without Developer Mode.
$plugins = (Get-Content .flutter-plugins-dependencies -Raw | ConvertFrom-Json).plugins
foreach ($platform in 'windows','linux') {
    $dir = "$platform/flutter/ephemeral/.plugin_symlinks"
    New-Item -ItemType Directory -Force $dir | Out-Null
    foreach ($plugin in $plugins.$platform) {
        $link = Join-Path $dir $plugin.name
        if (!(Test-Path $link)) {
            New-Item -ItemType Junction -Path $link -Target ($plugin.path.Replace('\\','\')) | Out-Null
        }
    }
}
if ($Build) { flutter build windows --no-pub --release } else { flutter run --no-pub -d windows }
exit $LASTEXITCODE
