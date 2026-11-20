import zipfile, re, os, sys, io, glob

T_RE = re.compile(r'<w:t(?:\s[^>]*)?>(.*?)</w:t>', re.S)
P_RE = re.compile(r'<w:p(?:\s[^>]*)?>(.*?)</w:p>', re.S)
STYLE_RE = re.compile(r'<w:pStyle\s+w:val="([^"]+)"')
DRAW_RE = re.compile(r'<w:drawing>|<w:pict>')
OMML_RE = re.compile(r'<m:oMath[ >]')

def unesc(s):
    return (s.replace('&lt;', '<').replace('&gt;', '>')
             .replace('&quot;', '"').replace('&apos;', "'")
             .replace('&amp;', '&'))

def docx_text(path):
    z = zipfile.ZipFile(path)
    xml = z.read('word/document.xml').decode('utf-8', 'replace')
    out = []
    for p in P_RE.findall(xml):
        st = STYLE_RE.search(p)
        style = st.group(1) if st else ''
        has_img = bool(DRAW_RE.search(p))
        has_math = bool(OMML_RE.search(p))
        t = unesc(''.join(T_RE.findall(p)))
        t = re.sub(r'\s+', ' ', t).strip()
        if t or has_img or has_math:
            marks = []
            if has_img: marks.append('IMG')
            if has_math: marks.append('MATH')
            out.append((style, t, ','.join(marks)))
    return out

def dump(path, outfh):
    outfh.write('=' * 90 + '\n')
    outfh.write('FILE: %s  (%d bytes)\n' % (path, os.path.getsize(path)))
    try:
        paras = docx_text(path)
    except Exception as e:
        outfh.write('ERR %r\n' % (e,)); return
    for i, (s, t, m) in enumerate(paras):
        outfh.write('[%04d](%s)%s %s\n' % (i, s, ('[' + m + ']') if m else '', t))

if __name__ == '__main__':
    outdir = sys.argv[1]
    dirs = sys.argv[2:]
    os.makedirs(outdir, exist_ok=True)
    for d in dirs:
        for path in sorted(glob.glob(os.path.join(d, '*.docx'))):
            if os.path.basename(path).startswith('~$'):
                continue
            name = re.sub(r'[^\w.\-]', '_', os.path.basename(path))
            outp = os.path.join(outdir, name + '.txt')
            with io.open(outp, 'w', encoding='utf-8') as fh:
                dump(path, fh)
            print('wrote', outp)
