function run_validation()
%RUN_VALIDATION  The correctness gate of the V2 reproduction.  Nothing is
% plotted and no performance curve is produced until this gate passes.
%
%   Run:  matlab -batch "cd('<V2>'); addpath('src'); addpath('validation'); run_validation"
%
%   Every check writes its own result file and the driver collects the
%   pass/fail into validation/RESULTS.md.
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root,'src'));
addpath(fullfile(root,'validation'));
outdir = fullfile(root,'validation','out');
if ~exist(outdir,'dir'), mkdir(outdir); end

names = {'v1_isfft','v2_explicit','v3_bg_quad','v4_bp_enum', ...
         'v5_grid_vs_edge','v6_known_support','v7_metric_attribution','v8_operator'};
R = struct('name',{},'pass',{},'result',{});
for i = 1:numel(names)
    fprintf('\n');
    f = str2func(names{i});
    r = f();
    R(end+1) = struct('name',names{i},'pass',r.pass,'result',r); %#ok<SAGROW>
    save(fullfile(outdir, [names{i} '.mat']), 'r');
end

fprintf('\n\n================ VALIDATION SUMMARY (V2) ================\n');
allpass = true;
for i = 1:numel(R)
    fprintf('%-24s %s\n', R(i).name, pass_str(R(i).pass));
    allpass = allpass && R(i).pass;
end
fprintf('OVERALL: %s\n', pass_str(allpass));

fid = fopen(fullfile(root,'validation','RESULTS.md'),'w');
fprintf(fid,'# V2 validation results\n\n');
fprintf(fid,'| check | verdict |\n|---|---|\n');
for i = 1:numel(R)
    fprintf(fid,'| %s | %s |\n', R(i).name, pass_str(R(i).pass));
end
fprintf(fid,'\n**OVERALL: %s**\n', pass_str(allpass));
fprintf(fid,'\nGenerated %s by run_validation.m\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fclose(fid);
save(fullfile(outdir,'validation_all.mat'),'R');
if ~allpass
    error('STCS:VALIDATION','the correctness gate did not pass; no curve may be produced');
end
end
