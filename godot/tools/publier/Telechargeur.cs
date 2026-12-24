// Le téléchargeur d'Onirique : un petit programme qui installe le jeu, le met à jour et le lance.
// Il lit version.json dans la dernière « Release » du dépôt GitHub, télécharge le zip (il reprend où il s'était arrêté),
// vérifie son empreinte, et ne remplace l'ancien jeu qu'une fois le nouveau complet. Il ne demande aucun droit d'administrateur
// et ne touche jamais aux sauvegardes (%APPDATA%\Godot\app_userdata\Onirique).
// Compilé par telechargeur.py avec le compilateur fourni avec Windows (C# 5 : pas de syntaxe récente ici).
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

[assembly: AssemblyTitle("Onirique, téléchargeur")]
[assembly: AssemblyProduct("Onirique")]
[assembly: AssemblyCompany("FC Onirique")]
[assembly: AssemblyVersion("1.0.0.0")]

#pragma warning disable 0649
class Version_ { public string version; public string fichier; public long taille; public string sha256; public long installe; public string steam_url; public long steam_taille; public string steam_sha256; public string steam_dll; }

class Souci : Exception { public Souci(string m) : base(m) { } }

class Moteur
{
#if ESSAI
    public static string Source = "http://127.0.0.1:8765/";
#else
    public const string Source = "https://github.com/mtheo54/SIMCICOUILLE/releases/latest/download/";
#endif
    public static string Dossier = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Onirique");
    public static string Bureau = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
    public static string Jeu { get { return Path.Combine(Dossier, "jeu"); } }
    public static string Exe { get { return Path.Combine(Jeu, "onirique.exe"); } }

    public volatile bool Stop;
    public Action<string, double, string> Dire = delegate { };       // étape, avancée de 0 à 1, détail

    static HttpWebRequest Demande(string url)
    {
        HttpWebRequest r = (HttpWebRequest)WebRequest.Create(url);
        r.UserAgent = "Onirique-Telechargeur";
        r.Timeout = 20000;
        r.ReadWriteTimeout = 30000;
        return r;
    }

    // Le module Steam du jeu a besoin de steam_api64.dll. Ce fichier est à Valve : il n'est pas dans notre zip, le téléchargeur
    // le prend dans l'archive officielle de GodotSteam, dont l'empreinte est dans version.json.
    const string DLL = "steam_api64.dll";

    static bool SteamVoulu(Version_ v)
    {
        if (string.IsNullOrEmpty(v.steam_url) || v.steam_sha256 == null || v.steam_sha256.Length != 64 || v.steam_dll == null || v.steam_dll.Length != 64) return false;
#if ESSAI
        return true;
#else
        return v.steam_url.StartsWith("https://", StringComparison.Ordinal);
#endif
    }

    static bool BonneDll(string chemin, Version_ v)
    {
        if (!File.Exists(chemin)) return false;
        using (SHA256 h = SHA256.Create()) return BitConverter.ToString(h.ComputeHash(File.ReadAllBytes(chemin))).Replace("-", "").Equals(v.steam_dll, StringComparison.OrdinalIgnoreCase);
    }

    public static bool SteamManque(Version_ v) { return SteamVoulu(v) && !BonneDll(Path.Combine(Jeu, DLL), v); }

    // Pose le fichier de Valve dans le dossier donné. Un échec n'empêche jamais de jouer : seul le jeu en ligne par Steam manque.
    public bool PoserSteam(Version_ v, string ou)
    {
        if (!SteamVoulu(v)) return true;
        try
        {
            string but = Path.Combine(ou, DLL), ancien = Path.Combine(Jeu, DLL);
            if (BonneDll(but, v)) return true;
            if (BonneDll(ancien, v)) { File.Copy(ancien, but, true); return true; }
            string part = Path.Combine(Dossier, "module-steam.part");
            if (File.Exists(part) && new FileInfo(part).Length >= v.steam_taille) File.Delete(part);
            Telecharger(v.steam_url, v.steam_taille, part, "Module Steam", 2);
            if (!Empreinte(part).Equals(v.steam_sha256, StringComparison.OrdinalIgnoreCase)) { File.Delete(part); return false; }
            using (ZipArchive a = ZipFile.OpenRead(part)) a.GetEntry("addons/godotsteam/win64/" + DLL).ExtractToFile(but, true);
            File.Delete(part);
            return BonneDll(but, v);
        }
        catch (OperationCanceledException) { throw; }
        catch (Exception) { return false; }
    }

    public static string Installee()
    {
        string v = Path.Combine(Jeu, "version.txt");
        return File.Exists(Exe) && File.Exists(v) ? File.ReadAllText(v).Trim() : "";
    }

    public static Version_ Derniere()
    {
        HttpWebRequest r = Demande(Source + "version.json");
        r.CachePolicy = new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore);
        using (WebResponse w = r.GetResponse())
        using (StreamReader s = new StreamReader(w.GetResponseStream()))
        {
            Version_ v = new JavaScriptSerializer().Deserialize<Version_>(s.ReadToEnd());
            if (v == null || string.IsNullOrEmpty(v.fichier) || v.fichier != Path.GetFileName(v.fichier) || v.sha256 == null || v.sha256.Length != 64 || v.taille <= 0)
                throw new Souci("La fiche de version est illisible.");
            return v;
        }
    }

    // Rend faux si le jeu est installé mais sans son module Steam
    public bool Installer(Version_ v)
    {
        Directory.CreateDirectory(Dossier);
        string part = Path.Combine(Dossier, "telechargement-" + v.sha256.Substring(0, 12) + ".part");
        foreach (string f in Directory.GetFiles(Dossier, "telechargement-*.part"))       // celui d'une ancienne version ne sert plus
            if (!string.Equals(f, part, StringComparison.OrdinalIgnoreCase)) File.Delete(f);
        long deja = File.Exists(part) ? new FileInfo(part).Length : 0;
        long libre = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Dossier))).AvailableFreeSpace;
        long besoin = v.taille - deja + v.installe + 200L * 1024 * 1024;
        if (libre < besoin)
            throw new Souci("Il manque de la place sur le disque : il faut " + Go(besoin) + ", il reste " + Go(libre) + ".");
        Telecharger(Source + v.fichier, v.taille, part, "Téléchargement", 6);
        Dire("Vérification", 0, "");
        if (!Empreinte(part).Equals(v.sha256, StringComparison.OrdinalIgnoreCase))
        {
            File.Delete(part);
            throw new Souci("Le fichier reçu est abîmé. Relance le téléchargement.");
        }
        bool steam = Deplier(part, v);
        File.Delete(part);
        return steam;
    }

    void Telecharger(string url, long taille, string part, string titre, int essais)
    {
        int rates = 0;
        Stopwatch montre = Stopwatch.StartNew();
        while (true)
        {
            long deja = File.Exists(part) ? new FileInfo(part).Length : 0;
            if (deja > taille) { File.Delete(part); deja = 0; }
            if (deja == taille) return;
            try
            {
                HttpWebRequest r = Demande(url);
                if (deja > 0) r.AddRange(deja);
                using (HttpWebResponse w = (HttpWebResponse)r.GetResponse())
                {
                    bool suite = w.StatusCode == HttpStatusCode.PartialContent;
                    if (!suite) deja = 0;
                    using (Stream s = w.GetResponseStream())
                    using (FileStream f = new FileStream(part, suite ? FileMode.Append : FileMode.Create))
                    {
                        byte[] b = new byte[1 << 17];
                        long fait = deja, repere = deja;
                        double t0 = montre.Elapsed.TotalSeconds, debit = 0;
                        int n;
                        while ((n = s.Read(b, 0, b.Length)) > 0)
                        {
                            if (Stop) throw new OperationCanceledException();
                            f.Write(b, 0, n);
                            fait += n;
                            if (fait > taille) throw new Souci("Le fichier reçu n'a pas la bonne taille.");
                            double t = montre.Elapsed.TotalSeconds;
                            if (t - t0 > 0.4)
                            {
                                double d = (fait - repere) / (t - t0);
                                debit = debit == 0 ? d : debit * 0.8 + d * 0.2;
                                t0 = t; repere = fait; rates = 0;
                                Dire(titre, (double)fait / taille, Go(fait) + " sur " + Go(taille) + "   ·   " + (debit / 1048576).ToString("0.0") + " Mo/s   ·   " + Reste((taille - fait) / Math.Max(debit, 1)));
                            }
                        }
                    }
                }
            }
            catch (Exception e)
            {
                if (e is OperationCanceledException || e is Souci) throw;
                if (!(e is WebException || e is IOException)) throw;
                if (++rates > essais) throw new Souci("La connexion a lâché. Relance : le téléchargement reprendra où il en était.");
                Dire("La connexion a coupé, nouvel essai…", (double)deja / taille, "");
                for (int i = 0; i < rates * 10 && !Stop; i++) Thread.Sleep(100);
                if (Stop) throw new OperationCanceledException();
            }
        }
    }

    string Empreinte(string chemin)
    {
        using (SHA256 h = SHA256.Create())
        using (FileStream f = File.OpenRead(chemin))
        {
            byte[] b = new byte[1 << 20];
            long fait = 0;
            int n;
            while ((n = f.Read(b, 0, b.Length)) > 0)
            {
                if (Stop) throw new OperationCanceledException();
                h.TransformBlock(b, 0, n, null, 0);
                fait += n;
                Dire("Vérification", (double)fait / f.Length, "");
            }
            h.TransformFinalBlock(b, 0, 0);
            return BitConverter.ToString(h.Hash).Replace("-", "");
        }
    }

    // Les seuls dossiers que ce programme efface sont ceux qu'il a créés lui-même, à côté du jeu.
    bool Deplier(string zip, Version_ v)
    {
        string neuf = Path.Combine(Dossier, "jeu-nouveau"), vieux = Path.Combine(Dossier, "jeu-ancien");
        Effacer(neuf);
        Effacer(vieux);
        Directory.CreateDirectory(neuf);
        string racine = Path.GetFullPath(neuf) + Path.DirectorySeparatorChar;
        using (ZipArchive a = ZipFile.OpenRead(zip))
        {
            long total = 0, fait = 0;
            foreach (ZipArchiveEntry e in a.Entries) total += e.Length;
            byte[] b = new byte[1 << 20];
            foreach (ZipArchiveEntry e in a.Entries)
            {
                string but = Path.GetFullPath(Path.Combine(neuf, e.FullName));
                if (!but.StartsWith(racine, StringComparison.OrdinalIgnoreCase)) throw new Souci("L'archive est anormale.");
                if (e.FullName.EndsWith("/")) { Directory.CreateDirectory(but); continue; }
                Directory.CreateDirectory(Path.GetDirectoryName(but));
                using (Stream s = e.Open())
                using (FileStream f = File.Create(but))
                {
                    int n;
                    while ((n = s.Read(b, 0, b.Length)) > 0)
                    {
                        if (Stop) throw new OperationCanceledException();
                        f.Write(b, 0, n);
                        fait += n;
                        Dire("Installation", (double)fait / Math.Max(total, 1), "");
                    }
                }
            }
        }
        if (!File.Exists(Path.Combine(neuf, "onirique.exe"))) throw new Souci("L'archive ne contient pas le jeu.");
        bool steam = PoserSteam(v, neuf);
        try
        {
            if (Directory.Exists(Jeu)) Directory.Move(Jeu, vieux);
        }
        catch (IOException) { throw new Souci("Le jeu est encore ouvert : ferme-le, puis recommence."); }
        catch (UnauthorizedAccessException) { throw new Souci("Le jeu est encore ouvert : ferme-le, puis recommence."); }
        try { Directory.Move(neuf, Jeu); }
        catch
        {
            if (Directory.Exists(vieux) && !Directory.Exists(Jeu)) Directory.Move(vieux, Jeu);
            throw new Souci("Windows n'a pas laissé ranger le jeu (un antivirus, peut-être). Recommence.");
        }
        try { Effacer(vieux); } catch (IOException) { } catch (UnauthorizedAccessException) { }
        return steam;
    }

    static void Effacer(string d) { if (Directory.Exists(d)) Directory.Delete(d, true); }

    public static void Raccourci()
    {
        string moi = Path.Combine(Dossier, "Onirique.exe");
        string ici = Application.ExecutablePath;
        if (!string.Equals(ici, moi, StringComparison.OrdinalIgnoreCase)) File.Copy(ici, moi, true);      // le raccourci survit au ménage des téléchargements
        Type t = Type.GetTypeFromProgID("WScript.Shell");
        object sh = Activator.CreateInstance(t);
        object l = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, sh, new object[] { Path.Combine(Bureau, "Onirique.lnk") });
        Type tl = l.GetType();
        tl.InvokeMember("TargetPath", BindingFlags.SetProperty, null, l, new object[] { moi });
        tl.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, l, new object[] { Dossier });
        tl.InvokeMember("Save", BindingFlags.InvokeMethod, null, l, null);
    }

    // Un téléchargeur plus récent, reçu à part, remplace celui que lance le raccourci
    public static void SeRanger()
    {
        try
        {
            string moi = Path.Combine(Dossier, "Onirique.exe"), ici = Application.ExecutablePath;
            if (File.Exists(moi) && !string.Equals(ici, moi, StringComparison.OrdinalIgnoreCase)) File.Copy(ici, moi, true);
        }
        catch (Exception) { }
    }

    public static void Jouer()
    {
        ProcessStartInfo p = new ProcessStartInfo(Exe);
        p.WorkingDirectory = Jeu;
        p.UseShellExecute = false;
        Process.Start(p);
    }

    public static string Go(long o) { return o >= 1000000000 ? (o / 1e9).ToString("0.00") + " Go" : (o / 1e6).ToString("0") + " Mo"; }

    static string Reste(double s)
    {
        if (s > 5400) return "encore " + (s / 3600).ToString("0.0") + " h";
        return s > 90 ? "encore " + Math.Ceiling(s / 60) + " min" : "encore " + Math.Ceiling(s) + " s";
    }
}

class Fenetre : Form
{
    static readonly Color Nuit = Color.FromArgb(16, 12, 28), Violet = Color.FromArgb(124, 72, 214), Or = Color.FromArgb(255, 200, 60), Creme = Color.FromArgb(255, 252, 244);
    readonly object _verrou = new object();
    string _etape = "Je regarde s'il y a du nouveau…", _detail = "", _bouton = "";
    double _k = 0;
    bool _survol, _raccourci = true, _occupe = true;
    Version_ _v;
    Moteur _m;
    readonly System.Windows.Forms.Timer _horloge = new System.Windows.Forms.Timer();
    readonly Font _titre = new Font("Segoe UI", 44, FontStyle.Bold, GraphicsUnit.Pixel), _gros = new Font("Segoe UI", 22, FontStyle.Bold, GraphicsUnit.Pixel),
        _moyen = new Font("Segoe UI", 17, FontStyle.Regular, GraphicsUnit.Pixel), _petit = new Font("Segoe UI", 14, FontStyle.Regular, GraphicsUnit.Pixel);
    readonly Rectangle _zone = new Rectangle(40, 262, 250, 58), _case = new Rectangle(312, 280, 330, 24);
    readonly Image _logo;

    public Fenetre()
    {
        Text = "Onirique";
        ClientSize = new Size(680, 350);
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Nuit;
        DoubleBuffered = true;
        KeyPreview = true;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("icone.png")) _logo = s == null ? null : new Bitmap(s);
        _horloge.Interval = 60;
        _horloge.Tick += delegate { Invalidate(); };
        _horloge.Start();
        Shown += delegate { Chercher(); };
        FormClosing += delegate { if (_m != null) _m.Stop = true; };
        KeyDown += delegate(object o, KeyEventArgs e) { if (e.KeyCode == Keys.Enter || e.KeyCode == Keys.Space) Appuyer(); };
        MouseMove += delegate(object o, MouseEventArgs e)
        {
            _survol = _zone.Contains(e.Location) && _bouton != "";
            Cursor = _survol || (CaseVisible() && _case.Contains(e.Location)) ? Cursors.Hand : Cursors.Default;
        };
        MouseClick += delegate(object o, MouseEventArgs e)
        {
            if (_zone.Contains(e.Location)) Appuyer();
            else if (CaseVisible() && _case.Contains(e.Location)) _raccourci = !_raccourci;
        };
    }

    const string SansSteam = "   ·   sans Steam pour cette fois : je réessaierai au prochain lancement";

    bool CaseVisible() { return _bouton == "INSTALLER"; }

    void Etat(string etape, double k, string detail, string bouton)
    {
        lock (_verrou) { _etape = etape; _k = k; _detail = detail; _bouton = bouton; }
    }

    void EnFond(ThreadStart f)
    {
        Thread t = new Thread(f);
        t.IsBackground = true;
        t.Start();
    }

    void Chercher()
    {
        _occupe = true;
        Etat("Je regarde s'il y a du nouveau…", 0, "", "");
        EnFond(delegate
        {
            string ici = Moteur.Installee();
            try
            {
                _v = Moteur.Derniere();
                if (ici == _v.version && Moteur.SteamManque(_v))
                {
                    Moteur m = new Moteur();
                    _m = m;
                    m.Dire = delegate(string e, double k, string d) { Etat(e, k, d, "ARRÊTER"); };
                    bool ok = false;
                    try { ok = m.PoserSteam(_v, Moteur.Jeu); } catch (OperationCanceledException) { }
                    Etat("Le jeu est prêt.", 1, "Version " + ici + (ok ? "" : SansSteam), "JOUER");
                }
                else if (ici == _v.version) Etat("Le jeu est prêt.", 1, "Version " + ici, "JOUER");
                else if (ici == "") Etat("Le jeu n'est pas encore installé.", 0, Moteur.Go(_v.taille) + " à télécharger, " + Moteur.Go(_v.installe) + " sur le disque", "INSTALLER");
                else Etat("Une nouvelle version est arrivée !", 0, "Tu as la " + ici + ", voici la " + _v.version + "   ·   " + Moteur.Go(_v.taille), "METTRE À JOUR");
            }
            catch (Exception)
            {
                if (ici != "") Etat("Pas de connexion, mais le jeu est prêt.", 1, "Version " + ici, "JOUER");
                else Etat("Impossible de joindre le serveur.", 0, "Vérifie ta connexion à Internet.", "RÉESSAYER");
            }
            _occupe = false;
        });
    }

    void Appuyer()
    {
        if (_bouton == "ARRÊTER") { if (_m != null) _m.Stop = true; return; }
        if (_occupe) return;
        if (_bouton == "JOUER")
        {
            try { Moteur.Jouer(); Close(); }
            catch (Exception e) { Etat("Le jeu n'a pas voulu démarrer.", 0, e.Message, "JOUER"); }
        }
        else if (_bouton == "RÉESSAYER") Chercher();
        else if (_bouton != "") Lancer();
    }

    void Lancer()
    {
        _occupe = true;
        bool premier = Moteur.Installee() == "", raccourci = _raccourci && CaseVisible();
        Version_ v = _v;
        Moteur m = new Moteur();
        _m = m;
        m.Dire = delegate(string e, double k, string d) { Etat(e, k, d, "ARRÊTER"); };
        Etat("Téléchargement", 0, "", "ARRÊTER");
        EnFond(delegate
        {
            try
            {
                string mot = "Version " + v.version + (m.Installer(v) ? "" : SansSteam);
                if (raccourci) try { Moteur.Raccourci(); mot += "   ·   raccourci posé sur le Bureau"; } catch (Exception) { mot += "   ·   le raccourci n'a pas pu être posé"; }
                Etat("C'est prêt. Bon rêve !", 1, mot, "JOUER");
            }
            catch (OperationCanceledException) { Etat("En pause.", _k, "Le téléchargement reprendra où il en était.", premier ? "INSTALLER" : "METTRE À JOUR"); }
            catch (Exception e) { Etat("Quelque chose a coincé.", 0, e.Message, "RÉESSAYER"); }
            _occupe = false;
        });
    }

    protected override void OnPaint(PaintEventArgs a)
    {
        string etape, detail, bouton;
        double k;
        lock (_verrou) { etape = _etape; detail = _detail; bouton = _bouton; k = Math.Max(0, Math.Min(1, _k)); }
        Graphics g = a.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;
        using (Brush b = new SolidBrush(Color.FromArgb(34, 24, 62))) g.FillPolygon(b, new[] { new Point(430, 0), new Point(680, 0), new Point(680, 350), new Point(330, 350) });
        if (_logo != null) g.DrawImage(_logo, 505, 14, 150, 150);
        using (Brush o = new SolidBrush(Or)) using (Brush c = new SolidBrush(Creme)) using (Brush d = new SolidBrush(Color.FromArgb(178, 168, 205)))
        {
            g.DrawString("ONIRIQUE", _titre, o, 32, 24);
            g.DrawString("Le monde du dessus t'attend.", _moyen, d, 38, 82);
            g.DrawString(etape, _gros, c, 36, 146);
            g.DrawString(detail, _petit, d, new RectangleF(38, 178, 610, 40));
            Rectangle r = new Rectangle(40, 224, 600, 14);
            using (Brush f = new SolidBrush(Color.FromArgb(52, 40, 84))) g.FillRectangle(f, r);
            if (k > 0) using (Brush f = new LinearGradientBrush(new Rectangle(40, 224, 600, 14), Violet, Or, 0f)) g.FillRectangle(f, 40, 224, (int)(600 * k), 14);
            if (bouton != "")
            {
                Point[] p = { new Point(_zone.X + 10, _zone.Y), new Point(_zone.Right, _zone.Y), new Point(_zone.Right - 10, _zone.Bottom), new Point(_zone.X, _zone.Bottom) };
                using (Brush f = new SolidBrush(_survol ? Creme : Or)) g.FillPolygon(f, p);
                using (Brush n = new SolidBrush(Nuit)) using (StringFormat s = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center }) g.DrawString(bouton, _gros, n, _zone, s);
            }
            if (bouton == "INSTALLER")
            {
                using (Pen p = new Pen(Or, 2)) g.DrawRectangle(p, _case.X, _case.Y + 2, 18, 18);
                if (_raccourci) g.FillRectangle(o, _case.X + 5, _case.Y + 7, 9, 9);
                g.DrawString("Poser un raccourci sur le Bureau", _petit, c, _case.X + 26, _case.Y + 1);
            }
        }
    }

    [STAThread]
    static int Main(string[] args)
    {
        ServicePointManager.SecurityProtocol |= (SecurityProtocolType)3072;        // TLS 1.2, que GitHub exige
#if ESSAI
        // essai automatique : <dossier> [arret=<part de 0 à 1>] ; écrit ce qui se passe dans <dossier>\essai.txt
        if (args.Length > 0)
        {
            Moteur.Dossier = args[0];
            if (args.Length > 1 && args[1] == "photos")      // la fenêtre à chaque étape, en images
            {
                Application.EnableVisualStyles();
                Moteur.Bureau = args[0];
                Fenetre f = new Fenetre();
                f._raccourci = false;
                int i = 0;
                System.Windows.Forms.Timer h = new System.Windows.Forms.Timer { Interval = 1500 };
                h.Tick += delegate
                {
                    using (Bitmap b = new Bitmap(f.Width, f.Height)) { f.DrawToBitmap(b, new Rectangle(0, 0, f.Width, f.Height)); b.Save(Path.Combine(args[0], "photo" + i + ".png")); }
                    if (i == 0) { f._raccourci = true; f.Invalidate(); }
                    if (i == 1) f.Appuyer();
                    if (f._bouton == "JOUER" || ++i > 25) { h.Stop(); f.Close(); }
                };
                h.Start();
                Application.Run(f);
                return 0;
            }
            double arret = args.Length > 1 && args[1] != "steam" ? double.Parse(args[1], System.Globalization.CultureInfo.InvariantCulture) : 2;
            List<string> l = new List<string>();
            Moteur m = new Moteur();
            string avant = "";
            m.Dire = delegate(string e, double k, string d) { if (e != avant) { l.Add(e + " " + k.ToString("0.00") + " " + d); avant = e; } if (e == "Téléchargement" && k >= arret) m.Stop = true; };
            int code = 0;
            try { l.Add("installée : " + Moteur.Installee()); Version_ v = Moteur.Derniere();
                if (args.Length > 1 && args[1] == "steam") l.Add("manque " + Moteur.SteamManque(v) + ", posé " + m.PoserSteam(v, Moteur.Jeu));
                else l.Add("steam " + m.Installer(v));
                l.Add("fini : " + Moteur.Installee()); }
            catch (Exception e) { l.Add(e.GetType().Name + " : " + e.Message); code = 1; }
            Directory.CreateDirectory(args[0]);
            File.AppendAllLines(Path.Combine(args[0], "essai.txt"), l);
            return code;
        }
#endif
        Application.EnableVisualStyles();
        Moteur.SeRanger();
        bool seul;
        using (Mutex x = new Mutex(true, "OniriqueTelechargeur", out seul))
        {
            if (seul) Application.Run(new Fenetre());
        }
        return 0;
    }
}
