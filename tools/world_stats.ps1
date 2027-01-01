param([string]$Root)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Px {
  static byte[] Read(string f, out int w, out int h) {
    using (var b = new Bitmap(f)) { w = b.Width; h = b.Height;
      var d = b.LockBits(new Rectangle(0,0,w,h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
      var a = new byte[w*h*4]; Marshal.Copy(d.Scan0, a, 0, a.Length); b.UnlockBits(d); return a; } }
  static double Lin(double v) { v/=255.0; return v<=0.04045 ? v/12.92 : Math.Pow((v+0.055)/1.055, 2.4); }
  public static string Albedo(string f, int cut) { int w,h; var a = Read(f, out w, out h); double r=0,g=0,b=0; long n=0;
    for (int i=0;i<a.Length;i+=4) if (a[i+3]>cut) { b+=Lin(a[i]); g+=Lin(a[i+1]); r+=Lin(a[i+2]); n++; }
    return string.Format("{0:F3} {1:F3} {2:F3}  coberto {3:P0}", r/n, g/n, b/n, (double)n/(w*h)); }
  public static string Shot(string f) { int w,h; var a = Read(f, out w, out h); double y=0,s=0; long dark=0, warm=0, n=w*h;
    for (int i=0;i<a.Length;i+=4) { double b=a[i],g=a[i+1],r=a[i+2]; double l=.2126*r+.7152*g+.0722*b; y+=l; if (l<14) dark++;
      double mx=Math.Max(r,Math.Max(g,b)), mn=Math.Min(r,Math.Min(g,b)); double sat = mx>0 ? (mx-mn)/mx : 0; s+=sat;
      double hue=0; if (mx>mn) { if (mx==r) hue=60*((g-b)/(mx-mn)); else if (mx==g) hue=60*(2+(b-r)/(mx-mn)); else hue=60*(4+(r-g)/(mx-mn)); if (hue<0) hue+=360; }
      if (hue>20 && hue<60 && sat>0.25) warm++; }
    return string.Format("claro {0,4:F0}/255  quase preto {1,6:P1}  saturacao {2,5:P0}  tom amarelo/marrom {3,5:P0}", y/n, (double)dark/n, s/n, (double)warm/n); }
}
'@
foreach ($f in 'assets/textures/map/needles.png','assets/map/field/leaf_card.png','assets/textures/map/grey_stone_path_a.png','assets/textures/map/mud_forest_a.png','assets/textures/map/rock_wall_08_a.png','assets/textures/map/brown_mud_02_a.png') { $c = if ($f -match 'needles|card') {110} else {-1}; "{0,-26} {1}" -f (Split-Path $f -Leaf), [Px]::Albedo("$Root/$f", $c) }
Get-ChildItem "$Root/build/captures/mundo_antes_*.jpg" | ForEach-Object { "{0,-30} {1}" -f $_.BaseName, [Px]::Shot($_.FullName) }
