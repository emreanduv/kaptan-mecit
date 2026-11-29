// Unity olmadan maç motoru denemesi: cd unity/dene && dotnet run (6 gösteri maçı; skor, bölge dağılımı, olay sayıları)
using System; using System.Collections.Generic; using System.Text.Json;
class Ana { static void Main() {
  var d = JsonDocument.Parse(System.IO.File.ReadAllText("../Assets/Veri/takimlar.json"));
  var tk = new List<TakimVeri>();
  foreach (var t in d.RootElement.GetProperty("takimlar").EnumerateArray()) { var v = new TakimVeri{ad=t.GetProperty("ad").GetString(),kisa=t.GetProperty("kisa").GetString(),oy=new List<OyuncuVeri>()};
    foreach (var o in t.GetProperty("oy").EnumerateArray()) v.oy.Add(new OyuncuVeri{n=o.GetProperty("n").GetString(),no=o.GetProperty("no").GetInt32(),rol=o.GetProperty("rol").GetString(),fx=(float)o.GetProperty("fx").GetDouble(),fy=(float)o.GetProperty("fy").GetDouble()}); tk.Add(v);}
  int gol=0, sut=0, pas=0, kurt=0, duran=0; var tur = new Dictionary<string,int>();
  for (int m=0;m<6;m++){
    var M = new Mac(tk[m%18], tk[(m+1)%18]); M.gosteri = true; M.macUzunluk = 240;
    M.olay = (s, p) => { tur[s] = tur.GetValueOrDefault(s) + 1; };
    int[] bolge=new int[8]; int sahipli=0, n=0, yakin=0; float sahipSure=0; 
    for (int i=0;i<60*250 && M.durum!=Mac.Durum.Bitti;i++) { M.Adim(); if (M.durum==Mac.Durum.Oyun){ n++; var by=M.top.yer.y; bolge[Math.Clamp((int)((by+52.5f)/105*8),0,7)]++; if (M.top.sahip!=null){ sahipli++; var g=Mac.Yon(M.top.sahip.takim)*52.5f; if (Math.Abs(g-M.top.yer.y)<26) yakin++; } } }
    Console.WriteLine("bolge "+string.Join(",",bolge)+" sahipli%="+(100*sahipli/Math.Max(1,n))+" kaleye26m="+yakin);
    Console.WriteLine($"{M.tv[0].kisa} {M.skor[0]}-{M.skor[1]} {M.tv[1].kisa}  dk {M.macDakika:F0}");
  }
  foreach (var k in tur) Console.Write(k.Key+":"+k.Value+"  "); Console.WriteLine();
}}
