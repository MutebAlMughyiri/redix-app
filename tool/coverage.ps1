# Copyright 2026 Tech Details. All rights reserved.
# Use of this file is governed by the LICENSE file at the root of this repository.

# The app's coverage under REDIX's one rule (redix-app #117): the share of lib's hand-written lines the tests run, the generated word getters left
# out, as a report in coverage/report/index.html and a summary printed here. The nightly Patrol run gives the folder holding its groups' lcov files
# and the floor, which only rises, and fails below it; on the PC, with neither, it is the widget tests' share alone. Flutter measures
# (flutter test --coverage); ReportGenerator, from the repo's tool manifest, merges the files and reads them. Flutter measures only the files a test
# loads, so for the measurement alone a test loading every file of lib is written and then deleted: a file no test opens counts at 0%
# instead of being left out of the report.
param([string]$Patrol, [double]$Floor = 0)
$root = Split-Path $PSScriptRoot
Set-Location $root
Remove-Item coverage -Recurse -Force -ErrorAction SilentlyContinue
$every = Join-Path $root 'test/every_file_coverage_test.dart'
$imports = Get-ChildItem lib -Recurse -Filter *.dart | Where-Object { -not (Select-String -Path $_.FullName -Pattern '^part of ' -Quiet) } | ForEach-Object -Begin { $n = 0 } -Process {
  $n++
  "import 'package:redix/$((Resolve-Path -Relative $_.FullName -RelativeBasePath (Join-Path $root 'lib')).Substring(2).Replace('\', '/'))' as file$n;"
}
$notice = Get-Content lib/main.dart -TotalCount 3
Set-Content -Path $every -Encoding utf8 -Value ($notice + '// Written by tool/coverage.ps1 for one measurement, then deleted: it loads every file of lib.' + $imports + '' + 'void main() {}')
try {
  flutter test --coverage 2>&1 | Select-Object -Last 1
  $failed = $LASTEXITCODE
} finally {
  Remove-Item $every -Force
}
if ($failed) { exit $failed }
if ($Patrol) { Copy-Item (Join-Path $Patrol '*') coverage -Recurse }
# Each run names a file by its own machine's folders, Patrol's by the package the phone knows it as, and one file must be one line of the report.
$reports = Get-ChildItem coverage -Recurse -Filter *.info
foreach ($report in $reports) { (Get-Content $report) -replace '^SF:((.*[\\/])?lib[\\/]|package:redix/)', 'SF:lib/' | Set-Content $report }
dotnet tool restore | Out-Null
dotnet tool run reportgenerator "-reports:$($reports.FullName -join ';')" "-sourcedirs:$root" '-targetdir:coverage/report' '-reporttypes:Html;TextSummary;MarkdownSummaryGithub' '-title:REDIX app' '-filefilters:-*.g.dart' | Out-Null
$summary = Get-Content coverage/report/Summary.txt | Select-Object -First 12
$summary
$share = [double]($summary | Select-String 'Line coverage: ([\d.]+)%').Matches.Groups[1].Value
if ($share -lt $Floor) { "The tests run $share% of the app, below its floor of $Floor%."; exit 1 }
