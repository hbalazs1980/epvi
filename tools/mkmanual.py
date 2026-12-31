#!/usr/bin/env python3
"""mkmanual.py: the EPVI user manual (HTML, printed to PDF by docs.sh).

Sources:
  README.md               chapters 1-5 (the full feature list) and the
                          change history (appendix)
  docs/gyors_kezdes.md    chapter 1: quick start, eight steps with pictures
  docs/kezikonyv_eleje.md chapter 2: first steps (modes, basic keys)
  PAGES=file.json         heading id -> page (docs.sh: from a first print),
                          printed in the table of contents
  docs/kepek/*.png        the screenshots (made by test/doc*.src)
  FIGS below              which picture goes after which heading

Only the Markdown that the README uses is understood: # headings,
paragraphs, * and 1. lists (nested by indent), | tables |, 4-space code
blocks, `code`, **bold**, ![picture](file) and [links](url).

Usage: tools/mkmanual.py OUT.html
"""
import html, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# heading text (start) -> [(picture, caption)]; README pictures come too
FIGS = {
    'A képernyő': [('welcome.png', 'Indulás után: a státuszsorban a verzió, a build száma és a git azonosító')],
    'Módok': [('insert.png', 'Beszúró mód (-- INSERT --) sorszámokkal (:set nu)')],
    'Beszúrás': [('complete.png', 'Ctrl-N: az add("en kezdet kiegészítése a szöveg szavaiból: add("enterprise')],
    'Keresés': [('incsearch.png', 'incsearch: a /items\\[i minta gépelés közben már a találatra ugrik')],
    'Regiszterek': [('reg.png', 'A :reg kimenete: a névtelen, a 0 (utolsó másolás), az "a és a "b regiszter')],
    'Ex parancsok': [('subconfirm.png', ':%s/count/total/gc: minden találatnál kérdez (y/n/a/q/l)'),
                     ('history.png', 'Parancssori előzmények: :s + fel nyíl = az utolsó :s parancs'),
                     ('tabcomp.png', 'TAB-kiegészítés: :set h TAB = :set hls'),
                     ('info.png', 'Ctrl-G: a fájl neve, állapota és mérete')],
    'BASIC-program futtatása': [('run_edit.png', 'A BASIC-program az EPVI-ben (az EPBASH shellből indítva)'),
                                ('run_basic.png', 'A :run után: az IS-BASIC lefuttatta, az :epvi visszavisz')],
    'Szintaxiskiemelés': [],
    'Behajtás': [('fold.png', 'Két behajtás: zf% a { soron (14 sor), zfap egy bekezdésen')],
}
SKIP_IMG = {'help1.png'}   # README pictures shown elsewhere in the manual

def inline(t):
    codes = []
    def keep(m):
        codes.append('<code>' + html.escape(m.group(1)) + '</code>')
        return '\x00%d\x00' % (len(codes) - 1)
    t = fmt(re.sub(r'`([^`]+)`', keep, t))
    return re.sub('\x00(\\d+)\x00', lambda m: codes[int(m.group(1))], t)

def fmt(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', t)
    t = re.sub(r'\[([^\]]+)\]\(([^)]+)\)', r'<a href="\2">\1</a>', t)
    return t

_n = [0]
def slug(t):
    _n[0] += 1
    return 's%d' % _n[0]

class Doc:
    def __init__(self):
        self.out = []
        self.toc = []
        self.fig = 0
        self.readme = False

    def figure(self, name, cap):
        self.fig += 1
        self.out.append('<figure><img src="%s"><figcaption>%d. ábra. %s</figcaption></figure>'
                        % ('kepek/' + name, self.fig, html.escape(cap)))

    def heading(self, level, text):
        sid = slug(text + str(len(self.toc)))
        if level <= 3:
            self.toc.append((level, text, sid))
        cls = ' class="chap"' if level == 2 else ''
        self.out.append('<h%d id="%s"%s>%s</h%d>' % (level, sid, cls, inline(text), level))
        bare = re.sub(r'^\d+\. ', '', text)
        for key, figs in FIGS.items():
            if bare.startswith(key):
                for f in figs:
                    self.figure(*f)

    def convert(self, lines):
        i = 0
        n = len(lines)
        para = []

        def flush():
            if para:
                t = ' '.join(s.strip() for s in para)
                m = re.match(r'^\*\*(.+?)\*\*(.*)$', t)
                self.out.append('<p>' + inline(t) + '</p>')
                if m:
                    for key, figs in FIGS.items():
                        if m.group(1).startswith(key):
                            for f in figs:
                                self.figure(*f)
                para.clear()

        while i < n:
            ln = lines[i].rstrip('\n')
            if not ln.strip():
                flush(); i += 1; continue
            m = re.match(r'^(#{1,4}) (.*)$', ln)
            if m:
                flush(); self.heading(len(m.group(1)), m.group(2)); i += 1; continue
            imgs = re.findall(r'!\[([^\]]*)\]\(([^)]+)\)', ln)
            if imgs and re.fullmatch(r'(\s*!\[[^\]]*\]\([^)]+\))+\s*', ln):
                flush()
                for cap, path in imgs:
                    name = os.path.basename(path)
                    if not (self.readme and name in SKIP_IMG):
                        self.figure(name, cap)
                i += 1; continue
            if ln.startswith('```'):
                flush()
                block = []
                i += 1
                while i < n and not lines[i].startswith('```'):
                    block.append(lines[i].rstrip('\n'))
                    i += 1
                i += 1
                self.out.append('<pre>' + html.escape('\n'.join(block)) + '</pre>')
                continue
            if ln.startswith('> '):
                flush()
                q = []
                while i < n and lines[i].startswith('>'):
                    q.append(lines[i][1:].strip())
                    i += 1
                self.out.append('<blockquote>' + inline(' '.join(q)) + '</blockquote>')
                continue
            if ln.startswith('    ') and not para:
                block = []
                while i < n and (lines[i].startswith('    ') or not lines[i].strip()):
                    block.append(lines[i][4:].rstrip('\n'))
                    i += 1
                while block and not block[-1].strip():
                    block.pop()
                self.out.append('<pre>' + html.escape('\n'.join(block)) + '</pre>')
                continue
            if ln.startswith('|'):
                flush()
                rows = []
                while i < n and lines[i].startswith('|'):
                    rows.append(lines[i].strip())
                    i += 1
                self.table(rows)
                continue
            if re.match(r'^\s*(\*|\d+\.) ', ln):
                flush()
                i = self.lst(lines, i)
                continue
            if ln.strip() == '---':
                flush(); i += 1; continue
            para.append(ln)
            i += 1
        flush()

    def table(self, rows):
        cells = [[c.strip() for c in re.split(r'(?<!\\)\|', r.strip('|'))] for r in rows]
        self.out.append('<table>')
        for k, row in enumerate(cells):
            if k == 1 and all(re.match(r'^:?-+:?$', c) for c in row):
                continue
            tag = 'th' if k == 0 else 'td'
            self.out.append('<tr>' + ''.join('<%s>%s</%s>' % (tag, inline(c.replace('\\|', '|')), tag) for c in row) + '</tr>')
        self.out.append('</table>')

    def lst(self, lines, i):
        n = len(lines)
        stack = []      # (indent, tag)
        item = None

        def close_item():
            nonlocal item
            if item is not None:
                self.out.append(inline(' '.join(item)))
                item = None

        while i < n:
            ln = lines[i].rstrip('\n')
            m = re.match(r'^(\s*)(\*|\d+\.) (.*)$', ln)
            if m:
                close_item()
                ind = len(m.group(1))
                tag = 'ul' if m.group(2) == '*' else 'ol'
                if not stack or ind > stack[-1][0]:
                    self.out.append('<%s>' % tag)
                    stack.append((ind, tag))
                else:
                    while stack and ind < stack[-1][0]:
                        self.out.append('</li></%s>' % stack.pop()[1])
                    self.out.append('</li>')
                self.out.append('<li>')
                item = [m.group(3)]
                i += 1
                continue
            if ln.strip() and ln.startswith(' ') and stack:
                if item is None:
                    item = []
                item.append(ln.strip())
                i += 1
                continue
            break
        close_item()
        while stack:
            self.out.append('</li></%s>' % stack.pop()[1])
        return i

def split_readme(text):
    """-> (title, intro lines, changes lines, chapters lines)"""
    lines = text.split('\n')
    title = lines[0].lstrip('# ').strip()
    changes, chapters = [], []
    part = 'intro'
    intro = []
    for ln in lines[1:]:
        if ln.startswith('## Tartalom'):
            part = 'toc'; continue
        if ln.startswith(('### Újdonságok', '### Javítás', '### Verziók')):
            part = 'changes'
        elif re.match(r'^## \d', ln):
            part = 'chap'
        if part == 'intro':
            intro.append(ln)
        elif part == 'changes':
            changes.append(ln)
        elif part == 'chap':
            chapters.append(ln)
    return title, intro, changes, chapters

CSS = """
@page{size:A4;margin:15mm 15mm 16mm 15mm;
  @bottom-center{content:counter(page);font:8pt "DejaVu Sans";color:#666}}
body{margin:0;font-family:"DejaVu Sans",Arial,sans-serif;font-size:9.6pt;color:#111;line-height:1.38}
h1{font-size:22pt;color:#0a6a3d;margin:0}
h2{font-size:15pt;color:#0a6a3d;border-bottom:2px solid #0a6a3d;padding-bottom:1mm;margin:0 0 3mm}
h2.chap{break-before:page}
blockquote{margin:3mm 0;padding:2mm 4mm;border-left:3px solid #1b6b45;background:#f2f7f4}
h3{font-size:11.5pt;color:#0a6a3d;margin:5mm 0 1.5mm;break-after:avoid}
h4{font-size:10pt;margin:3mm 0 1mm}
p{margin:1.4mm 0}
code{font-family:"DejaVu Sans Mono",monospace;font-size:8.8pt;background:#eef3f0;padding:0 .6mm;border-radius:1mm}
pre{font-family:"DejaVu Sans Mono",monospace;font-size:8.8pt;background:#eef3f0;padding:2mm 3mm;border-left:3px solid #0a6a3d;break-inside:avoid}
table{border-collapse:collapse;width:100%;margin:2mm 0;break-inside:auto}
tr{break-inside:avoid}
th{background:#0a6a3d;color:#fff;text-align:left;padding:1mm 2mm;font-weight:bold}
td{border:1px solid #c8d8d0;padding:1mm 2mm;vertical-align:top}
td:first-child{min-width:22mm}
td code{overflow-wrap:anywhere}
ul,ol{margin:1mm 0 1mm 0;padding-left:6mm}
li{margin:.6mm 0}
figure{margin:3mm 0;text-align:center;break-inside:avoid}
figure img{width:118mm;border:1px solid #333}
figcaption{font-size:8.5pt;color:#444;margin-top:1mm}
@page :first{margin:0;@bottom-center{content:none}}
.cover{position:relative;height:297mm;box-sizing:border-box;padding:34mm 22mm 0;background:#0d1a3a;color:#e9eefb;display:grid;grid-template-columns:1fr auto;align-content:start}
.cover>*{grid-column:1/3}
.cover::before{content:"";grid-column:1/3;height:5mm;margin-bottom:14mm;background:linear-gradient(90deg,#e33 0 20%,#f80 20% 40%,#fd0 40% 60%,#2b5 60% 80%,#28f 80%)}
.cover h1{grid-column:1;align-self:baseline;font-size:46pt;line-height:1.2;margin:0;padding:0;border:0;color:#fff}
.cover h1+p{grid-column:2;align-self:baseline;font-size:15pt;line-height:1.2;color:#ffd84a;margin:0}
.cover p{font-size:10.5pt;line-height:1.45;margin:3mm 0 0}
.cover .figs{display:flex;justify-content:center;margin:14mm 0 0}
.cover figure{margin:0;flex:0 0 98mm}
.cover img{box-sizing:border-box;width:100%;border:1.2mm solid #2b3f78}
.cover .logo{grid-column:auto;position:absolute;left:60mm;width:90mm;bottom:18mm}
.cover .logo img{display:block;width:90mm;height:auto;border:0}
.toc{break-before:page}
.toc div{margin:.8mm 0}
.toc .l2{font-weight:bold;margin-top:2.5mm}
.toc .l3{padding-left:7mm}
.toc a{color:#111;text-decoration:none;display:flex;align-items:baseline}
.toc .t{flex:0 1 auto}
.toc .d{flex:1 1 auto;border-bottom:1px dotted #999;margin:0 1.5mm;min-width:5mm}
.toc .p{flex:0 0 auto;text-align:right;min-width:7mm}
.toc .l3 .p{font-weight:normal}
.box{background:#eef7f1;border-left:3px solid #0a6a3d;padding:2mm 3mm;margin:2mm 0}
"""

def main():
    out_path = sys.argv[1]
    readme = open(os.path.join(ROOT, 'README.md'), encoding='utf-8').read()
    title, intro, changes, chapters = split_readme(readme)
    ver = re.search(r'EPVI ([\d.]+)', title).group(1)
    build = os.environ.get('EPVI_ID', '')
    eleje = open(os.path.join(ROOT, 'docs', 'kezikonyv_eleje.md'), encoding='utf-8').read().split('\n')

    telep = open(os.path.join(ROOT, 'docs', 'telepites.md'), encoding='utf-8').read().split('\n')
    gyors = open(os.path.join(ROOT, 'docs', 'gyors_kezdes.md'), encoding='utf-8').read().split('\n')
    d = Doc()
    d.convert(telep)
    d.convert(gyors)
    d.convert(eleje)
    # the README chapters move three numbers up (1 = installation, 2 = quick
    # start, 3 = first steps; Balazs 2026-12-31: quick start always right
    # after the installation); after the feature list comes the common
    # chapter (docs/kozos.md, the same in the EPVI, EPBASH and EPZ80
    # manuals): README 5- move four up
    def renum(k):
        return k + 3 if k <= 4 else k + 4
    def refs(ln):
        return re.sub(r'\b(\d)\. fejezet', lambda m: '%d. fejezet' % renum(int(m.group(1))), ln)
    kozos = open(os.path.join(ROOT, 'docs', 'kozos.md'), encoding='utf-8').read().split('\n')
    ch = []
    for ln in chapters:
        m = re.match(r'^## (\d+)\. (.*)$', ln)
        if m:
            k = int(m.group(1))
            if k == 5:
                ch.append(None)
            ln = '## %d. %s' % (renum(k), m.group(2))
        ch.append(refs(ln))
    changes = [refs(ln) for ln in changes]
    cut = ch.index(None)
    d.readme = True
    d.convert(ch[:cut])
    d.readme = False
    kz = []
    for ln in kozos:
        if ln.startswith('# '):
            ln = '## 8. ' + ln[2:]
        elif ln.startswith('## '):
            ln = '#' + ln
        kz.append(ln)
    d.convert(kz)
    d.readme = True
    d.convert(ch[cut + 1:])
    d.out.append('<h2 class="chap" id="valt">Függelék: funkciólista és változások verziónként</h2>')
    d.toc.append((2, 'Függelék: funkciólista és változások verziónként', 'valt'))
    d.convert(changes)

    pages = {}
    if os.environ.get('PAGES'):
        import json
        pages = json.load(open(os.environ['PAGES']))
    toc = ['<div class="toc"><h2>Tartalom</h2>']
    for lvl, text, sid in d.toc:
        t = re.sub(r'\*\*|`', '', text)
        toc.append('<div class="l%d"><a href="#%s"><span class="t">%s</span><span class="d"></span><span class="p">%s</span></a></div>'
                   % (lvl, sid, html.escape(t), pages.get(sid, '')))
    toc.append('</div>')

    # the cover (Balazs 2026-12-30, the same in every manual of the suite):
    # name, version, one sentence, a screenshot, the logo at the foot
    cover = ('<div class="cover"><h1>EPVI</h1><p>%s</p>'
             '<p>Vim-szerű szövegszerkesztő osztott ablakokkal, fájlfa panellel, '
             'két fájl összevetésével, reguláris kifejezésekkel, szintaxiskiemeléssel, '
             'ékezetes betűkkel, valamint BASIC- és Z80-programok futtatásával, fordításával '
             'és debuggerrel.</p><div class="figs"><figure><img src="kepek/cimlap.png"></figure></div>'
             '<div class="logo"><img src="kepek/logo_sotet.svg"></div></div>' % ver)
    page = ('<!DOCTYPE html><html lang="hu"><head><meta charset="utf-8"><title>EPVI kézikönyv</title>'
            '<style>%s</style></head><body>%s%s%s</body></html>' % (CSS, cover, '\n'.join(toc), '\n'.join(d.out)))
    open(out_path, 'w', encoding='utf-8').write(page)

if __name__ == '__main__':
    main()
