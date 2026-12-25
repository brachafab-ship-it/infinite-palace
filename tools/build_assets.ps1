# Turns the original AI-generated images into the game's assets:
#   assets/pack-<floor>.js   base64 images per floor (plain <script> files, so they also work when index.html is opened by double-click:
#                            Chrome does not let WebGL read image files over file://)
#   assets/ui_*.jpg|png      start screen images (used by CSS)
# Usage:  powershell -ExecutionPolicy Bypass -File tools\build_assets.ps1 -Src "C:\path\to\GameAssets"
#         several folders: -Src "C:\path\GameAssets,C:\path\Latest"
# To replace one image: put the new one in the Src folder under its game name (e.g. city_brick.png) and run again.
param([Parameter(Mandatory = $true)][string]$Src)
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
    @("art_portrait1", "a_highly_detailed_classical", $T, 1024), @("art_portrait2", "a_detailed_classical_oil_painting_portrait", $T, 1024), @("art_portrait3", "a_detailed_oil_painting_style_portrait", $T, 1024), @("art_landscape1", "a_highly_detailed_realistic_oil", $T, 1024),
    @("art_landscape2", "a_detailed_oil_painting_style_fantasy", $T, 1024), @("art_landscape3", "a_detailed_classical_oil_painting_style", $T, 1024), @("art_landscape4", "a_detailed_oil_painting_style_winter", $T, 1024))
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
}
$files = $Src -split "," | ForEach-Object { Get-ChildItem $_.Trim() -File }
function Find-Art($name, $prefix) {
  $m = @($files | Where-Object { $_.BaseName -eq $name }); if ($m.Count -eq 0) { $m = @($files | Where-Object { $_.Name.StartsWith($prefix) }) }
  if ($m.Count -ne 1) { throw "$name : expected 1 file for '$prefix', found $($m.Count)" }; $m[0].FullName }
$utf8 = New-Object Text.UTF8Encoding($false)
foreach ($pack in $defs.Keys) {
  $sb = New-Object Text.StringBuilder; [void]$sb.Append("(window.IP_ART = window.IP_ART || {})[`"$pack`"] = {`n")
  foreach ($d in $defs[$pack]) {
    $p = Find-Art $d[0] $d[1]
    if ($d[2] -eq "gun") { $b = [Art]::Stack($p, $d[3], 84); $mime = "jpeg" }
    elseif ($d[2] -eq "green") { $b = [Art]::Cut($p, $d[3], [char]'g'); $mime = "png" } elseif ($d[2] -eq "black") { $b = [Art]::Cut($p, $d[3], [char]'k'); $mime = "png" }
    else { $b = [Art]::Jpg($p, $d[3], 80); $mime = "jpeg" }
    [void]$sb.Append("$($d[0]): `"data:image/$mime;base64,$([Convert]::ToBase64String($b))`",`n")
  }
  [void]$sb.Append("};`n"); $f = Join-Path $out "pack-$pack.js"; [IO.File]::WriteAllText($f, $sb.ToString(), $utf8)
  "{0,-16} {1,3} images  {2:0.0} MB" -f "pack-$pack.js", $defs[$pack].Count, ((Get-Item $f).Length / 1MB)
}
[IO.File]::WriteAllBytes((Join-Path $out "ui_start_bg.jpg"), [Art]::Jpg((Find-Art "ui_start_bg" "a_cinematic_ultra"), 1672, 84))
[IO.File]::WriteAllBytes((Join-Path $out "ui_emblem.png"), [Art]::Cut((Find-Art "ui_emblem" "a_detailed_ornate_heraldic"), 360, [char]'g'))
