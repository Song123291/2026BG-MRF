# -*- coding: utf-8 -*-
"""Build the opening-report deck from the Henan University of Technology template."""
import copy, os, sys, io
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR, MSO_AUTO_SIZE
from pptx.enum.shapes import MSO_SHAPE, MSO_CONNECTOR
from pptx.oxml.ns import qn

TPL = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'src0.pptx')
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out.pptx')
FIG = r'<WORKTREE>\开题报告\插图建议_20261019'

NAVY  = RGBColor(0x07, 0x35, 0x6F)
NAVY2 = RGBColor(0x12, 0x5A, 0x9E)
GOLD  = RGBColor(0xD4, 0xA3, 0x4A)
BODY  = RGBColor(0x2B, 0x42, 0x5E)
MUTED = RGBColor(0x56, 0x70, 0x8B)
FAINT = RGBColor(0x75, 0x90, 0xA9)
WHITE = RGBColor(0xFF, 0xFF, 0xFF)
GRIDC = RGBColor(0xDC, 0xE8, 0xF2)
YH = '微软雅黑'

R_NS = '{http://schemas.openxmlformats.org/officeDocument/2006/relationships}'


# --------------------------------------------------------------------------- helpers
def S(slide, name):
    for sh in slide.shapes:
        if sh.name == name:
            return sh
    raise KeyError('%s not found' % name)


def maybe(slide, name):
    for sh in slide.shapes:
        if sh.name == name:
            return sh
    return None


def drop(shape):
    shape._element.getparent().remove(shape._element)


def _ea(run, name):
    rPr = run._r.get_or_add_rPr()
    latin = rPr.find(qn('a:latin'))
    ea = rPr.find(qn('a:ea'))
    if ea is None:
        ea = rPr.makeelement(qn('a:ea'), {})
        if latin is not None:
            latin.addnext(ea)
        else:
            rPr.append(ea)
    ea.set('typeface', name)


def set_text(shape, text, size=None, color=None, bold=None, font=None,
             align=None, space_after=None, line_spacing=None):
    """Replace the text of a shape, keeping the original run formatting."""
    tf = shape.text_frame
    rPr = None
    for p in tf.paragraphs:
        for r in p.runs:
            rPr = copy.deepcopy(r._r.find(qn('a:rPr')))
            break
        if rPr is not None:
            break
    for p in list(tf.paragraphs):
        p._p.getparent().remove(p._p)
    lines = text.split('\n')
    for i, ln in enumerate(lines):
        p = tf.add_paragraph()
        r = p.add_run()
        r.text = ln
        if rPr is not None:
            old = r._r.find(qn('a:rPr'))
            if old is not None:
                r._r.remove(old)
            r._r.insert(0, copy.deepcopy(rPr))
        f = r.font
        if size is not None:
            f.size = Pt(size)
        if color is not None:
            f.color.rgb = color
        if bold is not None:
            f.bold = bold
        if font is not None:
            f.name = font
            _ea(r, font)
        if align is not None:
            p.alignment = align
        if line_spacing is not None:
            p.line_spacing = line_spacing
        if space_after is not None:
            p.space_after = Pt(space_after)
    return shape


def add_text(slide, x, y, w, h, text, size=12, color=BODY, bold=False,
             font=YH, align=PP_ALIGN.LEFT, space_after=0, line_spacing=None,
             anchor=MSO_ANCHOR.TOP):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.word_wrap = True
    tf.auto_size = MSO_AUTO_SIZE.NONE
    tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
    tf.vertical_anchor = anchor
    for p in list(tf.paragraphs[1:]):
        p._p.getparent().remove(p._p)
    for i, ln in enumerate(text.split('\n')):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        r = p.add_run()
        r.text = ln
        f = r.font
        f.size = Pt(size)
        f.color.rgb = color
        f.bold = bold
        f.name = font
        _ea(r, font)
        p.alignment = align
        if line_spacing is not None:
            p.line_spacing = line_spacing
        p.space_after = Pt(space_after)
    return box


def set_geom(shape, x=None, y=None, w=None, h=None):
    if x is not None:
        shape.left = Inches(x)
    if y is not None:
        shape.top = Inches(y)
    if w is not None:
        shape.width = Inches(w)
    if h is not None:
        shape.height = Inches(h)


def _remap(src, dst, el):
    for node in el.iter():
        for attr, val in list(node.attrib.items()):
            if attr.startswith(R_NS):
                try:
                    rel = src.part.rels[val]
                except KeyError:
                    continue
                if rel.is_external:
                    nr = dst.part.relate_to(rel.target_ref, rel.reltype, is_external=True)
                else:
                    nr = dst.part.relate_to(rel.target_part, rel.reltype)
                node.attrib[attr] = nr


def clone_slide(prs, src):
    dst = prs.slides.add_slide(src.slide_layout)
    for shp in list(dst.shapes):
        drop(shp)
    for shp in src.shapes:
        el = copy.deepcopy(shp._element)
        _remap(src, dst, el)
        dst.shapes._spTree.append(el)
    return dst


def delete_slide(prs, idx):
    lst = prs.slides._sldIdLst
    ids = list(lst)
    prs.part.drop_rel(ids[idx].get(qn('r:id')))
    lst.remove(ids[idx])


def set_page_no(slide, n):
    for sh in slide.shapes:
        if not sh.has_text_frame:
            continue
        t = sh.text_frame.text.strip()
        if len(t) == 2 and t.isdigit():
            set_text(sh, '%02d' % n, size=11, color=WHITE, align=PP_ALIGN.CENTER)
            return True
    return False


def set_cell(cell, text, size=10, color=BODY, bold=False, align=PP_ALIGN.LEFT):
    tf = cell.text_frame
    cell.margin_left = Inches(0.08)
    cell.margin_right = Inches(0.06)
    cell.margin_top = Inches(0.03)
    cell.margin_bottom = Inches(0.03)
    cell.vertical_anchor = MSO_ANCHOR.MIDDLE
    for p in list(tf.paragraphs):
        p._p.getparent().remove(p._p)
    for i, ln in enumerate(text.split('\n')):
        p = tf.add_paragraph()
        r = p.add_run()
        r.text = ln
        f = r.font
        f.size = Pt(size)
        f.color.rgb = color
        f.bold = bold
        f.name = YH
        _ea(r, YH)
        p.alignment = align
        p.space_after = Pt(0)


def add_pic(slide, path, x, y, w=None, h=None):
    if w is not None:
        return slide.shapes.add_picture(path, Inches(x), Inches(y), width=Inches(w))
    return slide.shapes.add_picture(path, Inches(x), Inches(y), height=Inches(h))


def add_line(slide, x1, y1, x2, y2, color=GRIDC, width=0.6):
    c = slide.shapes.add_connector(MSO_CONNECTOR.STRAIGHT, Inches(x1), Inches(y1),
                                   Inches(x2), Inches(y2))
    c.line.color.rgb = color
    c.line.width = Pt(width)
    return c


def add_rect(slide, x, y, w, h, fill=NAVY2, line=None):
    s = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y),
                               Inches(w), Inches(h))
    s.fill.solid()
    s.fill.fore_color.rgb = fill
    if line is None:
        s.line.fill.background()
    else:
        s.line.color.rgb = line
        s.line.width = Pt(0.75)
    s.shadow.inherit = False
    return s


def expand_cards(s):
    """Give the 2x2 card grid room for two lines of body copy."""
    for nm in ('Shape 37', 'Shape 43'):
        set_geom(S(s, nm), h=1.62)
    for nm in ('Shape 49', 'Shape 55'):
        set_geom(S(s, nm), y=4.50, h=1.62)
    for nm, dy in (('Shape 50', 0.26), ('Shape 56', 0.26),
                   ('Text 51', 0.26), ('Text 57', 0.26),
                   ('Text 52', 0.26), ('Text 58', 0.26),
                   ('Shape 53', 0.26), ('Shape 59', 0.26),
                   ('Text 54', 0.26), ('Text 60', 0.26)):
        sh = S(s, nm)
        set_geom(sh, y=(sh.top or 0) / 914400 + dy)
    for nm in ('Text 42', 'Text 48', 'Text 54', 'Text 60'):
        set_geom(S(s, nm), h=0.50)


def draw_panel(slide, x, y, w, h, title, cells, note=None):
    """cells: list of (row, col, rowFrac, colFrac) in an 8x8 delay-Doppler grid."""
    add_text(slide, x, y, w, 0.26, title, size=10.5, color=NAVY, bold=True,
             align=PP_ALIGN.CENTER)
    NC, NR = 8, 6
    px, py = x + 0.26, y + 0.32
    pw, ph = w - 0.30, h - 0.80
    cw, ch = pw / NC, ph / NR
    for i in range(NC + 1):
        add_line(slide, px + i * cw, py, px + i * cw, py + ph)
    for j in range(NR + 1):
        add_line(slide, px, py + j * ch, px + pw, py + j * ch)
    for (r, c, rf, cf) in cells:
        bw = cw * (0.35 + 0.55 * cf)
        bh = ch * (0.35 + 0.55 * rf)
        add_rect(slide, px + c * cw + (cw - bw) / 2, py + r * ch + (ch - bh) / 2,
                 bw, bh, fill=NAVY2)
    add_text(slide, px, py + ph + 0.02, pw, 0.20, '多普勒索引', size=8.5,
             color=FAINT, align=PP_ALIGN.CENTER)
    add_text(slide, x - 0.02, py + ph / 2 - 0.10, 0.26, 0.20, '时延', size=8.5,
             color=FAINT, align=PP_ALIGN.CENTER)
    if note:
        add_text(slide, x, py + ph + 0.24, w, 0.22, note, size=8.5, color=MUTED,
                 align=PP_ALIGN.CENTER)


# --------------------------------------------------------------------------- build
def main():
    prs = Presentation(TPL)
    srcs = list(prs.slides)
    order = [1, 3, 4, 5, 6, 6, 7, 9, 9, 9, 12, 10, 11, 15, 16, 17, 18, 19]
    sl = [clone_slide(prs, srcs[i - 1]) for i in order]
    for i in range(len(srcs) - 1, -1, -1):
        delete_slide(prs, i)

    # ---------------------------------------------------------------- 1 cover
    s = sl[0]
    set_geom(S(s, 'Text 27'), x=0.81, y=1.30, w=9.20, h=1.35)
    set_text(S(s, 'Text 27'),
             '面向 LEO 卫星通信的分数多普勒与时变延迟感知\nOTFS 稀疏贝叶斯信道估计',
             size=28, color=NAVY, bold=True, line_spacing=1.15)
    set_text(S(s, 'Text 30'), '专业学位研究生学位论文开题报告', size=26, color=BODY, bold=True)
    set_text(S(s, 'Text 33'), '宋虹旻', size=13.3, color=MUTED)
    set_text(S(s, 'Text 36'), '信息科学与工程学院', size=13.3, color=MUTED)
    set_text(S(s, 'Text 39'), '2025930334', size=13.3, color=MUTED)
    set_geom(S(s, 'Text 42'), w=6.50)
    set_text(S(s, 'Text 42'), '杨静 副教授 / 汪玉军 副高级工程师', size=13.3, color=MUTED)
    set_text(S(s, 'Text 45'), '2026 年 11 月', size=13.3, color=MUTED)
    add_text(s, 1.19, 4.50, 9.20, 0.26,
             '专业学位类别：工程硕士　　专业领域名称：通信工程',
             size=11.5, color=MUTED)

    # ---------------------------------------------------------------- 2 contents
    s = sl[1]
    set_text(S(s, 'Text 41'), '研究背景', size=19, color=NAVY, bold=True, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 42'), 'BACKGROUND', size=10.5, color=MUTED, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 48'), '研究方法', size=19, color=NAVY, bold=True, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 49'), 'METHODOLOGY', size=10.5, color=MUTED, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 55'), '基础与计划', size=19, color=NAVY, bold=True, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 56'), 'PRELIMINARY & PLAN', size=10.5, color=MUTED, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 62'), '结论与展望', size=19, color=NAVY, bold=True, align=PP_ALIGN.CENTER)
    set_text(S(s, 'Text 63'), 'CONCLUSIONS', size=10.5, color=MUTED, align=PP_ALIGN.CENTER)
    set_page_no(s, 2)

    # ---------------------------------------------------------------- 3 divider 01
    s = sl[2]
    set_text(S(s, 'Text 31'), '研究背景与问题提出', size=40, color=NAVY, bold=True)
    set_text(S(s, 'Text 34'), 'Research Background', size=22, color=NAVY2, font='Georgia')

    # ---------------------------------------------------------------- 4 background
    s = sl[3]
    set_text(S(s, 'Text 27'), '研究背景与选题意义', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'LEO-OTFS · Fractional Doppler · Time-varying Delay',
             size=12, color=MUTED, font='Aptos')
    rows = [
        ('Text 39', 'Text 40', '研究背景',
         '天地一体化网络快速发展，LEO 卫星高速运动导致较大多普勒频移与传播时延变化，'
         '星地链路信道呈现明显时变特征。'),
        ('Text 44', 'Text 45', '现有方法局限',
         'LS 估计噪声敏感，LMMSE 依赖先验统计；固定网格压缩感知在分数多普勒下产生'
         '能量扩散与稀疏表示失配。'),
        ('Text 49', 'Text 50', '研究切入点',
         '稀疏贝叶斯学习以 BG 先验描述活动状态、MRF 刻画支撑相关性，可结合卫星运动学'
         '约束与 MP 软信息辅助动态估计。'),
        ('Text 54', 'Text 55', '研究价值',
         '为高动态星地链路的 OTFS 接收机设计提供方法与评价依据，服务于天地一体化网络'
         '的可靠接入。'),
    ]
    for tn, dn, title, desc in rows:
        set_text(S(s, tn), title, size=17.5, color=NAVY, bold=True)
        set_text(S(s, dn), desc, size=11.8, color=MUTED, line_spacing=1.25)
    # right-hand schematic card
    img = S(s, 'Image 1')
    drop(img)
    draw_panel(s, 7.32, 2.66, 2.50, 2.26, '整数栅格：稀疏路径支撑',
               [(1, 2, 1.0, 1.0), (2, 2, 0.9, 0.85), (4, 5, 1.0, 1.0)],
               note='物理路径支撑集中于少数网格')
    draw_panel(s, 9.94, 2.66, 2.50, 2.26, '分数多普勒：能量泄漏',
               [(1, 2, 1.0, 1.0), (1, 1, 0.45, 0.42), (1, 3, 0.62, 0.58),
                (4, 5, 1.0, 1.0)],
               note='ε=0.3 使能量扩散至相邻多普勒格')
    set_text(S(s, 'Text 58'), '时延–多普勒域稀疏支撑与分数多普勒能量泄漏示意', size=15, color=NAVY, bold=True)
    set_text(S(s, 'Text 59'),
             '物理路径的支撑相关性 ≠ 分数多普勒造成的能量扩散，二者需分别建模',
             size=13, color=BODY)
    set_page_no(s, 4)

    # ---------------------------------------------------------------- 5 literature
    s = sl[4]
    set_text(S(s, 'Text 27'), '国内外研究现状与研究动机', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Research landscape and motivation', size=12, color=MUTED, font='Aptos')
    expand_cards(s)
    cards = [
        ('Text 40', 'Text 42', '现状一：OTFS 分数参数建模',
         'Raviteja 等用嵌入式导频估计 OTFS 信道；Wei 等以离网 SBL 联合估计网格位置与连续偏移。'),
        ('Text 46', 'Text 48', '现状二：结构化稀疏先验',
         'Tipping 奠定 SBL 框架；Zhang 等以二维 MRF 描述相邻活动相关性；Ding 等结合聚簇与离网推断。'),
        ('Text 52', 'Text 54', '现状三：LEO 动态传播与联合估计检测',
         'Wang 等分析多普勒斜视效应并提出 DSE 感知离网 SBL；Huang 等用叠加导频 MP 联合估计检测。'),
        ('Text 58', 'Text 60', '现有不足与研究切入点',
         '分数多普勒泄漏与物理路径聚簇并不一致，结构先验作用位置存疑；不可靠软信息直接反馈易致错误传播。'),
    ]
    for tn, dn, title, desc in cards:
        set_text(S(s, tn), title, size=18, color=NAVY, bold=True)
        set_text(S(s, dn), desc, size=12.5, color=BODY, line_spacing=1.2)
    set_text(S(s, 'Text 61'),
             '本课题沿上述三条线索展开，聚焦两处缺口：结构先验与分数泄漏的区分，以及可靠软信息的数据辅助。',
             size=12.5, color=FAINT)
    set_page_no(s, 5)

    # ---------------------------------------------------------------- 6 problems
    s = sl[5]
    set_text(S(s, 'Text 27'), '拟解决的关键科学问题与研究目标', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Key scientific problems and objectives', size=12, color=MUTED, font='Aptos')
    expand_cards(s)
    cards = [
        ('Text 40', 'Text 42', '问题一：结构先验的适用性',
         '分数多普勒使有效响应能量扩散，与物理路径聚簇特征不一致，直接利用邻接相关性会造成支撑估计偏差。'),
        ('Text 46', 'Text 48', '问题二：动态估计与可靠数据辅助',
         '时变传播时延使固定参数信道模型失配，有限导频增加动态参数估计难度，检测软信息不确定易引起错误反馈。'),
        ('Text 52', 'Text 54', '研究目标：预期成果',
         '建成统一 UAMP/BP 框架下的 BG-MRF 离网估计与动态参数估计方法，并以 NMSE、BER 与复杂度统一评价。'),
        ('Text 58', 'Text 60', '研究思路：主要方案',
         '观测建模 → 整数基准与分数字典 → 结构先验消融 → 运动约束与软信息 → 统一仿真与独立消融。'),
    ]
    for tn, dn, title, desc in cards:
        set_text(S(s, tn), title, size=18, color=NAVY, bold=True)
        set_text(S(s, dn), desc, size=12.5, color=BODY, line_spacing=1.2)
    set_text(S(s, 'Text 61'),
             '两个科学问题分别对应两项研究内容；所有对比均在统一仿真条件、统一信道表示下独立消融。',
             size=12.5, color=FAINT)
    set_page_no(s, 6)

    # ---------------------------------------------------------------- 7 divider 02
    s = sl[6]
    set_text(S(s, 'Text 31'), '研究内容与技术路线', size=40, color=NAVY, bold=True)
    set_text(S(s, 'Text 34'), 'Research Methodology', size=22, color=NAVY2, font='Georgia')

    # ------------------------------------------------- 8/9/10 route + two contents
    route_items = [
        ['模型与基准：建立 LEO-OTFS 时延–多普勒观测模型，核验 168 维整数栅格基准',
         '结构先验：在统一 UAMP/BP 框架下对比独立 BG、各向同性与各向异性 MRF',
         '离网处理：参数化泄漏字典与有界偏移更新，量化网格失配的影响',
         '统一评价：NMSE、参数误差、BER 与运行时间，支撑独立消融实验'],
        ['观测模型：预补偿后残余多普勒表示为整数网格位置与分数偏移的组合',
         '结构先验：BG 活动状态 + 各向异性 Ising-MRF，位置偏置 α(i) 刻画非平稳稀疏率',
         '推断流程：UAMP 处理线性观测，BP 传递支撑先验，偏移更新回写分数字典',
         '检验方式：与独立 BG、各向同性 MRF 及聚簇离网方法对比，并做先验作用范围消融'],
        ['动态前向模型：帧内一阶近似建立时变传播时延与几何多普勒之间的关系',
         '运动学约束：以时延变化率与残余频偏的关联构造有界约束或软约束',
         '软信息辅助：MP 软均值、软方差与可靠性参与信道更新，并做反馈可靠性控制',
         '可辨识性：先验证仅导频估计的有效性与参数可辨识边界，再引入数据辅助'],
    ]
    route_meta = [
        ('总体技术路线', 'Overall technical roadmap', '框图1_总体技术路线.png',
         '图 1  拟采取的关键技术路线', '技术路线要点', 1.566, 8),
        ('研究内容一：分数多普勒感知的结构化 BG-MRF 估计',
         'Content I · Off-grid structured BG-MRF sparse Bayesian estimation',
         '框图2_BG_MRF与分数偏移推断.png',
         '图 2  分数多普勒感知的 BG-MRF 信道估计拟采用的迭代流程', '方法要点', 1.641, 9),
        ('研究内容二：运动约束与 MP 软信息辅助的信道估计',
         'Content II · Kinematic constraints and MP-aided dynamic channel estimation',
         '框图3_运动约束与MP软信息辅助估计.png',
         '图 3  运动约束与 MP 可靠软信息辅助动态信道估计的拟研究框架', '方法要点', 1.641, 10),
    ]
    for idx, (title, sub, img, cap, card_title, aspect, pg) in enumerate(route_meta):
        s = sl[7 + idx]
        set_text(S(s, 'Text 27'), title, size=29, color=NAVY, bold=True)
        set_text(S(s, 'Text 30'), sub, size=12, color=MUTED, font='Aptos')
        for nm in ('Shape 37', 'Text 38', 'Shape 39', 'Text 40', 'Shape 41',
                   'Text 42', 'Text 43'):
            sh = maybe(s, nm)
            if sh is not None:
                drop(sh)
        iw = 3.80 * aspect
        add_pic(s, os.path.join(FIG, img), 0.70, 2.48, w=iw)
        add_text(s, 0.70, 2.44 + 3.80 + 0.06, iw, 0.26, cap, size=12, color=MUTED,
                 align=PP_ALIGN.CENTER)
        set_geom(S(s, 'Shape 44'), x=7.28, y=2.44, w=5.38, h=3.98)
        set_geom(S(s, 'Text 45'), x=7.62, y=2.70, w=4.80, h=0.41)
        set_text(S(s, 'Text 45'), card_title, size=20, color=NAVY, bold=True)
        ys = [3.30, 3.98, 4.66, 5.34]
        for k in range(4):
            circ = S(s, 'Shape %d' % [46, 49, 52, 55][k])
            num = S(s, 'Text %d' % [47, 50, 53, 56][k])
            lab = S(s, 'Text %d' % [48, 51, 54, 57][k])
            set_geom(circ, x=7.60, y=ys[k] + 0.06, w=0.34, h=0.34)
            set_geom(num, x=7.60, y=ys[k] + 0.16, w=0.34, h=0.16)
            set_text(num, str(k + 1), size=12, color=WHITE, bold=True, font='Georgia',
                     align=PP_ALIGN.CENTER)
            set_geom(lab, x=8.10, y=ys[k], w=4.35, h=0.56)
            set_text(lab, route_items[idx][k], size=12.5, color=BODY, line_spacing=1.2)
        set_page_no(s, pg)

    # ---------------------------------------------------------------- 11 divider 03
    s = sl[10]
    set_text(S(s, 'Text 31'), '前期研究基础与计划安排', size=40, color=NAVY, bold=True)
    set_text(S(s, 'Text 34'), 'Preliminary Basis & Schedule', size=22, color=NAVY2, font='Georgia')

    # ---------------------------------------------------------------- 12 prior work
    s = sl[11]
    set_text(S(s, 'Text 27'), '前期研究基础与实验条件', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Preliminary work and experimental platform', size=12,
             color=MUTED, font='Aptos')
    drop(S(s, 'Shape 60'))
    drop(S(s, 'Text 61'))
    bg = ['Shape 37', 'Shape 43', 'Shape 49', 'Shape 55']
    circ = ['Shape 38', 'Shape 44', 'Shape 50', 'Shape 56']
    num = ['Text 39', 'Text 45', 'Text 51', 'Text 57']
    tit = ['Text 40', 'Text 46', 'Text 52', 'Text 58']
    des = ['Text 41', 'Text 47', 'Text 53', 'Text 59']
    rows = [
        ('01', '统一推断框架', '已实现 OTFS 观测模型构建、UAMP、BG 后验推断与 Ising-MRF 置信传播'),
        ('02', '整数栅格基准', '21×8 共 168 维候选信道模型，采用 64 次重复快拍平均与逐信道统计'),
        ('03', '分数多普勒字典', '512×168 非对角观测字典，Dirichlet 核分数建模、字典导数与有界偏移更新'),
        ('04', '先验与对比算法', '独立 BG、各向同性 / 各向异性 MRF 及 8 个时延位置偏置参数配置'),
    ]
    for k in range(4):
        set_geom(S(s, bg[k]), x=0.66, w=12.00)
        set_geom(S(s, circ[k]), x=0.84)
        set_geom(S(s, num[k]), x=0.88)
        set_geom(S(s, tit[k]), x=1.54, w=2.30)
        set_geom(S(s, des[k]), x=3.66, w=8.70)
        set_text(S(s, num[k]), rows[k][0], size=11.5, color=WHITE, bold=True,
                 align=PP_ALIGN.CENTER)
        set_text(S(s, tit[k]), rows[k][1], size=17.5, color=NAVY, bold=True)
        set_text(S(s, des[k]), rows[k][2], size=14.1, color=MUTED)
    for nm in ('Shape 42', 'Shape 48', 'Shape 54'):
        set_geom(S(s, nm), x=6.66)
    set_text(S(s, 'Text 62'),
             '已具备 MATLAB 仿真环境、信道观测模型与逐信道性能统计，可开展不同信噪比、稀疏结构与参数配置下的对照实验。',
             size=12.1, color=FAINT)
    set_page_no(s, 12)

    # ---------------------------------------------------------------- 13 schedule
    s = sl[12]
    set_text(S(s, 'Text 27'), '研究进度与时间安排', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Research schedule and milestones', size=12, color=MUTED, font='Aptos')
    for nm in ('Text 38', 'Text 39', 'Text 40', 'Text 41', 'Shape 37'):
        sh = maybe(s, nm)
        if sh is not None:
            drop(sh)
    tbl = None
    for sh in s.shapes:
        if sh.has_table:
            tbl = sh.table
    widths = [1.55, 2.35, 2.90, 1.75]
    for i, w in enumerate(widths):
        tbl.columns[i].width = Inches(w)
    heads = ['阶段', '时间安排', '主要工作内容', '阶段产出']
    for i, h in enumerate(heads):
        c = tbl.cell(0, i)
        c.fill.solid()
        c.fill.fore_color.rgb = NAVY
        set_cell(c, h, size=11, color=WHITE, bold=True)
    body = [
        ('一 基础理论学习', '2025.10–2026.01', '学习 MATLAB/Python，整理 OTFS 与稀疏估计文献', '文献综述与研究方案'),
        ('二 课题与可行性', '2026.01–2026.04', '建立 LEO-OTFS 观测模型，核验整数栅格基准', '观测模型与基准模型'),
        ('三 编程与实验', '2026.05–2027.07', '实现 BG-MRF 离网估计、运动约束与 MP 软信息辅助', '算法实现与仿真结果'),
        ('四 撰写论文初稿', '2027.08–2028.01', '整理实验数据，撰写学位论文初稿', '学位论文初稿'),
        ('五 修改定稿答辩', '2028.02–2028.05', '修改论文，开展复现核查并准备答辩', '论文定稿与答辩'),
    ]
    for r, row in enumerate(body):
        for c, v in enumerate(row):
            set_cell(tbl.cell(r + 1, c), v, size=9.5, color=BODY)
    set_text(S(s, 'Text 43'), '关键节点', size=19, color=NAVY, bold=True)
    set_geom(S(s, 'Text 45'), x=9.88, w=2.62)
    set_text(S(s, 'Text 45'),
             '2026.04　方案与模型核验\n2026.09　基准与字典联调\n'
             '2027.07　仿真与消融完成\n2028.01　学位论文初稿\n2028.05　定稿并参加答辩',
             size=11.5, color=BODY, space_after=6, line_spacing=1.15)
    set_page_no(s, 13)

    # ---------------------------------------------------------------- 14 outcome
    s = sl[13]
    set_text(S(s, 'Text 27'), '预期成果、研究特色与研究经费', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Expected outcomes, features and budget', size=12,
             color=MUTED, font='Aptos')
    cards = [
        ('Text 40', 'Text 42', '预期成果',
         '硕士学位论文 1 篇；投稿学术期刊或会议论文若干；形成可复现的 MATLAB 仿真平台与数据集。'),
        ('Text 46', 'Text 48', '研究特色与创新',
         '分数多普勒条件下的非平稳各向异性结构先验适配；运动约束与 MP 可靠软信息辅助的动态估计。'),
        ('Text 52', 'Text 54', '研究条件与经费',
         '课题经费 2.5 万元（研发费用）；已具备 MATLAB 环境、信道模型与 BG-MRF 推断算法。'),
    ]
    for tn, dn, title, desc in cards:
        set_text(S(s, tn), title, size=18, color=NAVY, bold=True)
        set_text(S(s, dn), desc, size=13, color=BODY, line_spacing=1.25)
    set_text(S(s, 'Text 56'), '经费预算', size=19, color=NAVY, bold=True)
    set_text(S(s, 'Text 58'),
             '总预算 2.5 万元：设备费 0.7 万元，出版 / 文献 / 信息传播 / 知识产权事务费 1.8 万元；'
             '间接费用、生产建设支出与其他支出均为 0。',
             size=14.5, color=BODY, line_spacing=1.2)
    set_page_no(s, 14)

    # ---------------------------------------------------------------- 15 divider 04
    s = sl[14]
    set_text(S(s, 'Text 31'), '结论与展望', size=40, color=NAVY, bold=True)
    set_text(S(s, 'Text 34'), 'Conclusions & Future Work', size=22, color=NAVY2, font='Georgia')

    # ---------------------------------------------------------------- 16 conclusions
    s = sl[15]
    set_text(S(s, 'Text 27'), '研究结论与未来展望', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Conclusions · Future work', size=12, color=MUTED, font='Aptos')
    set_text(S(s, 'Text 38'), '主要结论', size=22, color=NAVY, bold=True)
    set_text(S(s, 'Text 40'), '研究内容一', size=16.6, color=NAVY, bold=True)
    set_text(S(s, 'Text 41'), '分数多普勒感知的结构化 BG-MRF 稀疏贝叶斯信道估计方法。',
             size=12.7, color=MUTED)
    set_text(S(s, 'Text 43'), '研究内容二', size=16.6, color=NAVY, bold=True)
    set_text(S(s, 'Text 44'), '运动约束与 MP 软信息辅助的时变传播时延信道估计方法。',
             size=12.7, color=MUTED)
    set_text(S(s, 'Text 46'), '预期价值', size=16.6, color=NAVY, bold=True)
    set_text(S(s, 'Text 47'), '为 LEO-OTFS 接收机设计提供方法与评价依据。',
             size=12.7, color=MUTED)
    set_text(S(s, 'Text 49'), '未来工作', size=22, color=NAVY, bold=True)
    fw = [('Text 52', 'Text 53', '阶段一', '建立星地运动几何模型，核验动态观测字典及其导数'),
          ('Text 57', 'Text 58', '阶段二', '开展非平稳各向异性先验的适用性与消融实验'),
          ('Text 62', 'Text 63', '阶段三', '研究 MP 可靠软信息辅助更新的误差传播机理')]
    for tn, dn, t, d in fw:
        set_text(S(s, tn), t, size=15.7, color=NAVY, bold=True)
        set_text(S(s, dn), d, size=12.5, color=MUTED)
    set_page_no(s, 16)

    # ---------------------------------------------------------------- 17 references
    s = sl[16]
    set_text(S(s, 'Text 27'), '参考文献与致谢', size=29, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'References and acknowledgements', size=12, color=MUTED, font='Aptos')
    set_geom(S(s, 'Text 37'), y=2.42)
    set_text(S(s, 'Text 37'), '参考文献', size=20, color=NAVY, bold=True)
    for nm in ('Text 38', 'Text 39', 'Text 40', 'Text 41'):
        sh = maybe(s, nm)
        if sh is not None:
            drop(sh)
    refs_a = [
        '[1] 3GPP. Study on Non-Terrestrial Networks (NTN): TR 38.811, Rel-17.',
        '[2] Hadani D, Kschischang B. Orthogonal Time Frequency Space Modulation[C]//IEEE Commun. Soc., 2017.',
        '[3] Raviteja P, Phan V H, Hong Y J. Embedded Pilot-Aided Channel Estimation for OTFS in Delay-Doppler Channels[J]. IEEE Trans. Veh. Technol., 2019, 68(6): 4906-4917.',
        '[4] Wei X, Yuan Y, Li Y, Ng T D. Off-Grid Channel Estimation With Sparse Bayesian Learning for OTFS Systems[J]. IEEE Trans. Wireless Commun., 2022, 21(12): 7407-7426.',
        '[5] Zhang 等. 2D Structured Turbo Compressed Sensing for Channel Estimation in OTFS Systems[C]//IEEE ICCS, 2018: 45-49.',
        '[6] Ding 等. Turbo-VBI Based Off-Grid Channel Estimation for OTFS Systems with 2D-Clustered Sparsity[C]//IEEE MILCOM, 2023: 629-634.',
        '[7] Cao 等. Non-Uniform Block Sparsity Bayesian Channel Estimation for LEO Satellite OTFS Systems With Fractional Doppler Shifts[J]. IEEE Trans. Veh. Technol., 2026.',
    ]
    refs_b = [
        '[8] Tipping M E. Sparse Bayesian Learning and the Relevance Vector Machine[J]. J. Mach. Learn. Res., 2001, 2: 211-254.',
        '[9] Luo M, et al. Unitary Approximate Message Passing for Sparse Bayesian Learning[J]. IEEE Trans. Signal Process., 2021, 69: 6023-6039.',
        '[10] Wang 等. On the Doppler Squint Effect in OTFS Systems Over Doubly-Dispersive Channels: Modeling and Evaluation[J]. IEEE Trans. Wireless Commun., 2023, 22(12): 8781-8796.',
        '[11] Wang 等. Sparse Bayesian Learning Based Off-Grid Estimation of OTFS Channels with Doppler Squint[J]. Tsinghua Sci. Technol., 2024, 29(6): 1821-1828.',
        '[12] Wang 等. Joint Bayesian Channel Estimation and Data Detection for OTFS Systems in LEO Satellite Communications[J]. IEEE Trans. Commun., 2022, 70(6): 4386-4399.',
        '[13] Huang 等. Message Passing-Based Joint Channel Estimation and Signal Detection for OTFS With Superimposed Pilots[J]. IEEE Trans. Veh. Technol., 2024, 73(8): 11531-11542.',
        '[14] Ouchikh Y, et al. Alternative threshold-based channel estimation and message-passing-based symbol detection in MIMO-OTFS systems using superimposed pilots[J]. Phys. Commun., 2023, 59: 102091.',
    ]
    add_text(s, 0.93, 2.95, 5.45, 3.00, '\n'.join(refs_a), size=9, color=BODY,
             line_spacing=1.12, space_after=3)
    add_text(s, 6.62, 2.95, 5.45, 3.00, '\n'.join(refs_b), size=9, color=BODY,
             line_spacing=1.12, space_after=3)
    add_text(s, 0.93, 6.02, 11.37, 0.24,
             '说明：以上为开题报告正文实际引用的文献；开题报告书末尾的参考文献表需按本清单核对补全。',
             size=9.5, color=FAINT)
    set_geom(S(s, 'Shape 42'), y=6.34)
    set_geom(S(s, 'Text 43'), y=6.50, h=0.40)
    set_text(S(s, 'Text 43'),
             '致谢：感谢导师杨静、汪玉军老师及课题组在建模、算法与实验方面的指导与支持。',
             size=14.5, color=NAVY)
    set_page_no(s, 17)

    # ---------------------------------------------------------------- 18 thanks
    s = sl[17]
    set_text(S(s, 'Text 27'), '谢谢聆听', size=58, color=NAVY, bold=True)
    set_text(S(s, 'Text 30'), 'Thanks for Your Attention', size=27, color=NAVY, font='Georgia')

    attach_notes(sl)
    prs.save(OUT)
    print('saved', OUT, len(prs.slides.__iter__.__self__._sldIdLst))


NOTES = [
    '各位老师好。我是信息科学与工程学院 2025 级工程硕士研究生宋虹旻，导师是杨静副教授与汪玉军副高级工程师。'
    '我汇报的题目是《面向 LEO 卫星通信的分数多普勒与时变延迟感知 OTFS 稀疏贝叶斯信道估计》。',
    '汇报分四部分：研究背景与问题提出、研究内容与技术路线、前期研究基础与计划安排、结论与展望。',
    '先汇报研究背景与拟解决的关键问题。',
    'LEO 卫星相对地面终端运动速度高，多普勒频移大、传播时延随时间变化。OTFS 在时延–多普勒域稀疏，'
    '为这类链路提供了新的估计思路。LS / LMMSE / 压缩感知在分数多普勒下会出现能量泄漏与稀疏表示失配，'
    '这正是本课题的切入点。右图示意整数栅格上的稀疏支撑与分数多普勒能量扩散的区别。',
    '已有研究可归为三条线：OTFS 分数参数建模、结构化稀疏先验、LEO 动态传播与联合估计检测。'
    '但分数多普勒泄漏与物理路径的聚簇特征并不一致，结构先验的作用位置仍需澄清；'
    '检测软信息不可靠时直接用于更新也容易造成错误传播。',
    '据此凝练出两个关键科学问题：分数多普勒条件下结构先验的适用性；时变传播时延条件下'
    '动态参数估计与可靠数据辅助。研究目标与思路见下方两张卡片。',
    '第二部分汇报研究内容与技术路线。',
    '总体按“模型与基准 → 结构先验 → 离网处理 → 统一评价”四步推进，'
    '所有对比在统一信道表示和统一仿真条件下进行，保证结论可复现。',
    '研究内容一对应第一个科学问题：把 BG 活动状态与各向异性 Ising-MRF 结构先验放入统一的 UAMP/BP 推断框架，'
    '配合参数化泄漏字典与有界偏移更新，量化分数多普勒失配对估计精度的影响。',
    '研究内容二对应第二个科学问题：先按星地运动学建立帧内时变时延模型并分析参数可辨识性，'
    '再把 MP 软均值、软方差与可靠性引入信道更新，并用反馈控制抑制错误传播。',
    '第三部分汇报前期研究基础与计划安排。',
    '前期已完成三块工作：统一推断框架、21×8 共 168 维整数栅格基准模型、512×168 分数多普勒观测字典，'
    '并实现了独立 BG、各向同性与各向异性 MRF 及 8 个时延位置偏置参数的对照配置。'
    '需要说明的是，各向异性先验与偏移更新的优势目前尚未在逐信噪比判据上稳定成立，后续工作正是围绕这一点展开。',
    '进度按五个阶段安排：2026 年 4 月完成模型与方案核验，2027 年 7 月完成全部仿真与消融实验，'
    '2028 年 1 月完成论文初稿，2028 年 5 月定稿答辩。',
    '预期成果为硕士学位论文一篇、投稿论文若干，并形成可复现的 MATLAB 仿真平台。'
    '课题经费 2.5 万元，主要用于设备购置与出版、文献、信息传播及知识产权事务费。',
    '第四部分为结论与展望。',
    '总结两项研究内容与后续三阶段工作。后续将在统一的仿真条件下分别评价运动约束与软信息反馈的实际贡献。',
    '以上是开题报告正文实际引用的文献。需说明的是，开题报告书末尾的参考文献表与正文引用不对应，'
    '需要按本清单核对补全。',
    '我的汇报到此结束，恳请各位老师批评指正。',
]


def attach_notes(slides):
    for s, txt in zip(slides, NOTES):
        s.notes_slide.notes_text_frame.text = txt


if __name__ == '__main__':
    main()
