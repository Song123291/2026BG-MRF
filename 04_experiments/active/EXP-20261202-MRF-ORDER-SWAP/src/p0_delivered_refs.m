function D = p0_delivered_refs(C)
%P0_DELIVERED_REFS -- THE DELIVERED ROUND's PER-CASE TABLE, READ AS DATA.
%
% IDENTITY: EXP-20261202-MRF-ORDER-SWAP
%
% IT IS THE REFERENCE FOR GATE G1: THE BASELINE VARIANTS MUST REPRODUCE THE
% REGISTERED NUMBERS OF THE ARM THEY CLAIM TO BE:
%   V4_registered    -> THE DELIVERED **BASE** ARM's ROW
%   V0_scan1d_default-> THE DELIVERED **MSTEP_FIX** ARM's ROW
%
% IT IS A **SEPARATE FILE** (NOT A LOCAL FUNCTION) SO THAT THE PILOT AND THE
% INDEPENDENT CHECKER CAN READ THE SAME REFERENCE.
fn = fullfile(C.delivered_res,'grid_mcl_per_case.csv');
assert(exist(fn,'file')==2,'P0:REF','the delivered per-case table is missing: %s',fn);
% THE FIELDS ARE ASSIGNED ONE BY ONE: struct('ci',{}) WOULD CREATE AN EMPTY
% **STRUCT ARRAY** (0 x 0), NOT A STRUCT WITH AN EMPTY CELL FIELD, AND
% D.ci{end+1} WOULD THEN FAIL.
% THE NUMERIC COLUMNS ARE **NUMERIC ARRAYS**, NOT CELLS: A CELL OF DOUBLES
% CANNOT BE COMPARED WITH `==` (MATLAB: "未定义 'cell' 数组的运算符 'eq'").
D = struct();
D.file = fn;
D.ci = [];
D.snr = [];
D.arm = {};
D.nmse = [];
fid = fopen(fn,'r');
h = fgetl(fid);
cols = strsplit(h,',');
ci_c = find(strcmp(cols,'the_ci'),1);
sn_c = find(strcmp(cols,'the_snr_dB'),1);
ar_c = find(strcmp(cols,'the_arm'),1);
nm_c = find(strcmp(cols,'the_nmse_fixed30'),1);
assert(~isempty(ci_c) && ~isempty(sn_c) && ~isempty(ar_c) && ~isempty(nm_c), ...
    'P0:REFCOLS','the delivered table does not have the expected columns');
while true
  ln = fgetl(fid);
  if ~ischar(ln), break; end
  if isempty(strtrim(ln)), continue; end
  p = strsplit(ln,',');
  if numel(p) < max([ci_c sn_c ar_c nm_c]), continue; end
  D.ci(end+1,1) = str2double(p{ci_c});
  D.snr(end+1,1) = str2double(p{sn_c});
  D.arm{end+1,1} = strtrim(p{ar_c});
  D.nmse(end+1,1) = str2double(p{nm_c});
end
fclose(fid);
end
