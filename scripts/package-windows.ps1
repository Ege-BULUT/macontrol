# Packs mctl.exe with the Swift libraries it needs into dist\mctl-<version>-windows-x86_64.zip.
#
#   pwsh scripts\package-windows.ps1
#
# Needs what building needs (docs/WINDOWS.md). The version is the one in scripts/bundle-app.sh.
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot\.."
$version = (Select-String -Path scripts\bundle-app.sh -Pattern '^VERSION="(.+)"').Matches[0].Groups[1].Value
swift build -c release --product mctl
if ($LASTEXITCODE) { exit 1 }
$bin = swift build -c release --show-bin-path
$name = "mctl-$version-windows-x86_64"
$out = "dist\$name"
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory $out | Out-Null
Copy-Item "$bin\mctl.exe" $out
# mctl.exe reads its own number from it, to know a newer release.
Set-Content "$out\version.txt" $version
# The cleanup catalog: a folder beside the program, .resources or .bundle depending on the build system.
$catalog = Get-ChildItem $bin -Directory -Filter 'macontrol_Cleaner.*' | Where-Object Extension -in '.resources', '.bundle'
if (-not $catalog) { Get-ChildItem $bin | Format-Table Name; throw 'no catalog folder found' }
Copy-Item -Recurse $catalog.FullName $out
Copy-Item -Recurse skills, docs\licenses $out
Copy-Item LICENSE, THIRD_PARTY_NOTICES.md, docs\WINDOWS.md $out

# The libraries it names, the ones those name, and so on; Windows has the rest.
$runtime = Split-Path (where.exe swiftCore.dll | Select-Object -First 1)
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$dumpbin = & $vswhere -latest -products * -find 'VC\Tools\MSVC\**\bin\Hostx64\x64\dumpbin.exe' | Select-Object -Last 1
$waiting = [Collections.Generic.Queue[string]]::new()
$waiting.Enqueue("$out\mctl.exe")
while ($waiting.Count) {
    foreach ($line in (& $dumpbin /nologo /dependents $waiting.Dequeue())) {
        $library = $line.Trim()
        if ($library -like '*.dll' -and (Test-Path "$runtime\$library") -and -not (Test-Path "$out\$library")) {
            Copy-Item "$runtime\$library" $out
            $waiting.Enqueue("$out\$library")
        }
    }
}
if (-not (Test-Path "$out\swiftCore.dll")) { throw 'no Swift libraries found' }
Compress-Archive $out "dist\$name.zip" -Force
Get-ChildItem $out | Format-Table Name, Length
Get-FileHash "dist\$name.zip" | Format-List Hash, Path
