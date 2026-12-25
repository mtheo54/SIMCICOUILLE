"""Compile le launcher avec le compilateur C# fourni avec Windows : python tools/publier/telechargeur.py <dossier de sortie> [essai] [version=0.1.N]"""
import os, subprocess, sys
from pathlib import Path

ICI = Path(__file__).resolve().parent
CSC = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
sortie = Path(sys.argv[1]).resolve()
essai = "essai" in sys.argv
exe = sortie / ("essai-telechargeur.exe" if essai else "Onirique-Telechargeur.exe")
manifeste = sortie / "telechargeur.manifest"
# sans droits d'administrateur ; net sur les écrans agrandis
manifeste.write_text("""<?xml version="1.0" encoding="utf-8"?>
<assembly manifestVersion="1.0" xmlns="urn:schemas-microsoft-com:asm.v1">
  <assemblyIdentity version="1.0.0.0" name="Onirique.Telechargeur"/>
  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v2"><security><requestedPrivileges xmlns="urn:schemas-microsoft-com:asm.v3"><requestedExecutionLevel level="asInvoker" uiAccess="false"/></requestedPrivileges></security></trustInfo>
</assembly>
""", encoding="utf-8")
version = next((x[8:] for x in sys.argv if x.startswith("version=")), "0.1.0").split(".")[-1]      # 2.0.N.0 : les tout premiers étaient en 1.0.0.0
info = sortie / "telechargeur-version.cs"
info.write_text('[assembly: System.Reflection.AssemblyVersion("2.0.%s.0")]\n' % int(version), encoding="utf-8")
r = subprocess.run([str(CSC), "/nologo", "/target:winexe", "/optimize+", "/platform:anycpu", "/codepage:65001", "/out:%s" % exe, "/win32icon:%s" % (ICI / "onirique.ico"),
                    "/win32manifest:%s" % manifeste, "/resource:%s,icone.png" % (ICI / "icone.png"), "/r:System.Web.Extensions.dll", "/r:System.IO.Compression.dll",
                    "/r:System.IO.Compression.FileSystem.dll"] + (["/define:ESSAI"] if essai else []) + [str(ICI / "Telechargeur.cs"), str(info)], capture_output=True)
print(r.stdout.decode("cp850", "replace") or "%s : %d Ko" % (exe.name, exe.stat().st_size // 1024))
info.unlink()
manifeste.unlink()
sys.exit(r.returncode)
