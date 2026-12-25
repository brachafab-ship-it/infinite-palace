param($File,$Patch)
$u=New-Object Text.UTF8Encoding($false)
$s=[IO.File]::ReadAllText($File,$u); $crlf=$s.Contains("`r`n"); if($crlf){$s=$s.Replace("`r`n","`n")}
$p=[IO.File]::ReadAllText($Patch,$u).Replace("`r`n","`n"); $n=0;$bad=0
foreach($m in [regex]::Matches($p,"(?s)@@@OLD\n(.*?)\n@@@NEW\n(.*?)\n?@@@END")){ $o=$m.Groups[1].Value;$w=$m.Groups[2].Value;$n++
 $c=([regex]::Matches($s,[regex]::Escape($o))).Count; if($c -ne 1){"BAD count=$c : "+$o.Substring(0,[Math]::Min(90,$o.Length));$bad++;continue}
 $i=$s.IndexOf($o,[StringComparison]::Ordinal); $s=$s.Substring(0,$i)+$w+$s.Substring($i+$o.Length) }
if($bad){"NOT WRITTEN";exit 1}
if($crlf){$s=$s.Replace("`n","`r`n")}; [IO.File]::WriteAllText($File,$s,$u); "applied $n"
