# Copyright 2026 Tech Details. All rights reserved.
# Use of this file is governed by the LICENSE file at the root of this repository.

# What a Patrol case on the phone cannot do for itself. The Patrol run starts this on the PC, and a case asks it over port 5011 (patrol_test/support/pc.dart).
# The run names the phone, the file each case's line is kept in, the folder each case's record is kept in (redix-api #216), the folder the API keeps its emails in, the
# API's program, database and request log, so no path on a PC sits in the repo (redix-api #118).
param([Parameter(Mandatory)][string]$Device, [Parameter(Mandatory)][string]$Results, [Parameter(Mandatory)][string]$Records, [Parameter(Mandatory)][string]$Emails,
  [Parameter(Mandatory)][string]$Server, [Parameter(Mandatory)][string]$Database, [Parameter(Mandatory)][string]$ApiLog)
New-Item -ItemType Directory -Force $Records | Out-Null
# The app Patrol runs: always dev (redix-app #95). Its activity keeps the code's own package, redix.
$App = 'com.techdetails.redix.dev.local'
# Where in the API's request log a case started counting its calls (redix-app #122 D13).
$callsFrom = 0
# The phone's own dark mode as it was before a case first changed it, so /phone/restore puts back whatever the owner chose (redix-app #97); empty while nothing changed it.
$phoneMode = ''

function Set-PhoneMode([string]$mode) {
  if (-not $script:phoneMode) {
    $script:phoneMode = ((adb -s $Device shell cmd uimode night 2>&1) -split ':')[-1].Trim()
  }
  adb -s $Device shell cmd uimode night $mode 2>&1 | Out-Null
}

$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 5011)
$listener.Start()
while ($true) {
  $client = $listener.AcceptTcpClient()
  $stream = $client.GetStream()
  $reader = [System.IO.StreamReader]::new($stream)
  $path, $query = ($reader.ReadLine() -split ' ')[1] -split '\?', 2
  # The headers, and the body a POST sends after them, ASCII, as its length says.
  $length = 0
  while ($line = $reader.ReadLine()) { if ($line -match '^content-length: (\d+)$') { $length = [int]$Matches[1] } }
  $sent = [char[]]::new($length)
  $read = 0
  while ($read -lt $length) { $read += $reader.Read($sent, $read, $length - $read) }
  $answer = '200 OK'
  $body = ''
  switch ($path) {
    '/network/off' { adb -s $Device reverse --remove tcp:5010 2>&1 | Out-Null }
    '/network/on' { adb -s $Device reverse tcp:5010 tcp:5010 2>&1 | Out-Null }
    '/link' { adb -s $Device shell am start -a android.intent.action.VIEW -d ([uri]::UnescapeDataString($query)) $App 2>&1 | Out-Null }
    # A tap on the Add entry home-screen widget: the link straight to the app's activity, as AddEntryWidget sends it, so no link filter is asked (redix-app #86).
    '/widget' { adb -s $Device shell am start -a android.intent.action.VIEW -d ([uri]::UnescapeDataString($query)) -n "$App/redix.MainActivity" 2>&1 | Out-Null }
    '/to-downloads' {
      $name = [uri]::UnescapeDataString($query)
      adb -s $Device shell cp "/sdcard/Android/data/$App/files/$name" "/sdcard/Download/$name" 2>&1 | Out-Null
      adb -s $Device shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d "file:///sdcard/Download/$name" 2>&1 | Out-Null
    }
    '/share-in' {
      $type, $file = [uri]::UnescapeDataString($query) -split '\|', 2
      adb -s $Device shell am start -a android.intent.action.SEND -t $type --eu android.intent.extra.STREAM "file://$file" -n "$App/redix.MainActivity" 2>&1 | Out-Null
    }
    '/phone/dark' { Set-PhoneMode 'yes' }
    '/phone/light' { Set-PhoneMode 'no' }
    '/phone/restore' {
      if ($phoneMode) { adb -s $Device shell cmd uimode night $phoneMode 2>&1 | Out-Null }
      $phoneMode = ''
    }
    '/notepad/close' { adb -s $Device shell am force-stop com.huawei.notepad 2>&1 | Out-Null }
    # The app a case opened over REDIX, closed once it is in front: left open, it comes back over the app when the next case starts, and nothing is drawn under it.
    '/front/close' {
      $front = ''
      for ($tries = 0; $tries -lt 60 -and ($front -eq '' -or $front -eq $App); $tries++) {
        Start-Sleep -Milliseconds 250
        $front = [regex]::Match((adb -s $Device shell dumpsys activity activities 2>&1) -join "`n", 'ResumedActivity[:=]\s*ActivityRecord\{\S+ \S+ ([\w.]+)/').Groups[1].Value
      }
      if ($front -eq '' -or $front -eq $App) { $answer = '404 Not Found' } else { adb -s $Device shell am force-stop $front 2>&1 | Out-Null }
    }
    '/notepad/installed' { if (-not ((adb -s $Device shell pm path com.huawei.notepad 2>&1) -match '^package:')) { $answer = '404 Not Found' } }
    '/downloaded' {
      $start = [uri]::UnescapeDataString($query)
      $found = @(adb -s $Device shell "find /sdcard/Download -maxdepth 1 -name '$start*' -mmin -2" 2>&1 | Where-Object { "$_" -like '/sdcard/*' })
      if ($found.Count -eq 0) { $answer = '404 Not Found' }
      # Deleted through the media store, which owns Download: a shell rm leaves its row behind, and Android 10 then refuses the next file of that name (redix-api #76
      # row 211). The command goes to the phone's shell on its input, so the quotes around a name holding a space reach it whole.
      foreach ($file in $found) {
        "content delete --uri content://media/external/file --where `"_display_name='$(Split-Path $file -Leaf)' AND relative_path='Download/'`"" | adb -s $Device shell 2>&1 | Out-Null
      }
    }
    # The code in the last email carrying one to an address, its line CODE: and four digits, those emails taken away once read; 404 while none has come. A notice the
    # bell told carries no code (redix-api #124 D9). Only the last two minutes' are read, since other runs leave theirs.
    '/code' {
      $to = "To: $([uri]::UnescapeDataString($query))"
      $mails = @(Get-ChildItem $Emails -Filter *.txt -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-2) } | Sort-Object Name -Descending |
        Where-Object { (Get-Content $_.FullName -TotalCount 1) -eq $to -and (Get-Content $_.FullName -Raw) -match '(?m)^CODE: \d{4}$' })
      if ($mails.Count -gt 0) { $body = [regex]::Match((Get-Content $mails[0].FullName -Raw), '(?m)^CODE: (\d{4})$').Groups[1].Value }
      if ($body) { $mails | Remove-Item } else { $answer = '404 Not Found' }
    }
    # Keeps a setting, key=value, in the API's database through the program's own settings import, as setup.sh keeps an instance's (redix-app #129); /config answers it
    # at once. The program is named the Dev instance every Patrol run is on, since it refuses to start without one (redix-api 1.2.1).
    '/setting' {
      $env:REDIX_Environment = 'Dev'
      $env:REDIX_Database__Path = $Database
      "REDIX_$([uri]::UnescapeDataString($query))" | & $Server settings import 2>&1 | Out-Null
      if ($LASTEXITCODE -ne 0) { $answer = '500 Internal Server Error' }
    }
    # A case's record, base64 of its JSON, kept as Allure's results keep a case, with the phone's screen as the case ended beside it, named where {uuid} stands; the
    # picture taken on the phone is deleted there (redix-api #216).
    '/case' {
      $id = [guid]::NewGuid().ToString()
      adb -s $Device shell screencap -p /sdcard/redix-case.png 2>&1 | Out-Null
      adb -s $Device pull /sdcard/redix-case.png (Join-Path $Records "$id-attachment.png") 2>&1 | Out-Null
      adb -s $Device shell rm /sdcard/redix-case.png 2>&1 | Out-Null
      $record = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String([string]::new($sent))).Replace('{uuid}', $id)
      [System.IO.File]::WriteAllText((Join-Path $Records "$id-result.json"), $record)
    }
    '/note' { Add-Content -Path $Results -Value ([uri]::UnescapeDataString($query)) -Encoding UTF8 }
    # Counting a case's API calls starts at the log's end (redix-app #122 D13).
    '/calls/mark' { $callsFrom = (Get-Item $ApiLog).Length }
    # The calls one user made since the mark, "METHOD route" a line, in the order the API answered them, read from the log the API is still writing.
    '/calls' {
      $user = [uri]::UnescapeDataString($query)
      $file = [System.IO.File]::Open($ApiLog, 'Open', 'Read', 'ReadWrite')
      $file.Position = $callsFrom
      $lines = [System.IO.StreamReader]::new($file).ReadToEnd() -split "`n"
      $file.Close()
      $body = ($lines | Where-Object { $_ -like '*"msg":"request"*' } | ForEach-Object { $_ | ConvertFrom-Json } | Where-Object { $_.userId -eq $user } |
        ForEach-Object { "$($_.method) $($_.route)" }) -join "`n"
    }
    default { $answer = '404 Not Found' }
  }
  $bytes = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 $answer`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n$body")
  $stream.Write($bytes, 0, $bytes.Length)
  $client.Close()
}
