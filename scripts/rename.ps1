<#
 * @file rename.ps1
 * @author Xein
 * @date 28 Nov 2026
 * @brief Renames the template to your extension, then deletes both rename scripts
 *
 * usage: ./scripts/rename.ps1 -Id <id> -Namespace <namespace> -Name "<Name>" [-Author "Author"]
 *   Id         unique extension id, e.g. com.yourname.weather
 *   Namespace  C++ namespace and Lua table, e.g. weather (also gives WEATHER_API)
 *   Name       display name, e.g. "Weather"; its letters and digits name the C# extension class (WeatherExtension)
#>

param(
	[Parameter(Mandatory = $true, Position = 0)][string]$Id,
	[Parameter(Mandatory = $true, Position = 1)][string]$Namespace,
	[Parameter(Mandatory = $true, Position = 2)][string]$Name,
	[Parameter(Position = 3)][string]$Author = ""
)
$ErrorActionPreference = "Stop"

if ($Id -cnotmatch '^[a-z0-9._-]+$') { throw "'$Id' is not a valid id: lowercase letters, digits, '.', '_' and '-'" }
if ($Namespace -cnotmatch '^[a-z][a-z0-9_]*$') { throw "'$Namespace' is not a valid namespace: a lowercase identifier" }
if ($Namespace -eq "example") { throw "choose a different namespace than 'example'" }

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
if (-not (Test-Path "src/example")) { throw "src/example not found, the template was already renamed" }

$macro = $Namespace.ToUpper() + "_API"
# C# identifier from the display name: letters and digits only, first letter upper case
$pascal = ($Name -replace '[^A-Za-z0-9]', '')
if ($pascal -notmatch '^[A-Za-z]') { throw "'$Name' needs to start with a letter" }
$pascal = $pascal.Substring(0, 1).ToUpper() + $pascal.Substring(1)
$utf8 = New-Object System.Text.UTF8Encoding($false)

Move-Item "src/example" "src/$Namespace"
Get-ChildItem "src/$Namespace" -File | Where-Object { $_.Name -like "example*" } | ForEach-Object {
	Rename-Item $_.FullName ($_.Name -replace '^example', $Namespace)
}

Move-Item "example.toast" "$Namespace.toast"
# the editor extension, if it's still there
if (Test-Path "editor") {
	if (Test-Path "editor/example.editor.csproj") { Rename-Item "editor/example.editor.csproj" "$Namespace.editor.csproj" }
	if (Test-Path "editor/ExampleExtension.cs") { Rename-Item "editor/ExampleExtension.cs" "${pascal}Extension.cs" }
	Get-ChildItem "editor" -Recurse -File -Include *.cs, *.csproj, *.axaml | ForEach-Object {
		$text = [System.IO.File]::ReadAllText($_.FullName)
		$text = $text.Replace("editor.Example", "editor.$pascal")
		$text = $text.Replace("ExampleExtension", "${pascal}Extension")
		$text = $text.Replace("example.editor", "$Namespace.editor")
		$text = $text.Replace("example_", "${Namespace}_")
		$text = $text.Replace("AddSettingsPanel(`"example`"", "AddSettingsPanel(`"$Namespace`"")
		$text = $text.Replace("`"example.", "`"$Namespace.")
		if ($Author -ne "") { $text = $text.Replace("Alexey", $Author) }
		[System.IO.File]::WriteAllText($_.FullName, $text, $utf8)
	}
}

$files = @(Get-ChildItem "src" -Recurse -File) + @(Get-Item "$Namespace.toast") + @(Get-ChildItem "assets" -File) + @(Get-Item "xmake.lua")
foreach ($file in $files) {
	$text = [System.IO.File]::ReadAllText($file.FullName)
	$text = $text.Replace("EXAMPLE_API", $macro)
	$text = $text.Replace("ExampleExtension", "${pascal}Extension")
	$text = $text.Replace("example_extension", "${Namespace}_extension")
	$text = $text.Replace("(example.*)", "($Namespace.*)")
	$text = $text.Replace("namespace example", "namespace $Namespace")
	$text = $text.Replace("example::", "${Namespace}::")
	$text = $text.Replace("`"example.hpp`"", "`"$Namespace.hpp`"")
	$text = $text.Replace("Group<`"example`">", "Group<`"$Namespace`">")
	$text = $text.Replace("core://Example/", "core://$Name/")
	if ($Author -ne "") { $text = $text.Replace("Alexey", $Author) }
	[System.IO.File]::WriteAllText($file.FullName, $text, $utf8)
}

$manifest = [System.IO.File]::ReadAllText("$root/$Namespace.toast")
$manifest = $manifest -replace '(?m)^name = ".*"', "name = `"$Name`""
$manifest = $manifest -replace '(?m)^id = ".*"', "id = `"$Id`""
$manifest = $manifest -replace '(?m)^namespace = ".*"', "namespace = `"$Namespace`""
if ($Author -ne "") { $manifest = $manifest -replace '(?m)^author = ".*"', "author = `"$Author`"" }
[System.IO.File]::WriteAllText("$root/$Namespace.toast", $manifest, $utf8)

Remove-Item "$root/scripts/rename.sh" -ErrorAction SilentlyContinue
Remove-Item $PSCommandPath
Remove-Item "$root/scripts" -ErrorAction SilentlyContinue
Write-Host "Renamed to $Name ($Id), namespace $Namespace, export macro $macro, editor extension ${pascal}Extension"
