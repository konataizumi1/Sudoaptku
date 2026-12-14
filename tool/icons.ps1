# Render the S-shaped grid at each platform's native resolution.
Add-Type -AssemblyName System.Drawing
function New-GridMark([int]$Size) {
    $bmp = [Drawing.Bitmap]::new($Size,$Size,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.Clear([Drawing.Color]::FromArgb(24,24,24))
    for ($i=0; $i -lt 9; $i++) {
        $brush = if ($i -in 5,6) { [Drawing.Brushes]::DimGray } else { [Drawing.Brushes]::White }
        $x = [Math]::Round($Size * (0.18 + ($i % 3)*0.23))
        $y = [Math]::Round($Size * (0.18 + [Math]::Floor($i/3)*0.23))
        $w = [Math]::Round($Size * 0.18)
        $g.FillRectangle($brush,[int]$x,[int]$y,[int]$w,[int]$w)
    }
    $g.Dispose()
    return $bmp
}
$files = Get-ChildItem android/app/src/main/res/mipmap-*/ic_launcher.png,ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png,web/icons/*.png,web/favicon.png
foreach ($file in $files) {
    $original = [Drawing.Image]::FromFile($file.FullName)
    $size = $original.Width
    $original.Dispose()
    $mark = New-GridMark $size
    $mark.Save($file.FullName,[Drawing.Imaging.ImageFormat]::Png)
    $mark.Dispose()
}
$stream = [IO.MemoryStream]::new()
$mark = New-GridMark 256
$mark.Save($stream,[Drawing.Imaging.ImageFormat]::Png)
$writer = [IO.BinaryWriter]::new([IO.File]::Create("$PWD/windows/runner/resources/app_icon.ico"))
$writer.Write([byte[]](0,0,1,0,1,0,0,0,0,0,1,0,24,0))
$writer.Write([int]$stream.Length)
$writer.Write([int]22)
$writer.Write($stream.ToArray())
$writer.Dispose()
$stream.Dispose()
$mark.Dispose()
