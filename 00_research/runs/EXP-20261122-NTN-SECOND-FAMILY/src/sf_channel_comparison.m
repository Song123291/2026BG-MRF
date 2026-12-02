function sf_channel_comparison(C)
%SF_CHANNEL_COMPARISON -- THE MEASURED STRUCTURAL DIFFERENCE BETWEEN THE
%TWO CHANNEL FAMILIES.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% THE TWO FAMILIES' CHANNEL STRUCTURE IS **MEASURED** (THE FROZEN
% GENERATOR's OWN `results/structure_summary.csv` OF EACH FAMILY), NOT
% ASSUMED: THE DD RESPONSE's CELL COUNTS, THE DELAY AND DOPPLER EXTENTS,
% THE FILL RATIO AND THE RMS SPREADS.
R = struct();
f1 = local_csv(fullfile(C.family1_channel_root,'results','structure_summary.csv'));
f2 = local_csv(fullfile(C.res_dir,'..','channel_gen','results','structure_summary.csv'));
keys = {'n_paths','n_dd_cells_over_1pct','n_dd_cells_over_10pct','delay_extent_cells', ...
        'doppler_extent_bins','fill_ratio','delay_rms_cells','doppler_rms_bins'};
out = {};
grps = {'MAIN','SPEED','DS'};
for ig = 1:3
    grp = grps{ig};
    s1 = local_subset(f1,grp); s2 = local_subset(f2,grp);
    for ik = 1:numel(keys)
        k = keys{ik};
        % THE COLUMN INDEX COMES FROM THE HEADER (BOTH FAMILIES SHARE IT).
        ck = find(strcmp(f1.header,k),1);
        assert(~isempty(ck),'SF:STRUCT:COL','the column %s is missing',k);
        v1 = local_num(s1,ck); v2 = local_num(s2,ck);
        out{end+1} = {grp,k,numel(v1),mean(v1),min(v1),max(v1), ...
            numel(v2),mean(v2),min(v2),max(v2)}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(C.res_dir,'channel_structure_comparison.csv'), ...
    {'the_group','the_quantity','the_n_family1','the_mean_family1','the_min_family1', ...
     'the_max_family1','the_n_family2','the_mean_family2','the_min_family2', ...
     'the_max_family2'},out);
fprintf('  CHANNEL STRUCTURE: %d rows written\n',numel(out));
end
% ------------------------------------------------------------------------
function D = local_csv(fn)
fid = fopen(fn,'r');
assert(fid>0,'SF:CSV','cannot read %s',fn);
cleanup = onCleanup(@() fclose(fid));
hdr = strsplit(strtrim(fgetl(fid)),',');
rows = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    rows{end+1} = strsplit(strtrim(ln),','); %#ok<AGROW>
end
% THE DATA ARE BUILT AS AN **N-BY-M CELL MATRIX** (NOT A 1-BY-N CELL OF
% ROW CELLS), SO THE ROW/COLUMN INDEXING BELOW IS THE USUAL ONE.
ncol = numel(hdr);
M = cell(numel(rows),ncol);
for i = 1:numel(rows)
    r = rows{i};
    for j = 1:min(numel(r),ncol)
        M{i,j} = r{j};
    end
end
D = struct();
D.header = hdr;
D.data = M;
end
% ------------------------------------------------------------------------
function R = local_subset(D,grp)
g = find(strcmp(D.header,'group'),1);
assert(~isempty(g),'SF:STRUCT:GRP','the column group is missing');
R = D.data;
keep = true(size(R,1),1);
for i = 1:size(R,1), keep(i) = strcmp(R{i,g},grp); end
R = R(keep,:);
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
v = zeros(size(D,1),1);
for i = 1:size(D,1), v(i) = str2double(D{i,col}); end
end
