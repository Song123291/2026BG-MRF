function ok = scm_parse_docx(docxzip, outcsv, outreport)
% SCM_PARSE_DOCX  Parse Table 7.5-6 from the OFFICIAL 3GPP .docx of
% TR 38.901 v18.0.0 (the originator of the spec), which is the primary
% authority for the table structure.
%
%   docxzip  : the 3GPP archive 38901-i00.zip (contains 38901-i00.docx)
%   outcsv   : the CSV to write (one row per parameter, one column per
%              scenario/state)
%   outreport: a text report listing the rows that could not be mapped and
%              the cell structure of every parsed row
%
% WHY THE DOCX AND NOT THE PDF: in the PDF the text layer of a horizontally
% merged cell is justified across the merged width, so a cell such as
% "See Table 7.4.1-1" appears as several space-separated fragments and the
% cell boundaries cannot be recovered from the text.  In the .docx the table
% structure is explicit (w:tc with w:gridSpan), so every cell and every
% merged span is exact.
%
% NO PARAMETER VALUE IS TYPED IN THIS FILE: every value comes from the
% document.  Only row/section LABELS (the schema) are mapped here.

if nargin < 1 || isempty(docxzip)
    docxzip = '<WORKTREE>\_sv_scratch\38901-i00.zip';
end
root = fileparts(mfilename('fullpath'));
if nargin < 2 || isempty(outcsv), outcsv = fullfile(root,'scm_table_7_5_6_from_docx.csv'); end
if nargin < 3 || isempty(outreport), outreport = fullfile(root,'scm_docx_report.txt'); end

% the working copy of the .docx is unpacked in the SYSTEM TEMP directory: it
% must never live inside the deliverable directory
tmp = fullfile(tempdir,'scm_docx_tmp');
if ~exist(tmp,'dir'), mkdir(tmp); end
copyfile(docxzip, fullfile(tmp,'a.zip'));
unzip(fullfile(tmp,'a.zip'), tmp);
docx = dir(fullfile(tmp,'*.docx'));
assert(numel(docx)==1,'SCM:DOCX','expected exactly one .docx in %s',docxzip);
copyfile(fullfile(tmp,docx(1).name), fullfile(tmp,'b.zip'));
unzip(fullfile(tmp,'b.zip'), fullfile(tmp,'docx'));
xmlfile = fullfile(tmp,'docx','word','document.xml');
assert(exist(xmlfile,'file')==2,'SCM:DOCX','word/document.xml not found');
xml = fileread(xmlfile);

tbls = regexp(xml,'<w:tbl>.*?</w:tbl>','match');
fprintf('docx: %d bytes, %d tables\n', numel(xml), numel(tbls));

% ---- find the three Table 7.5-6 parts by content AND by table geometry ----
% Part-1 (UMi-street canyon + UMa) has 8 cells per data row (label, sub-label,
% 6 values), Part-2 (RMa + Indoor-Office) 7, Part-3 (InF) 4.  The caption
% paragraph is NOT used: in the .docx the caption is followed by other
% tables, so the geometry check is the reliable identifier.
partTbl = zeros(3,1);
for t = 1:numel(tbls)
    txt = lower(regexprep(tbls{t},'<[^>]+>',' '));
    if isempty(strfind(txt,'delay spread (ds)')) && isempty(strfind(txt,'delayspread(ds)'))
        continue
    end
    rowsx = regexp(tbls{t},'<w:tr[ >].*?</w:tr>','match');
    ncell = 0;
    for r = 1:numel(rowsx)
        n = numel(regexp(rowsx{r},'<w:tc>.*?</w:tc>','match'));
        if n>ncell, ncell = n; end
    end
    if ncell>=8 && partTbl(1)==0, partTbl(1) = t;
    elseif ncell==7 && partTbl(2)==0, partTbl(2) = t;
    elseif ncell<=4 && partTbl(3)==0, partTbl(3) = t; end
end
assert(all(partTbl>0),'SCM:DOCX','could not locate the three Table 7.5-6 parts in the docx');
fprintf('docx: Table 7.5-6 Part-1/2/3 are docx tables %d / %d / %d\n', partTbl);

% ---- schema ----------------------------------------------------------------
labelMap = { ...
    'delayspread(ds)'            , 'lgDS_mean' ; ...
    'aodspread(asd)'             , 'lgASD_mean'; ...
    'aoaspread(asa)'             , 'lgASA_mean'; ...
    'zoaspread(zsa)'             , 'lgZSA_mean'; ...
    'shadowfading(sf)[db]'       , 'SF_std_dB' ; ...
    'k-factor(k)[db]'            , 'K_dB'      ; ...
    'xpr[db]'                    , 'XPR_dB'    ; ...
    'delayscalingparameterr'     , 'delay_scaling_r'      ; ...
    'numberofclustersn'          , 'N_clusters'          ; ...
    'numberofraysperclusterm'    , 'M_rays'              ; ...
    'clusterds()in[ns]'       , 'cDS_ns'              ; ...
    'clusterasd()in[deg]'    , 'cASD_deg'            ; ...
    'clusterasa()in[deg]'    , 'cASA_deg'            ; ...
    'clusterzsa()in[deg]'    , 'cZSA_deg'            ; ...
    'perclustershadowingstd[db]' , 'cluster_shadowing_std_dB'};
subMap = { ...
    'dsvssf'   , 'corr_DS_SF'   ; 'asavsds'  , 'corr_ASA_DS'  ; ...
    'asavssf'  , 'corr_ASA_SF'  ; 'asdvss'   , 'corr_ASD_DS'  ; ...
    'asdvssf'  , 'corr_ASD_SF'  ; 'asdvsasa' , 'corr_ASD_ASA' ; ...
    'zsdvssf'  , 'corr_ZSD_SF'  ; 'zsavssf'  , 'corr_ZSA_SF'  ; ...
    'zsdvsk'   , 'corr_ZSD_K'   ; 'zsavsk'   , 'corr_ZSA_K'   ; ...
    'zsdvsds'  , 'corr_ZSD_DS'  ; 'zsavsds'  , 'corr_ZSA_DS'  ; ...
    'zsdvsasd' , 'corr_ZSD_ASD' ; 'zsavsasd' , 'corr_ZSA_ASD' ; ...
    'zsdvsasa' , 'corr_ZSD_ASA' ; 'zsavsasa' , 'corr_ZSA_ASA' ; ...
    'zsdvszsa' , 'corr_ZSD_ZSA'};
famOf = {'lgds','lgDS_mean','lgDS_std'; 'lgasd','lgASD_mean','lgASD_std'; ...
          'lgasa','lgASA_mean','lgASA_std'; 'lgzsa','lgZSA_mean','lgZSA_std'; ...
          'k','K_dB','K_std_dB'; 'xpr','XPR_dB','XPR_std_dB'};
famOfSchema = {'lgDS_mean','lgds'; 'lgASD_mean','lgasd'; 'lgASA_mean','lgasa'; ...
                'lgZSA_mean','lgzsa'; 'K_dB','k'; 'XPR_dB','xpr'};

allScen = {'UMi_LOS','UMi_NLOS','UMi_O2I','UMa_LOS','UMa_NLOS','UMa_O2I', ...
           'RMa_LOS','RMa_NLOS','RMa_O2I','InH_LOS','InH_NLOS', ...
           'InF_LOS','InF_NLOS','InF_O2I'};
partScen = { {'UMi_LOS','UMi_NLOS','UMi_O2I','UMa_LOS','UMa_NLOS','UMa_O2I'}, ...
             {'RMa_LOS','RMa_NLOS','RMa_O2I','InH_LOS','InH_NLOS'}, ...
             {'InF_LOS','InF_NLOS'} };
schema = {'lgDS_mean','lgDS_std','lgASD_mean','lgASD_std','lgASA_mean','lgASA_std', ...
          'lgZSA_mean','lgZSA_std','SF_std_dB','K_dB','K_std_dB', ...
          'corr_ASA_DS','corr_ASA_SF','corr_ASD_DS','corr_ASD_SF','corr_DS_SF','corr_ASD_ASA', ...
          'corr_ZSD_SF','corr_ZSA_SF','corr_ZSD_K','corr_ZSA_K','corr_ZSD_DS','corr_ZSA_DS', ...
          'corr_ZSD_ASD','corr_ZSA_ASD','corr_ZSD_ASA','corr_ZSA_ASA','corr_ZSD_ZSA', ...
          'delay_scaling_r','XPR_dB','N_clusters','M_rays', ...
          'cDS_ns','cASD_deg','cASA_deg','cZSA_deg','cluster_shadowing_std_dB'};

V = strings(numel(schema),numel(allScen));
rep = fopen(outreport,'w','n','UTF-8');
fprintf(rep,'SCM_PARSE_DOCX report\n');
fprintf(rep,'source: 3GPP TR 38.901 v18.0.0 (.docx 38901-i00.docx, the spec originator)\n');
fprintf(rep,'table parts found at docx table indices: %d / %d / %d\n\n', partTbl);
unmapped = {};

for p = 1:3
    tbl = tbls{partTbl(p)};
    nCols = numel(partScen{p});
    rows = regexp(tbl,'<w:tr[ >].*?</w:tr>','match');
    % table column count: the largest cumulative grid position
    ncolTab = 0;
    cellRows = cell(numel(rows),1);
    for r = 1:numel(rows)
        cells = regexp(rows{r},'<w:tc>.*?</w:tc>','match');
        if isempty(cells), cellRows{r} = []; continue, end
        col = 1; info = struct('col',{},'span',{},'txt',{});
        for c = 1:numel(cells)
            txt = cell_text(cells{c});
            sp = cell_span(cells{c});
            info(end+1) = struct('col',col,'span',sp,'txt',txt); %#ok<AGROW>
            col = col + sp;
        end
        ncolTab = max(ncolTab, col-1);
        cellRows{r} = info;
    end
    valCol0 = ncolTab - nCols + 1;      % first column index of the value area
    fprintf(rep,'PART %d: docx table %d, %d rows, %d columns, value columns %d..%d\n', ...
        p, partTbl(p), numel(rows), ncolTab, valCol0, ncolTab);
    famCount = containers.Map(famOf(:,1), zeros(size(famOf,1),1));
    for r = 1:numel(rows)
        info = cellRows{r};
        if isempty(info), continue, end
        % label region = the cells before the value area
        labTxt = {}; vals = repmat({''},1,nCols); vseen = false(1,nCols);
        for c = 1:numel(info)
            if info(c).col < valCol0
                labTxt{end+1} = info(c).txt; %#ok<AGROW>
            else
                for q = 0:info(c).span-1
                    cc = info(c).col + q - valCol0 + 1;
                    if cc>=1 && cc<=nCols
                        vals{cc} = info(c).txt; vseen(cc) = true;
                    end
                end
            end
        end
        if isempty(labTxt), continue, end
        label = squash(labTxt{1});
        sub = '';
        if numel(labTxt)>1, sub = squash(labTxt{2}); end
        nm = '';
        viaLabel = false;
        c = label_lookup(label,labelMap);
        if ~isempty(c)
            nm = c; viaLabel = true;
        else
            nm = sub_lookup(sub,subMap,famOf,famCount);
        end
        if viaLabel
            for q = 1:size(famOfSchema,1)
                if strcmp(nm,famOfSchema{q,1})
                    famCount(famOfSchema{q,2}) = famCount(famOfSchema{q,2})+1; break
                end
            end
        end
        if isempty(nm)
            nm = sprintf('UNMAPPED_%s',label);
            unmapped{end+1} = sprintf('part %d row %d: label [%s] sub [%s]',p,r,labTxt{1},sub);
        end
        fprintf(rep,'p%d r%-3d %-30s | %s\n',p,r,nm,strjoin(vals,' ~ '));
        % store into the matrix
        ai = find(strcmp(schema,nm));
        if ~isempty(ai)
            for q = 1:nCols
                if vseen(q)
                    sc = find(strcmp(allScen,partScen{p}{q}));
                    if ~isempty(sc)
                        if strlength(string(V(ai(1),sc(1))))>0 && ...
                                ~strcmp(string(V(ai(1),sc(1))),string(vals{q}))
                            fprintf(rep,'  NOTE: duplicate row %s for %s\n',nm,partScen{p}{q});
                        end
                        V(ai(1),sc(1)) = string(vals{q});
                    end
                end
            end
        else
            % keep rows outside the schema in the report only
            fprintf(rep,'  (outside the target schema)\n');
        end
    end
    fprintf(rep,'\n');
end
fclose(rep);

T = table(string(schema(:)),'VariableNames',{'parameter'});
for b = 1:numel(allScen), T.(allScen{b}) = V(:,b); end
writetable(T,outcsv);

fprintf('SCM_DOCX_OK scenarios=%d rows_in_schema=%d unmapped=%d -> %s\n', ...
    numel(allScen),numel(schema),numel(unmapped),outcsv);
for u = 1:numel(unmapped), fprintf('  UNMAPPED: %s\n',unmapped{u}); end
ok = true;
end

% ======================================================================= helper
function t = cell_text(cellxml)
% all <w:t> runs of the cell, joined in document order
tk = regexp(cellxml,'<w:t(?:\s[^>]*)?>(.*?)</w:t>','tokens');
if isempty(tk)
    t = ''; return
end
parts = cell(numel(tk),1);
for i = 1:numel(tk)
    if iscell(tk{i}), parts{i} = tk{i}{1}; else, parts{i} = tk{i}; end
end
t = xml_unescape(strjoin(parts,''));
end

function n = cell_span(cellxml)
m = regexp(cellxml,'<w:gridSpan w:val="(\d+)"','tokens');
if isempty(m), n = 1; else, n = str2double(m{1}{1}); end
end

function s = xml_unescape(s)
s = strrep(s,'&lt;','<'); s = strrep(s,'&gt;','>');
s = strrep(s,'&quot;','"'); s = strrep(s,'&apos;','''');
s = strrep(s,'&amp;','&');
end

function s = squash(s)
% The .docx renders the Symbol-font characters (the ell of "lgDS", the degree
% sign, the parameter names "cDS"/"cASD"...) as characters that are lost or
% mangled, so every non-ASCII character and every '?' is dropped before a
% label is compared.
s = lower(regexprep(strtrim(s),'\s+',''));
s(double(s) < 33 | double(s) > 126) = '';
s = strrep(s,'?','');
end

function nm = label_lookup(n,labelMap)
nm = '';
for i = 1:size(labelMap,1)
    if strcmp(n,labelMap{i,1}) || startsWith(n,labelMap{i,1})
        nm = labelMap{i,2}; return
    end
end
end

function nm = sub_lookup(n,subMap,famOf,famCount)
nm = '';
if isempty(n), return, end
for i = 1:size(subMap,1)
    if strcmp(n,subMap{i,1}), nm = subMap{i,2}; return, end
end
for i = 1:size(famOf,1)
    if strcmp(n,famOf{i,1})
        famCount(famOf{i,1}) = famCount(famOf{i,1}) + 1;
        if famCount(famOf{i,1})==1, nm = famOf{i,2}; else, nm = famOf{i,3}; end
        return
    end
end
end
