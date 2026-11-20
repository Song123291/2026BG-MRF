import io, os, sys, json
from pptx import Presentation
from pptx.util import Emu
from lxml import etree

NS = {'a': 'http://schemas.openxmlformats.org/drawingml/2006/main',
      'p': 'http://schemas.openxmlformats.org/presentationml/2006/main'}

def shape_info(sh, prs):
    d = {
        'name': sh.name,
        'type': str(sh.shape_type),
        'x': round((sh.left or 0)/914400, 3), 'y': round((sh.top or 0)/914400, 3),
        'w': round((sh.width or 0)/914400, 3), 'h': round((sh.height or 0)/914400, 3),
    }
    try:
        d['rot'] = sh.rotation
    except Exception:
        pass
    if sh.has_text_frame:
        paras = []
        for p in sh.text_frame.paragraphs:
            runs = []
            for r in p.runs:
                f = r.font
                col = None
                try:
                    if f.color and f.color.type is not None:
                        col = str(f.color.rgb) if str(f.color.type) == 'MSO_THEME_COLOR.NOT_THEME_COLOR' or f.color.type == 1 else 'theme:%s' % f.color.theme_color
                except Exception:
                    col = None
                runs.append({'t': r.text, 'sz': f.size.pt if f.size else None,
                             'b': f.bold, 'i': f.italic, 'name': f.name, 'color': col})
            paras.append({'align': str(p.alignment), 'lvl': p.level, 'runs': runs})
        d['paras'] = paras
    # fill
    try:
        el = sh._element
        spPr = el.find('.//a:spPr', NS)
        if spPr is not None:
            solid = spPr.find('a:solidFill/a:srgbClr', NS)
            if solid is not None:
                d['fill'] = solid.get('val')
            nofill = spPr.find('a:noFill', NS)
            if nofill is not None:
                d['fill'] = 'none'
            ln = spPr.find('a:ln', NS)
            if ln is not None:
                lc = ln.find('a:solidFill/a:srgbClr', NS)
                d['line'] = lc.get('val') if lc is not None else 'other'
                d['lw'] = round(ln.get('w') and int(ln.get('w'))/12700 or 0, 2)
            prst = spPr.find('a:prstGeom', NS)
            if prst is not None:
                d['geom'] = prst.get('prst')
    except Exception as e:
        d['fill_err'] = repr(e)
    if sh.shape_type is not None and 'PICTURE' in str(sh.shape_type):
        try:
            d['img'] = sh.image.filename or sh.image.blob[:0]
            d['img_size'] = sh.image.size
            d['img_ct'] = sh.image.content_type
        except Exception as e:
            d['img_err'] = repr(e)
    return d

if __name__ == '__main__':
    prs = Presentation(sys.argv[1])
    out = []
    for i, s in enumerate(prs.slides):
        out.append({'idx': i+1, 'layout': s.slide_layout.name,
                    'shapes': [shape_info(sh, prs) for sh in s.shapes]})
    with io.open(sys.argv[2], 'w', encoding='utf-8') as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1)
    print('ok', len(out))
