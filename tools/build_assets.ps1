# Turns the original AI-generated images into the game's assets:
#   assets/pack-<floor>.js   base64 images per floor (plain <script> files, so they also work when index.html is opened by double-click:
#                            Chrome does not let WebGL read image files over file://)
#   assets/ui_*.jpg|png      start screen images (used by CSS)
# Usage:  powershell -ExecutionPolicy Bypass -File tools\build_assets.ps1 -Src "C:\path\to\GameAssets"
#         several folders: -Src "C:\path\GameAssets,C:\path\Latest"
# To replace one image: put the new one in the Src folder under its game name (e.g. city_brick.png) and run again.
#         only some packs: -Only vehicles   (then -Src needs just the folder with those images; the start screen images are left alone)
#         -Repack makes the existing packs lighter without the original images (smaller sizes, cut-outs as JPG + mask). Safe to run twice.
param([string]$Src = "", [string]$Only = "", [switch]$Repack)
if (-not $Src -and -not $Repack) { throw "give -Src <folder with the original images>, or -Repack" }
$ErrorActionPreference = "Stop"
$out = Join-Path (Split-Path $PSScriptRoot) "assets"
New-Item -ItemType Directory -Force $out | Out-Null
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.IO; using System.Runtime.InteropServices;
public static class Art {
  static Bitmap Load(string p) { using (var a = new Bitmap(p)) { var b = new Bitmap(a.Width, a.Height, PixelFormat.Format32bppArgb); using (var g = Graphics.FromImage(b)) g.DrawImage(a, 0, 0, a.Width, a.Height); return b; } }
  static Bitmap Scale(Bitmap s, Rectangle r, int w, int h) {
    var b = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(b)) using (var ia = new ImageAttributes()) { ia.SetWrapMode(WrapMode.TileFlipXY); g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
      g.CompositingMode = CompositingMode.SourceCopy; g.DrawImage(s, new Rectangle(0, 0, w, h), r.X, r.Y, r.Width, r.Height, GraphicsUnit.Pixel, ia); }
    return b; }
  // first-person weapon: green screen removed, not cropped (all weapons share the same framing); photo on top, transparency mask below, one JPG
  public static byte[] Stack(string p, int side, int q) { using (var s = Load(p)) using (var d = Scale(s, new Rectangle(0, 0, s.Width, s.Height), side, side)) using (var o = new Bitmap(side, side * 2, PixelFormat.Format32bppArgb)) {
    var bd = d.LockBits(new Rectangle(0, 0, side, side), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var a = new byte[side * side * 4]; Marshal.Copy(bd.Scan0, a, 0, a.Length); d.UnlockBits(bd);
    var t = new byte[a.Length * 2]; double br = a[2], bg = a[1], bb = a[0], sr = 0, sg = 0, sb = 0, sn = 0;
    for (int i = 0; i < a.Length; i += 4) { double b = a[i], g = a[i + 1], r = a[i + 2], al = 1 - Math.Max(0, Math.Min(1, (g - Math.Max(r, b) - 40) / 160));
      if (al > 0.05 && al < 1) { r = (r - (1 - al) * br) / al; g = (g - (1 - al) * bg) / al; b = (b - (1 - al) * bb) / al; }
      r = Math.Max(0, Math.Min(255, r)); b = Math.Max(0, Math.Min(255, b)); g = Math.Max(0, Math.Min(255, Math.Min(g, Math.Max(r, b) + 12)));
      if (al > 0.9) { sr += r; sg += g; sb += b; sn++; }
      t[i] = (byte)b; t[i + 1] = (byte)g; t[i + 2] = (byte)r; t[i + 3] = 255; int j = a.Length + i; t[j] = t[j + 1] = t[j + 2] = (byte)(al * 255); t[j + 3] = 255; }
    for (int i = 0; i < a.Length; i += 4) if (t[a.Length + i] < 14) { t[i] = (byte)(sb / sn); t[i + 1] = (byte)(sg / sn); t[i + 2] = (byte)(sr / sn); }
    var e = o.LockBits(new Rectangle(0, 0, side, side * 2), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb); Marshal.Copy(t, 0, e.Scan0, t.Length); o.UnlockBits(e); return Enc(o, q); } }
  static byte[] Enc(Bitmap b, int q) { using (var m = new MemoryStream()) {
    if (q == 0) { b.Save(m, ImageFormat.Png); return m.ToArray(); }
    var ep = new EncoderParameters(1); ep.Param[0] = new EncoderParameter(Encoder.Quality, (long)q);
    foreach (var c in ImageCodecInfo.GetImageEncoders()) if (c.MimeType == "image/jpeg") using (var o = b.Clone(new Rectangle(0, 0, b.Width, b.Height), PixelFormat.Format24bppRgb)) o.Save(m, c, ep);
    return m.ToArray(); } }
  // cut-out (transparent PNG) -> photo on top, transparency mask below, one JPG: about 8 times smaller than the PNG
  public static byte[] StackPng(byte[] png, int q) { using (var ms = new MemoryStream(png)) using (var s = new Bitmap(ms)) { int w = s.Width, h = s.Height;
    var d = s.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb); var a = new byte[w * h * 4]; Marshal.Copy(d.Scan0, a, 0, a.Length); s.UnlockBits(d); var t = new byte[a.Length * 2];
    for (int i = 0; i < a.Length; i += 4) { t[i] = a[i]; t[i + 1] = a[i + 1]; t[i + 2] = a[i + 2]; t[i + 3] = 255; int j = a.Length + i; t[j] = t[j + 1] = t[j + 2] = a[i + 3]; t[j + 3] = 255; }
    using (var o = new Bitmap(w, h * 2, PixelFormat.Format32bppArgb)) { var e = o.LockBits(new Rectangle(0, 0, w, h * 2), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb); Marshal.Copy(t, 0, e.Scan0, t.Length); o.UnlockBits(e); return Enc(o, q); } } }
  // an existing JPG that is larger than it has to be; null = leave it alone
  public static byte[] Smaller(byte[] jpg, int maxSide, int q) { using (var ms = new MemoryStream(jpg)) using (var a = new Bitmap(ms)) { int m = Math.Max(a.Width, a.Height); if (m <= maxSide) return null; double k = (double)maxSide / m;
    using (var s = new Bitmap(a.Width, a.Height, PixelFormat.Format32bppArgb)) { using (var g = Graphics.FromImage(s)) g.DrawImage(a, 0, 0, a.Width, a.Height); using (var d = Scale(s, new Rectangle(0, 0, s.Width, s.Height), (int)Math.Round(a.Width * k), (int)Math.Round(a.Height * k))) return Enc(d, q); } } }
  // vehicle: side + front + rear photos on a green screen -> one square JPG (side on the top half, front and rear below). Each is cropped to the vehicle
  // and stretched to fill its part. The green around the outline becomes the nearest body colour (no fringe), green holes inside become dark.
  // lamps = outlines of the clear headlights ("u,v u,v ...|next", from the bottom left): tinted slightly warm, because the game paints every grey pixel in the body colour
  static Bitmap VehPart(string p, int w, int h, string lamps, bool mirror) { var o = VehCut(p, w, h); if (lamps == "") return o;
    foreach (var l in lamps.Split('|')) for (int f = 0; f < (mirror ? 2 : 1); f++) { var pts = Array.ConvertAll(l.Trim().Split(' '), t => { var c = t.Split(','); var ci = System.Globalization.CultureInfo.InvariantCulture; float u = float.Parse(c[0], ci), v = float.Parse(c[1], ci); return new PointF((f == 1 ? 1 - u : u) * w, (1 - v) * h); });
      using (var gp = new GraphicsPath()) { gp.AddPolygon(pts); var r = Rectangle.Ceiling(gp.GetBounds()); for (int y = Math.Max(0, r.Top); y < Math.Min(h, r.Bottom); y++) for (int x = Math.Max(0, r.Left); x < Math.Min(w, r.Right); x++) if (gp.IsVisible(x, y)) { var c = o.GetPixel(x, y); o.SetPixel(x, y, Color.FromArgb(255, c.R, (int)(c.G * 0.95), (int)(c.B * 0.66))); } } }
    return o; }
  static Bitmap VehCut(string p, int w, int h) { using (var s = Load(p)) {
    int W = s.Width, H = s.Height; var full = new Rectangle(0, 0, W, H); var bd = s.LockBits(full, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
    var a = new byte[W * H * 4]; Marshal.Copy(bd.Scan0, a, 0, a.Length); var bg = new bool[W * H]; var cx = new int[W]; var cy = new int[H];
    for (int i = 0; i < W * H; i++) { int j = i * 4, m = Math.Max(a[j], a[j + 2]), d = a[j + 1] - m; if (d < 100) { cx[i % W]++; cy[i / W]++; } bg[i] = d > 24; if (d > 0) a[j + 1] = (byte)m; }
    int x0 = Array.FindIndex(cx, v => v > 4), x1 = Array.FindLastIndex(cx, v => v > 4), y0 = Array.FindIndex(cy, v => v > 4), y1 = Array.FindLastIndex(cy, v => v > 4);
    for (int y = 0; y < H; y++) { int l = 0, r = W - 1; while (l < W && bg[y * W + l]) l++; if (l == W) continue; while (bg[y * W + r]) r--;
      l = Math.Min(l + 3, r); r = Math.Max(r - 3, l);
      for (int x = 0; x < W; x++) { int j = (y * W + x) * 4, k = x < l ? (y * W + l) * 4 : x > r ? (y * W + r) * 4 : -1;
        if (k >= 0) { a[j] = a[k]; a[j + 1] = a[k + 1]; a[j + 2] = a[k + 2]; } else if (bg[y * W + x]) { a[j] = 20; a[j + 1] = a[j + 2] = 18; } } }
    Marshal.Copy(a, 0, bd.Scan0, a.Length); s.UnlockBits(bd); return Scale(s, Rectangle.FromLTRB(x0, y0, x1 + 1, y1 + 1), w, h); } }
  public static byte[] Veh(string side, string front, string rear, int n, int q, string ls, string lf) { using (var o = new Bitmap(n, n, PixelFormat.Format32bppArgb)) { using (var g = Graphics.FromImage(o)) {
      using (var b = VehPart(side, n, n / 2, ls, false)) g.DrawImage(b, new Rectangle(0, 0, n, n / 2)); using (var b = VehPart(front, n / 2, n / 2, lf, true)) g.DrawImage(b, new Rectangle(0, n / 2, n / 2, n / 2));
      using (var b = VehPart(rear, n / 2, n / 2, "", false)) g.DrawImage(b, new Rectangle(n / 2, n / 2, n / 2, n / 2)); } return Enc(o, q); } }
  // plain photo: resize only
  public static byte[] Jpg(string p, int maxSide, int q) { using (var s = Load(p)) { double k = Math.Min(1.0, (double)maxSide / Math.Max(s.Width, s.Height));
    using (var d = Scale(s, new Rectangle(0, 0, s.Width, s.Height), (int)Math.Round(s.Width * k), (int)Math.Round(s.Height * k))) return Enc(d, q); } }
  // key = 'g': remove the green screen (with edge un-mixing); key = 'k': black background becomes transparent. Cropped to its content.
  public static byte[] Cut(string p, int maxSide, char key) { using (var s = Load(p)) {
    int w = s.Width, h = s.Height; var full = new Rectangle(0, 0, w, h); var bd = s.LockBits(full, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
    var a = new byte[w * h * 4]; Marshal.Copy(bd.Scan0, a, 0, a.Length); int x0 = w, y0 = h, x1 = 0, y1 = 0; double sr = 0, sg = 0, sb = 0, sn = 0;
    double br = a[2], bg = a[1], bb = a[0];
    for (int i = 0; i < a.Length; i += 4) { double b = a[i], g = a[i + 1], r = a[i + 2], al;
      if (key == 'g') { double d = g - Math.Max(r, b); al = 1 - Math.Max(0, Math.Min(1, (d - 95) / 110));
        if (al > 0.02 && al < 1) { r = (r - (1 - al) * br) / al; g = (g - (1 - al) * bg) / al; b = (b - (1 - al) * bb) / al; g = Math.Min(g, Math.Max(r, b) + 60); } }
      else { al = Math.Max(0, (Math.Max(r, Math.Max(g, b)) - 6) / 249); if (al > 0) { r /= al; g /= al; b /= al; } }
      a[i] = (byte)Math.Max(0, Math.Min(255, b)); a[i + 1] = (byte)Math.Max(0, Math.Min(255, g)); a[i + 2] = (byte)Math.Max(0, Math.Min(255, r)); a[i + 3] = (byte)(al * 255);
      if (al > 0.9) { sr += a[i + 2]; sg += a[i + 1]; sb += a[i]; sn++; }
      if (al > 0.1) { int x = i / 4 % w, y = i / 4 / w; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } }
    Marshal.Copy(a, 0, bd.Scan0, a.Length); s.UnlockBits(bd);
    var c = Rectangle.FromLTRB(Math.Max(0, x0 - 3), Math.Max(0, y0 - 3), Math.Min(w, x1 + 4), Math.Min(h, y1 + 4)); double k = Math.Min(1.0, (double)maxSide / Math.Max(c.Width, c.Height));
    using (var d2 = Scale(s, c, (int)(c.Width * k), (int)(c.Height * k))) {
      // transparent pixels get the average colour, so mipmaps do not create a dark or green outline
      var e = d2.LockBits(new Rectangle(0, 0, d2.Width, d2.Height), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb); var t = new byte[e.Stride * d2.Height]; Marshal.Copy(e.Scan0, t, 0, t.Length);
      if (sn > 0) for (int i = 0; i < t.Length; i += 4) if (t[i + 3] < 12) { t[i] = (byte)(sb / sn); t[i + 1] = (byte)(sg / sn); t[i + 2] = (byte)(sr / sn); }
      Marshal.Copy(t, 0, e.Scan0, t.Length); d2.UnlockBits(e); return Enc(d2, 0); } } }
}
'@

# game name = start of the original file name, how to process it, longest side
$T = "tex"; $defs = [ordered]@{
  common = @(
    @("sky_day", "a_wide_seamless_equi", "sky", 1774), @("sky_night", "a_seamless_360", "sky", 1774), @("sky_storm", "a_dramatic_realistic_pan", "sky", 1774),
    @("prison_cinder", "a_seamless_straight_on", $T, 1024), @("wild_bark", "a_highly_detailed_close_up_texture_of_tree", $T, 1024), @("wild_woodland", "a_detailed_top_down_close_up_texture_photo", $T, 1024),
    @("zombie_skin", "a_detailed_seamless_texture_close_up_sickly", $T, 768), @("cloth_torn", "a_detailed_seamless_texture_close_up_of_old", $T, 768), @("cloth_uniform", "a_seamless_close_up_texture_of_dark_navy", $T, 512),
    @("cut_leaves", "a_high_detail_isolated_cutout", "green", 512), @("cut_bush", "a_clean_isolated_plant_bush", "green", 512),
    @("fx_fire", "a_high_detail_realistic_campfire", "black", 384), @("fx_explosion", "a_highly_detailed_realistic_explosion", "black", 512), @("fx_muzzle", "a_high_contrast", "black", 256),
    @("fx_sparks", "a_high_detail_realistic_burst", "black", 384), @("fx_smoke", "a_realistic_detailed_grey_smoke", "black", 256), @("fx_cloud", "a_detailed_realistic_fluffy", "black", 512),
    @("fx_blood", "a_realistic_glossy_dark", "green", 384), @("fx_bullethole", "a_close_up_isolated_bullet", "green", 256))
  city = @(
    @("city_plaster", "a_seamless_tileable_high", $T, 1024), @("city_brick", "a_detailed_close_up_texture_image_a_seamless", $T, 1024), @("city_asphalt", "a_detailed_high_resolution_close_up", $T, 1024),
    @("city_sidewalk", "a_high_resolution_top_down", $T, 1024), @("city_woodfloor", "a_detailed_close_up_texture_image_of_a_wooden", $T, 1024), @("city_facade", "a_detailed_realistic_architectural", $T, 1254),
    @("city_roof", "a_high_resolution_seamless", $T, 1024), @("city_billboard1", "a_vibrant_hyper_realistic_advertising", $T, 1024), @("city_billboard2", "a_cinematic_highly", $T, 1024), @("cloth_denim", "a_close_up_full_frame", $T, 512))
  ice = @(
    @("palace_marble_floor", "a_seamless_white", $T, 1024), @("palace_checker", "a_seamless_repeating_marble", $T, 1024), @("palace_wallpaper", "a_seamless_ornate_damask", $T, 1024),
    @("palace_ice_wall", "a_seamless_high_detail", $T, 1024), @("palace_ceiling", "seamless_ornate_coffered", $T, 1024), @("palace_carpet", "a_seamless_symmetrical", $T, 1024), @("palace_fresco", "a_detailed_painterly", $T, 1024),
    @("art_portrait1", "a_highly_detailed_classical", $T, 768), @("art_portrait2", "a_detailed_classical_oil_painting_portrait", $T, 768), @("art_portrait3", "a_detailed_oil_painting_style_portrait", $T, 768), @("art_landscape1", "a_highly_detailed_realistic_oil", $T, 768),
    @("art_landscape2", "a_detailed_oil_painting_style_fantasy", $T, 768), @("art_landscape3", "a_detailed_classical_oil_painting_style", $T, 768), @("art_landscape4", "a_detailed_oil_painting_style_winter", $T, 768))
  wild = @(
    @("wild_savanna", "a_detailed_high_resolution_top_down", $T, 1024), @("wild_jungle", "a_highly_detailed_top_down_close_up_texture_of_a", $T, 1024), @("wild_rock", "a_highly_detailed_seamless", $T, 1024),
    @("wild_mud", "a_highly_detailed_realistic_top_down", $T, 1024), @("wild_water", "a_seamless_top_down_texture_like", $T, 1024), @("cloth_leather", "a_close_up_seamless_texture_image", $T, 512),
    @("cut_grass_dry", "a_detailed_isolated_clump", "green", 512), @("cut_grass_green", "a_realistic_isolated_clump", "green", 512), @("cut_fern", "a_detailed_isolated_plant", "green", 512),
    @("cut_acacia", "a_detailed_isolated_object", "green", 640), @("cut_palm", "a_realistic_high_detail", "green", 512))
  prison = @(
    @("prison_concrete", "a_seamless_textured_concrete", $T, 1024), @("prison_steel", "a_close_up_seamless_texture_of_an_old", $T, 1024), @("prison_yard", "a_seamless_top_down_texture_ground", $T, 1024), @("cloth_orange", "a_detailed_close_up_texture_image_of_bright", $T, 512))
  guns = @(
    @("gun_sniper_hand", "a_crisp_highly_detailed_first_person", "gun", 1024), @("gun_fire_hand", "a_highly_detailed_first_person_perspective_close_u", "gun", 1024),
    @("gun_pierce_hand", "a_highly_detailed_first_person_view_of_a_futuristi", "gun", 1024), @("gun_gold_hand", "a_hyper_detailed_first_person_view_of_a_golden", "gun", 1024))
  vehicles = @(   # "veh": three files, <start>_side, <start>_front, <start>_rear; then the headlight outlines in the side photo and in the front photo (left one)
    @("veh_car", "sedan", "veh", 1024, ".032,.54 .064,.565 .122,.578 .124,.565 .09,.485 .045,.455 .026,.468", ".055,.59 .10,.575 .21,.54 .262,.505 .205,.432 .07,.465 .052,.50"),
    @("veh_ambulance", "ambulance", "veh", 1024),
    @("veh_truck", "truck", "veh", 1024, ".006,.288 .029,.288 .026,.232 .004,.22|.006,.19 .018,.19 .015,.165 .007,.16", ".121,.272 .232,.255 .25,.20 .13,.208|.14,.172 .22,.168 .226,.142 .15,.145"),
    @("veh_bus", "bus", "veh", 1024, ".053,.31 .04,.295 .029,.25 .029,.208 .045,.225", ".095,.31 .25,.25 .295,.193 .13,.215 .10,.24|.155,.165 .20,.165 .20,.122 .157,.122"),
    @("cut_moto", "motorcycle_side", "green", 768), @("cut_scoot", "scooter_side", "green", 640))
}
if ($Repack) {
  $utf8 = New-Object Text.UTF8Encoding($false)
  foreach ($f in Get-ChildItem $out -Filter "pack-*.js") {
    if ($Only -and ($Only -split ",") -notcontains $f.BaseName.Substring(5)) { continue }
    $old = $f.Length; $txt = [IO.File]::ReadAllText($f.FullName)
    $new = [regex]::Replace($txt, '(?m)^(\w+): "data:image/(\w+);base64,([^"]+)"', { param($m)
      $n = $m.Groups[1].Value; $b = [Convert]::FromBase64String($m.Groups[3].Value); $r = $null
      if ($m.Groups[2].Value -eq "png") { $r = [Art]::StackPng($b, 88) } elseif ($n -match "^veh_") { $r = [Art]::Smaller($b, 1024, 86) } elseif ($n -match "^art_") { $r = [Art]::Smaller($b, 768, 84) }
      if ($null -eq $r) { $m.Value } else { "${n}: `"data:image/jpeg;base64,$([Convert]::ToBase64String($r))`"" } })
    if ($new -ne $txt) { [IO.File]::WriteAllText($f.FullName, $new, $utf8) }
    "{0,-18} {1:0.0} -> {2:0.0} MB" -f $f.Name, ($old / 1MB), ((Get-Item $f.FullName).Length / 1MB)
  }
  return
}
$files = $Src -split "," | ForEach-Object { Get-ChildItem $_.Trim() -File }
$mine = Join-Path $PSScriptRoot "art"   # pictures made later (Canva), kept in git under their game names: they win over the originals
if (Test-Path $mine) { $new = @(Get-ChildItem $mine -File); $files = @($files | Where-Object { $new.BaseName -notcontains $_.BaseName }) + $new }
function Find-Art($name, $prefix) {
  $m = @($files | Where-Object { $_.BaseName -eq $name }); if ($m.Count -eq 0) { $m = @($files | Where-Object { $_.Name.StartsWith($prefix) }) }
  if ($m.Count -ne 1) { throw "$name : expected 1 file for '$prefix', found $($m.Count)" }; $m[0].FullName }
$utf8 = New-Object Text.UTF8Encoding($false)
foreach ($pack in $defs.Keys) {
  if ($Only -and ($Only -split ",") -notcontains $pack) { continue }
  $sb = New-Object Text.StringBuilder; [void]$sb.Append("(window.IP_ART = window.IP_ART || {})[`"$pack`"] = {`n")
  foreach ($d in $defs[$pack]) {
    if ($d[2] -eq "veh") { $p = "side", "front", "rear" | ForEach-Object { Find-Art "$($d[1])_$_" "$($d[1])_$_" } } else { $p = Find-Art $d[0] $d[1] }
    if ($d[2] -eq "veh") { $b = [Art]::Veh($p[0], $p[1], $p[2], $d[3], 84, "$($d[4])", "$($d[5])"); $mime = "jpeg" }
    elseif ($d[2] -eq "gun") { $b = [Art]::Stack($p, $d[3], 84); $mime = "jpeg" }
    elseif ($d[2] -eq "green") { $b = [Art]::StackPng([Art]::Cut($p, $d[3], [char]'g'), 88); $mime = "jpeg" } elseif ($d[2] -eq "black") { $b = [Art]::StackPng([Art]::Cut($p, $d[3], [char]'k'), 88); $mime = "jpeg" }
    else { $b = [Art]::Jpg($p, $d[3], 80); $mime = "jpeg" }
    [void]$sb.Append("$($d[0]): `"data:image/$mime;base64,$([Convert]::ToBase64String($b))`",`n")
  }
  [void]$sb.Append("};`n"); $f = Join-Path $out "pack-$pack.js"; [IO.File]::WriteAllText($f, $sb.ToString(), $utf8)
  "{0,-16} {1,3} images  {2:0.0} MB" -f "pack-$pack.js", $defs[$pack].Count, ((Get-Item $f).Length / 1MB)
}
if ($Only) { return }
# (the start screen picture now comes from Canva, design DAHe76k-SX0, exported as a 1672 px JPG; this line would bring the old one back)
# [IO.File]::WriteAllBytes((Join-Path $out "ui_start_bg.jpg"), [Art]::Jpg((Find-Art "ui_start_bg" "a_cinematic_ultra"), 1672, 84))
[IO.File]::WriteAllBytes((Join-Path $out "ui_emblem.png"), [Art]::Cut((Find-Art "ui_emblem" "a_detailed_ornate_heraldic"), 360, [char]'g'))
