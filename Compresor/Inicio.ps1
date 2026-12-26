param([string]$Origen,[string]$Destino)
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
function Elegir-Carpeta($titulo,$ruta){
 $dlg=New-Object System.Windows.Forms.FolderBrowserDialog
 $dlg.Description=$titulo
 $dlg.UseDescriptionForTitle=$true
 $dlg.InitialDirectory=$ruta
 if($dlg.ShowDialog() -ne 'OK'){exit}
 $dlg.SelectedPath
}
if(!$Origen){
 Add-Type -AssemblyName System.Windows.Forms
 $Origen=Elegir-Carpeta '1 de 2 | Selecciona la carpeta con los videos (incluye subcarpetas)' ([Environment]::GetFolderPath('MyVideos'))
}
$root=(Get-Item -LiteralPath $Origen).FullName
if(!$Destino){
 $default=Join-Path (Split-Path $PSScriptRoot) Respaldo1080
 [IO.Directory]::CreateDirectory($default)|Out-Null
 $Destino=Elegir-Carpeta '2 de 2 | Elige dónde guardar las copias. Se creará una carpeta por origen.' $default
}
$base=[IO.Path]::GetFullPath($Destino)
$prefix=$root.TrimEnd('\')+'\'
if(($base.TrimEnd('\')+'\').StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)){throw 'Elige un destino fuera de la carpeta de origen.'}
$hash=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($prefix.ToUpperInvariant()))).Substring(0,8)
$folder=Join-Path $base ((Split-Path $root -Leaf)+'-'+$hash)
if($prefix.StartsWith($folder+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Elige otro destino.'}
$files=@(Get-ChildItem -LiteralPath $root -Recurse -File -Attributes !ReparsePoint | Where-Object Extension -in '.mp4','.mov','.m4v')
if(!$files.Count){Write-Host 'No se encontraron MP4, MOV o M4V.';return}
[IO.Directory]::CreateDirectory($folder)|Out-Null
$lock=[IO.File]::Open("$folder\.lote.lock",'OpenOrCreate','ReadWrite','None')
try{
$log="$folder\registro.txt"
Write-Host "Salida  $folder" -ForegroundColor Cyan
Write-Host 'Pulsa P para pausar al terminar el video actual. Para continuar, vuelve a elegir las mismas carpetas.'
$i=$ok=$skip=$err=0
foreach($f in $files){
 if(![Console]::IsInputRedirected -and [Console]::KeyAvailable -and [Console]::ReadKey($true).Key -eq 'P'){break}
 $i++
 $rel=[IO.Path]::GetRelativePath($root,$f.FullName)
 $out=Join-Path $folder $rel
 if($f.Extension -ne ".mp4" -and [IO.File]::Exists($out+".mp4")){$out+=".mp4"}
 Write-Host "[$i/$($files.Count)] $rel" -ForegroundColor Cyan
 $tmp=$null
 try{
 if([IO.File]::Exists($out)){
  if([IO.File]::GetLastWriteTimeUtc($out) -ne $f.LastWriteTimeUtc){throw 'Ya existe una salida con otra fecha. Revisa el archivo.'}
  $skip++;Write-Host 'Ya existe';continue
 }
 $json=& node video.cjs $f.FullName 2>> $log
 if($LASTEXITCODE){throw 'Formato no compatible. Consulta registro.txt'}
 $v=$json|ConvertFrom-Json
 if($v.audio -notin 'none','mp4a'){$v.copy=$true}
 $dir=[IO.Path]::GetDirectoryName($out)
 [IO.Directory]::CreateDirectory($dir)|Out-Null
 $tmp=Join-Path $dir ('.'+[guid]::NewGuid()+'.partial.mp4')
 if(!$v.copy){
 if($f.Extension -ne ".mp4"){$out+=".mp4"}
 Write-Host "Codificando $($v.w) x $($v.h)  |  HEVC 10 bits  |  RF 21"
 $sound=if($v.audio -eq 'none'){'none'}else{'aac'}
 & "$PSHOME\pwsh.exe" -NoProfile -File motor.ps1 $f.FullName $tmp $v.w $v.h $sound *>> $log
 if($LASTEXITCODE){throw 'Falló HandBrake'}
 & node video.cjs $f.FullName $tmp $v.w $v.h *>> $log
 if($LASTEXITCODE){throw 'Falló la verificación'}
 if((Get-Item -LiteralPath $tmp).Length -ge $f.Length){[IO.File]::Delete($tmp);$v.copy=$true;$out=Join-Path $folder $rel}
 }
 if($v.copy){[IO.File]::Copy($f.FullName,$tmp);$msg='Copia original'}else{$msg='Comprimido'}
 [IO.File]::SetLastWriteTimeUtc($tmp,$f.LastWriteTimeUtc)
 [IO.File]::Move($tmp,$out)
 $ok++;Write-Host $msg -ForegroundColor Green
 "$rel | $msg"|Add-Content -LiteralPath $log
 }catch{
 $err++;Write-Warning "$rel | $_";"$rel | ERROR | $_"|Add-Content -LiteralPath $log
 if($tmp -and [IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}
 }
}
Write-Host "Nuevos $ok   Existentes $skip   Errores $err   Pendientes $($files.Count-$i)"
}finally{$lock.Dispose()}
