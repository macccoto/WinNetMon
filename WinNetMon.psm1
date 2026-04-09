$PrivateScripts = Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter '*.ps1' -ErrorAction SilentlyContinue
$PublicScripts  = Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public') -Filter '*.ps1' -ErrorAction SilentlyContinue

foreach ($s in @($PrivateScripts + $PublicScripts)) {
    . $s.FullName
}

Export-ModuleMember -Function $PublicScripts.BaseName
