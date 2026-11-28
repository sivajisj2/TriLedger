$ErrorActionPreference = 'Continue'
$commands = 'git','docker','cargo','rustc','go','node','npm','forge','terraform','kubectl','helm'
foreach ($name in $commands) {
  $cmd = Get-Command $name -ErrorAction SilentlyContinue
  if ($cmd) { Write-Output ("OK   {0}: {1}" -f $name, $cmd.Source) }
  else { Write-Output ("MISS {0}" -f $name) }
}
if (Get-Command docker -ErrorAction SilentlyContinue) { docker compose version }
