# Decode the three original sheets through Windows Imaging Component.
param([string]$InputRig,[string]$OutputRig)
Add-Type -AssemblyName PresentationCore
$dir=Join-Path $PSScriptRoot 'AnhVuKhi/Rescue-E'
foreach($file in 'down_E.webp','revive_E.png','assist_E.png'){
 $img=[System.Windows.Media.Imaging.BitmapDecoder]::Create([uri](Join-Path $dir $file),0,1).Frames[0]
 if($img.PixelWidth -ne 1024 -or $img.PixelHeight -ne 1024){throw $file}
 $fmt=[System.Windows.Media.Imaging.FormatConvertedBitmap]::new($img,[System.Windows.Media.PixelFormats]::Bgra32,$null,0)
 $bytes=[byte[]]::new(4194304)
 $fmt.CopyPixels($bytes,4096,0)
 [IO.File]::WriteAllBytes("$OutputRig.$file.bgra",$bytes)
}
node (Join-Path $PSScriptRoot 'rescue.cjs') $InputRig $OutputRig
if($LASTEXITCODE){throw 'Rescue import failed'}
