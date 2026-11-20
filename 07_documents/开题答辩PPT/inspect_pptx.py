import sys, os, io, glob
from pptx import Presentation
from pptx.util import Emu

def dump(path, out, maxslides=200):
    prs = Presentation(path)
    w, h = prs.slide_width, prs.slide_height
    out.write('FILE: %s\n' % path)
    out.write('slide size: %.2f x %.2f in (%d x %d EMU)\n' % (w/914400, h/914400, w, h))
    out.write('num slides: %d\n' % len(prs.slides))
    out.write('num masters: %d\n' % len(prs.slide_masters))
    for mi, m in enumerate(prs.slide_masters):
        out.write('  MASTER %d: name=%r layouts=%d\n' % (mi, m.name, len(m.slide_layouts)))
        for li, lay in enumerate(m.slide_layouts):
            phs = []
            for ph in lay.placeholders:
                phs.append('%s(idx=%s,type=%s,pos=(%.2f,%.2f) size=(%.2f,%.2f))' % (
                    ph.placeholder_format.idx, ph.placeholder_format.idx,
                    ph.placeholder_format.type,
                    (ph.left or 0)/914400, (ph.top or 0)/914400,
                    (ph.width or 0)/914400, (ph.height or 0)/914400))
            out.write('    LAYOUT[%d] name=%r ph=%s\n' % (li, lay.name, ' | '.join(phs) if phs else 'NONE'))
    out.write('\n--- SLIDES ---\n')
    for i, s in enumerate(prs.slides):
        if i >= maxslides: break
        out.write('\nSLIDE %d  layout=%r\n' % (i+1, s.slide_layout.name))
        for sh in s.shapes:
            try:
                t = sh.text_frame.text.replace('\n', ' / ')[:200] if sh.has_text_frame else ''
            except Exception:
                t = ''
            out.write('   - [%s] name=%r pos=(%.2f,%.2f) size=(%.2f,%.2f) %s\n' % (
                sh.shape_type, sh.name,
                (sh.left or 0)/914400, (sh.top or 0)/914400,
                (sh.width or 0)/914400, (sh.height or 0)/914400, t))

if __name__ == '__main__':
    outdir = sys.argv[1]
    os.makedirs(outdir, exist_ok=True)
    for path in sys.argv[2:]:
        name = os.path.basename(path)
        safe = ''.join(c if c.isalnum() or c in '._-' else '_' for c in name)
        with io.open(os.path.join(outdir, safe + '.txt'), 'w', encoding='utf-8') as fh:
            try:
                dump(path, fh)
            except Exception as e:
                fh.write('ERR %r\n' % (e,))
        print('wrote', safe)
