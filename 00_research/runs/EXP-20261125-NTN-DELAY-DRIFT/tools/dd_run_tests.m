% identity_group: XCHK

function dd_run_tests(round_dir)
%DD_RUN_TESTS  Run every acceptance suite of the round, with timings.
%   dd_run_tests(round_dir)
%
%   The FAULT fixtures run FIRST (they write their own file), so that a
%   fault fixture can never overwrite a real result and the negative
%   controls are established before the real numbers are produced.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));
addpath(fullfile(round_dir, 'tests'));
maxNumCompThreads(6);

C = dd_config(round_dir);
resdir = fullfile(round_dir, 'results');
if exist(resdir, 'dir') <= 0, mkdir(resdir); end

order = {'dd_test_faults', 'dd_test_analytic', 'dd_test_properties', ...
         'dd_test_boundaries', 'dd_test_compensation'};

rows = cell(0, 6);
t_all = tic();
for k = 1:numel(order)
    name = order{k};
    t0 = tic();
    fh = str2func(name);
    r = fh(C, resdir);
    el = toc(t0);
    nf = 0;
    for i = 1:size(r,1)
        if strcmp(r{i,end}, 'FAIL'), nf = nf + 1; end
    end
    fprintf('%-24s %2d rows, %d FAIL, %6.1f s\n', name, size(r,1), nf, el);
    rows = [rows; {name, size(r,1), nf, el, sprintf('%d', size(r,1)), ''}]; %#ok<AGROW>
end
fprintf('total %.1f s\n', toc(t_all));

hdr = {'suite','n_rows','n_fail','wall_s','identity','note'};
dd_write_csv(fullfile(resdir, 'test_suites.csv'), hdr, rows);
end
