% New experimental entry: keep existing frozen R2 completely unchanged.
this_root = fileparts(mfilename('fullpath'));
addpath(fullfile(this_root,'eva_pq_new'));
report = eva_pq_smoke(); %#ok<NASGU>
results = eva_pq_run(); %#ok<NASGU>
