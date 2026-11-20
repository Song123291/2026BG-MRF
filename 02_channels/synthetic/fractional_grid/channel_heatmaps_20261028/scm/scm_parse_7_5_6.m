function scm_parse_7_5_6()
% SCM_PARSE_7_5_6  Parse 3GPP TR 38.901 V18.0.0 Table 7.5-6 into a CSV.
%
%   Reads the `pdftotext -table` page extracts in ./tables/ and writes
%   scm_table_7_5_6.csv (one row per parameter, one column per scenario/state)
%   plus scm_table_7_5_6_extra_rows.csv (rows that are in the spec but not in
%   the target schema) and scm_parse_log.txt (the raw source line next to
%   every parsed row, so a human can diff them).
%
%   NO PARAMETER VALUE IS TYPED IN THIS FILE.  Every cell of the CSV comes
%   from the parsed text.  Only row/section LABELS (the schema) are mapped
%   here.  Any parse anomaly is reported, never silently dropped.
%
%   Source document: ETSI TR 138 901 V18.0.0 (2024-05) = 3GPP TR 38.901
%   v18.0.0.  Table 7.5-6 Part-1/2/3 = "Channel model parameters".
%
%   Run:  addpath('<...>/scm'); scm_parse_7_5_6

root = fileparts(mfilename('fullpath'));
tabdir = fullfile(root,'tables');

files = {'tr38901_v18_p43_table.txt','tr38901_v18_p44_48_table.txt'};
firstPage = [43 44];
lines = {}; pageof = zeros(0,1);
for i = 1:numel(files)
    raw = fileread(fullfile(tabdir,files{i}));
    L = regexp(raw,'\r\n|\n|\r','split');
    L = cellfun(@(s) regexprep(s,'[\x00-\x1F]',''),L,'UniformOutput',false);
    pageno = firstPage(i);
    for j = 1:numel(L)
        % the printed page footer starts a new PDF page (printed + 1)
        m = regexp(L{j},'3GPP TR 38\.901 version\s+18\.0\.0\s+Release\s+18\s+(\d+)','tokens','once');
        if ~isempty(m), pageno = str2double(m{1})+1; end
        lines = [lines; L(j)]; %#ok<AGROW>
        pageof = [pageof; pageno]; %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- part index
capRe = '^\s*Table\s+7\.5-6\s+Part-([123])';
capIdx = zeros(3,1); capName = {};
for i = 1:numel(lines)
    t = regexp(lines{i},capRe,'tokens','once');
    if ~isempty(t)
        p = str2double(t{1});
        if isempty(capIdx(p)) || capIdx(p)==0
            capIdx(p) = i;
        end
    end
end
assert(all(capIdx>0),'SCM:PART','could not locate all three Table 7.5-6 parts');

% part config: number of value columns and the scenario/state of each column
partCfg = { ...
    struct('part',1,'nCols',6,'scen',{{'UMi_LOS','UMi_NLOS','UMi_O2I','UMa_LOS','UMa_NLOS','UMa_O2I'}}), ...
    struct('part',2,'nCols',5,'scen',{{'RMa_LOS','RMa_NLOS','RMa_O2I','InH_LOS','InH_NLOS'}}), ...
    struct('part',3,'nCols',2,'scen',{{'InF_LOS','InF_NLOS'}})};

% row-label -> schema name  (labels only, no values).  Keys are SQUASHED
% (all whitespace removed) so that the PDF's inconsistent spacing inside a
% label cell ("(cDS )" vs "(cDS)") cannot break the match.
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
    'clusterds(cds)in[ns]'       , 'cDS_ns'              ; ...
    'clusterasd(casd)in[deg]'    , 'cASD_deg'            ; ...
    'clusterasa(casa)in[deg]'    , 'cASA_deg'            ; ...
    'clusterzsa(czsa)in[deg]'    , 'cZSA_deg'            ; ...
    'perclustershadowingstd[db]' , 'cluster_shadowing_std_dB'};

% sub-label -> schema name (cross-correlations), squashed keys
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

% families whose sub-label alone identifies the row; the first occurrence is
% the mean row, the second the standard-deviation row
famOf = {'lgds','lgDS_mean','lgDS_std'; 'lgasd','lgASD_mean','lgASD_std'; ...
          'lgasa','lgASA_mean','lgASA_std'; 'lgzsa','lgZSA_mean','lgZSA_std'; ...
          'k','K_dB','K_std_dB'; 'xpr','XPR_dB','XPR_std_dB'};
% schema name -> family key (a row found through its LABEL also counts)
famOfSchema = {'lgDS_mean','lgds'; 'lgASD_mean','lgasd'; 'lgASA_mean','lgasa'; ...
                'lgZSA_mean','lgzsa'; 'K_dB','k'; 'XPR_dB','xpr'};

rows = {};   % struct array of parsed rows
logf = fopen(fullfile(root,'scm_parse_log.txt'),'w','n','UTF-8');
fprintf(logf,'SCM_PARSE_7_5_6 log\n');
fprintf(logf,'source: ETSI TR 138 901 V18.0.0 Table 7.5-6 Parts 1-3 (pdftotext -table)\n');
fprintf(logf,'columns: page | line | schema name | value cells | raw source line\n');
anomalies = {};

for pc = 1:numel(partCfg)
    cfg = partCfg{pc};
    nCols = cfg.nCols;
    iStart = capIdx(cfg.part);
    if cfg.part < 3
        iStop = capIdx(cfg.part+1)-1;
    else
        iStop = numel(lines);
        for i = iStart+1:numel(lines)
            if ~isempty(regexp(lines{i},'^\s*Table\s+7\.5-[0-9]','once'))
                iStop = i-1; break
            end
        end
    end
    refGrid = [];   % x positions of the value cells of the most recent data row
    lastRow = [];   % the most recent data row (scalar struct)
    lastIdx = 0;    % index into `rows` of the most recent data row
    famCount = containers.Map(famOf(:,1), zeros(size(famOf,1),1));

    for i = iStart:iStop
        ln = lines{i};
        [f, fx] = split_fields(ln);
        if isempty(f), continue, end
        s = strtrim(ln);
        if isempty(s), continue, end
        % --- skip structural / note lines -----------------------------------
        if startsWith(s,'Scenarios') || startsWith(s,'NOTE') || startsWith(s,'fc is carrier') ...
                || startsWith(s,'ETSI') || startsWith(s,'3GPP TR') || startsWith(s,'Table')
            continue
        end
        % --- state header line: gives the column grid for the rows below ---
        if is_header_line(s,cfg.part)
            refGrid = header_grid(f,fx,nCols);
            continue
        end
        % --- continuation of the previous row (wrapped cell) ---------------
        if numel(f) < nCols
            if ~isempty(lastRow)
                for q = 1:numel(f)
                    j = col_of(fx(q),lastRow.valx);
                    if j==0
                        lastRow.label = [lastRow.label ' ' f{q}];
                    else
                        lastRow.val{j} = [lastRow.val{j} ' ' f{q}];
                    end
                end
                lastRow.cont = [lastRow.cont ' | CONT: ' s];
                rows{lastIdx} = lastRow;
            end
            continue
        end
        % --- data row ------------------------------------------------------
        nLab = numel(f)-nCols;
        if nLab > 2
            % too many leading fields: a label that spans several cells, or a
            % horizontally merged value cell.  Find how many leading fields
            % make up the label.
            kLab = 0;
            for k = nLab:-1:1
                c = label_lookup(norm(strjoin(f(1:k),' ')),labelMap);
                if ~isempty(c), kLab = k; nm0 = c; break, end
            end
            if kLab==0
                anomalies{end+1} = sprintf('part %d page %d line %d: unmappable row with %d leading fields: %s', ...
                    cfg.part,pageof(i),i,nLab,s);
                continue
            end
            labF = f(1:kLab); valF = f(kLab+1:end);
            nm = nm0;
            vtext = strjoin(valF,' ');
            val = repmat({vtext},1,nCols);
            note = 'MERGED/irregular cell layout (one text for all columns)';
            rowValx = [];
        else
            labF = f(1:nLab); valF = f(nLab+1:end);
            val = valF; rowValx = fx(nLab+1:end);
            note = '';
            if ~isempty(refGrid) && numel(refGrid)==nCols && numel(rowValx)==nCols
                d = abs(rowValx - refGrid);
                if any(d > 25)
                    anomalies{end+1} = sprintf(['part %d page %d line %d: value cells do not align ' ...
                        'with the column grid (max offset %g ch) - merged or mis-rendered cell: %s'], ...
                        cfg.part,pageof(i),i,max(d),s);
                end
            end
            if nLab==0
                anomalies{end+1} = sprintf('part %d page %d line %d: row with empty label region: %s', ...
                    cfg.part,pageof(i),i,s);
                nm = '';
            else
                nm = ''; viaLabel = false;
                if nLab>=2
                    c = label_lookup(norm(labF{1}),labelMap);
                    if ~isempty(c)
                        nm = c; viaLabel = true;
                    else
                        nm = sub_lookup(norm(labF{2}),subMap,famOf,famCount);
                    end
                else
                    c = label_lookup(norm(labF{1}),labelMap);
                    if ~isempty(c)
                        nm = c; viaLabel = true;
                    else
                        nm = sub_lookup(norm(labF{1}),subMap,famOf,famCount);
                    end
                end
                if viaLabel
                    for q = 1:size(famOfSchema,1)
                        if strcmp(nm,famOfSchema{q,1})
                            famCount(famOfSchema{q,2}) = famCount(famOfSchema{q,2})+1;
                            break
                        end
                    end
                end
            end
        end
        if isempty(nm)
            nm = sprintf('UNMAPPED_row_%s', strrep(norm(strjoin(labF,' ')),' ','_'));
        end
        r = struct();
        r.part = cfg.part; r.page = pageof(i); r.line = i; r.name = nm;
        r.label = strjoin(labF,' '); r.val = val; r.valx = rowValx;
        r.raw = s; r.note = note; r.cont = '';
        rows{end+1} = r; %#ok<AGROW>
        lastRow = r;
        lastIdx = numel(rows);
        if nLab<=2, refGrid = refGrid; end
        fprintf(logf,'p%-3d L%-4d %-28s | %s | %s\n',pageof(i),i,nm, ...
            strjoin(val,' ~ '),s);
    end
end
fclose(logf);

% ------------------------------------------------------------------ assemble
allScen = {'UMi_LOS','UMi_NLOS','UMi_O2I','UMa_LOS','UMa_NLOS','UMa_O2I', ...
           'RMa_LOS','RMa_NLOS','RMa_O2I','InH_LOS','InH_NLOS', ...
           'InF_LOS','InF_NLOS','InF_O2I'};
schema = {'lgDS_mean','lgDS_std','lgASD_mean','lgASD_std','lgASA_mean','lgASA_std', ...
          'lgZSA_mean','lgZSA_std','SF_std_dB','K_dB','K_std_dB', ...
          'corr_ASA_DS','corr_ASA_SF','corr_ASD_DS','corr_ASD_SF','corr_DS_SF','corr_ASD_ASA', ...
          'corr_ZSD_SF','corr_ZSA_SF','corr_ZSD_K','corr_ZSA_K','corr_ZSD_DS','corr_ZSA_DS', ...
          'corr_ZSD_ASD','corr_ZSA_ASD','corr_ZSD_ASA','corr_ZSA_ASA','corr_ZSD_ZSA', ...
          'delay_scaling_r','XPR_dB','N_clusters','M_rays', ...
          'cDS_ns','cASD_deg','cASA_deg','cZSA_deg','cluster_shadowing_std_dB'};

scenOf = {};
for pc = 1:numel(partCfg)
    for j = 1:numel(partCfg{pc}.scen)
        scenOf{partCfg{pc}.part,j} = partCfg{pc}.scen{j};
    end
end

V = strings(numel(schema),numel(allScen));
for a = 1:numel(schema)
    for b = 1:numel(allScen)
        hit = [];
        for r = 1:numel(rows)
            if strcmp(rows{r}.name,schema{a})
                for c = 1:partCfg{rows{r}.part}.nCols
                    if strcmp(partCfg{rows{r}.part}.scen{c},allScen{b})
                        hit = rows{r}.val{c};
                    end
                end
            end
        end
        if ~isempty(hit), V(a,b) = string(hit); end
    end
end
T = table(string(schema(:)),'VariableNames',{'parameter'});
for b = 1:numel(allScen)
    T.(allScen{b}) = V(:,b);
end
writetable(T,fullfile(root,'scm_table_7_5_6.csv'));

% rows present in the spec but not in the target schema
keep = false(1,numel(rows));
for r = 1:numel(rows)
    keep(r) = ~any(strcmp(rows{r}.name,schema));
end
ex = rows(keep);
if ~isempty(ex)
    nm = cellfun(@(x) x.name,ex,'UniformOutput',false);
    E = table(string(nm)', 'VariableNames',{'parameter'});
    for b = 1:numel(allScen)
        col = strings(numel(ex),1);
        for r = 1:numel(ex)
            for c = 1:partCfg{ex{r}.part}.nCols
                if strcmp(partCfg{ex{r}.part}.scen{c},allScen{b})
                    col(r) = string(ex{r}.val{c});
                end
            end
        end
        E.(allScen{b}) = col;
    end
    lb = cellfun(@(x) x.label,ex,'UniformOutput',false);
    E.spec_label = string(lb)';
    src = cellfun(@(x) sprintf('p%d L%d',x.page,x.line),ex,'UniformOutput',false);
    E.source = string(src)';
    writetable(E,fullfile(root,'scm_table_7_5_6_extra_rows.csv'));
end

fprintf('SCM_PARSE_OK rows=%d schema=%d scenarios=%d extra=%d anomalies=%d\n', ...
    numel(rows),numel(schema),numel(allScen),numel(ex),numel(anomalies));
for a = 1:numel(anomalies)
    fprintf('  ANOMALY: %s\n',anomalies{a});
end
for r = 1:numel(rows)
    if strcmp(rows{r}.name,'UNMAPPED_row_') || startsWith(rows{r}.name,'UNMAPPED_row_')
        fprintf('  UNMAPPED: p%d L%d [%s] %s\n',rows{r}.page,rows{r}.line,rows{r}.label,rows{r}.raw);
    end
end
end

% ======================================================================= helper
function [f,fx] = split_fields(line)
% Split on runs of 2+ spaces (cell boundaries).  Single spaces stay inside
% the field.  Returns the trimmed fields and their 1-based start columns.
f = {}; fx = zeros(1,0);
n = numel(line); i = 1; newf = true;
while i <= n
    c = line(i);
    if c==' '
        k = i; while k<=n && line(k)==' ', k = k + 1; end
        if k-i >= 2
            newf = true; i = k; continue              % cell boundary
        end
        if ~isempty(f) && ~newf, f{end} = [f{end} ' ']; end
        i = k; continue
    end
    j = i; while j<=n && line(j)~=' ', j = j + 1; end
    if newf || isempty(f)
        f{end+1} = line(i:j-1); fx(end+1) = i; newf = false;
    else
        f{end} = [f{end} line(i:j-1)];
    end
    i = j;
end
end

function s = norm(s)
% squash: lower case and remove ALL whitespace, so that the PDF's
% inconsistent spacing inside a label cannot break a match.
s = lower(regexprep(strtrim(s),'\s+',''));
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
for i = 1:size(subMap,1)
    if strcmp(n,subMap{i,1}), nm = subMap{i,2}; return, end
end
for i = 1:size(famOf,1)
    if strcmp(n,famOf{i,1})
        famCount(famOf{i,1}) = famCount(famOf{i,1}) + 1;
        if famCount(famOf{i,1})==1
            nm = famOf{i,2};
        else
            nm = famOf{i,3};
        end
        return
    end
end
end

function tf = is_header_line(s,part)
% The state header line of a table part ("LOS NLOS O2I ...").
switch part
    case 1, toks = {'LOS','NLOS','O2I','LOS','NLOS','O2I'};
    case 2, toks = {'LOS','NLOS','O2I','LOS','NLOS'};
    case 3, toks = {'LOS','NLOS'};
end
rest = s;
for i = 1:numel(toks)
    k = strfind(rest,toks{i});
    if isempty(k), tf = false; return, end
    rest = rest(min(k)+numel(toks{i}):end);
end
tf = true;
end

function g = header_grid(f,fx,nCols)
g = [];
n = numel(f);
if n>=nCols, g = fx(end-nCols+1:end); end
end

function j = col_of(x,valx)
% Column whose cell start is the largest one that is not to the right of x.
j = 0;
for i = 1:numel(valx)
    if valx(i)<=x, j = i; end
end
end
