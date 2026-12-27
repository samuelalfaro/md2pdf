import sys, subprocess, re, warnings
warnings.filterwarnings("ignore")
import pymupdf, pypdfium2 as pdfium
pdf=sys.argv[1]; exp=open(sys.argv[2],encoding='utf-8').read().rstrip('\n')
engines={
 "poppler -raw": lambda: subprocess.run(["pdftotext","-raw",pdf,"-"],capture_output=True,text=True).stdout,
 "poppler (defecto)": lambda: subprocess.run(["pdftotext",pdf,"-"],capture_output=True,text=True).stdout,
 "MuPDF (Sumatra)": lambda: pymupdf.open(pdf)[0].get_text("text"),
 "PDFium (Edge/Chrome)": lambda: pdfium.PdfDocument(pdf)[0].get_textpage().get_text_range().replace('\r\n','\n'),
}
marks=["=== V1","=== V2"]
for name,fn in engines.items():
    t=fn().replace('\r\n','\n')
    res=[]
    for i,m in enumerate(marks):
        a=t.find(m)
        if a<0: res.append("?"); continue
        a=t.find('\n',a)+1
        b=t.find(marks[i+1],a) if i+1<len(marks) else len(t)
        seg=t[a:b].strip('\n')
        seg=re.sub(r'\n1\s*$','',seg).rstrip('\n \x0c')
        norm=lambda x:"\n".join(l if l.strip() else "" for l in x.split("\n"))
        res.append("EXACTO" if seg==exp else ("exacto*" if norm(seg)==norm(exp) else "difiere"))
    print("(* = igual salvo que las lineas en blanco llevan un espacio)") if name.startswith("poppler -raw") else None
    print(f"{name:22}", "  ".join(f"V{i+1}:{r}" for i,r in enumerate(res)))
